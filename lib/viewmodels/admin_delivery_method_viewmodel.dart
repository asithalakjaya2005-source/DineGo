import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../models/delivery_method_model.dart';
import '../repositories/admin_delivery_method_repository.dart';

// Available filters for delivery method management.
enum AdminDeliveryMethodFilter { all, available, unavailable }

class AdminDeliveryMethodViewModel extends ChangeNotifier {
  final AdminDeliveryMethodRepository _repository;

  final String restaurantId;

  StreamSubscription<List<DeliveryMethodModel>>? _deliveryMethodSubscription;

  List<DeliveryMethodModel> _deliveryMethods = [];

  bool _isLoading = true;
  bool _isBusy = false;
  bool _isDisposed = false;

  int _subscriptionVersion = 0;

  String? _loadError;
  String? _errorMessage;
  String? _successMessage;

  String _searchQuery = '';

  AdminDeliveryMethodFilter _selectedFilter = AdminDeliveryMethodFilter.all;

  AdminDeliveryMethodViewModel({
    required String restaurantId,
    AdminDeliveryMethodRepository? repository,
  }) : restaurantId = restaurantId.trim(),
       _repository = repository ?? AdminDeliveryMethodRepository() {
    loadDeliveryMethods();
  }

  // Loading and operation states.
  bool get isLoading => _isLoading;

  bool get isBusy => _isBusy;

  String? get loadError => _loadError;

  String? get errorMessage => _errorMessage;

  String? get successMessage => _successMessage;

  // Search and filter states.
  String get searchQuery => _searchQuery;

  AdminDeliveryMethodFilter get selectedFilter => _selectedFilter;

  // Return a read-only list of delivery methods.
  List<DeliveryMethodModel> get deliveryMethods =>
      List.unmodifiable(_deliveryMethods);

  // Delivery method statistics.
  int get totalDeliveryMethods => _deliveryMethods.length;

  int get availableDeliveryMethods =>
      _deliveryMethods.where((method) => method.isAvailable).length;

  int get unavailableDeliveryMethods =>
      _deliveryMethods.where((method) => !method.isAvailable).length;

  int get freeDeliveryMethods => _deliveryMethods
      .where((method) => method.isAvailable && method.isFreeDelivery)
      .length;

  bool get hasDeliveryMethods => _deliveryMethods.isNotEmpty;

  // Determine whether management operations are permitted.
  bool get canManageDeliveryMethods =>
      !_isDisposed &&
      !_isLoading &&
      !_isBusy &&
      _loadError == null &&
      _isValidDocumentId(restaurantId);

  // Filter delivery methods using search and availability.
  List<DeliveryMethodModel> get filteredDeliveryMethods {
    final query = _searchQuery.trim().toLowerCase();

    return List.unmodifiable(
      _deliveryMethods.where((method) {
        final matchesSearch =
            query.isEmpty ||
            method.name.toLowerCase().contains(query) ||
            method.description.toLowerCase().contains(query) ||
            method.estimatedTime.toLowerCase().contains(query) ||
            method.contactNumber.toLowerCase().contains(query);

        bool matchesFilter;

        switch (_selectedFilter) {
          case AdminDeliveryMethodFilter.all:
            matchesFilter = true;
            break;

          case AdminDeliveryMethodFilter.available:
            matchesFilter = method.isAvailable;
            break;

          case AdminDeliveryMethodFilter.unavailable:
            matchesFilter = !method.isAvailable;
            break;
        }

        return matchesSearch && matchesFilter;
      }),
    );
  }

  // Validate a Firestore document ID.
  bool _isValidDocumentId(String value) {
    final id = value.trim();

    return id.isNotEmpty && !id.contains('/') && id != '.' && id != '..';
  }

  // Notify listeners only while the ViewModel is active.
  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  // Convert exceptions into user-friendly messages.
  String _getErrorMessage(Object error) {
    if (error is ArgumentError) {
      return error.message?.toString() ??
          'Please check the entered information.';
    }

    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission to perform this operation.';

        case 'unavailable':
          return 'The database is currently unavailable. Please try again.';

        case 'not-found':
          return 'The selected delivery method or restaurant no longer exists.';

        case 'unauthenticated':
          return 'Your session has expired. Please sign in again.';

        case 'deadline-exceeded':
          return 'The operation took too long. Please try again.';

        case 'already-exists':
          return 'The delivery method already exists.';

        default:
          return 'Something went wrong. Please try again.';
      }
    }

    return 'Something went wrong. Please try again.';
  }

  // Load and observe delivery methods from Firestore.
  void loadDeliveryMethods() {
    if (_isDisposed || _isBusy) {
      return;
    }

    final currentVersion = ++_subscriptionVersion;

    final previousSubscription = _deliveryMethodSubscription;

    _deliveryMethodSubscription = null;

    if (previousSubscription != null) {
      unawaited(previousSubscription.cancel());
    }

    _isLoading = true;
    _loadError = null;
    _errorMessage = null;
    _successMessage = null;
    _deliveryMethods = [];

    _safeNotifyListeners();

    if (!_isValidDocumentId(restaurantId)) {
      _isLoading = false;

      _loadError = 'A valid restaurant ID is required.';

      _safeNotifyListeners();

      return;
    }

    try {
      _deliveryMethodSubscription = _repository
          .watchDeliveryMethods(restaurantId)
          .listen(
            (methods) {
              if (_isDisposed || currentVersion != _subscriptionVersion) {
                return;
              }

              // Keep only records belonging to the selected restaurant.
              _deliveryMethods = methods
                  .where((method) => method.restaurantId == restaurantId)
                  .toList();

              // Sort methods alphabetically.
              _deliveryMethods.sort((first, second) {
                final comparison = first.name.toLowerCase().compareTo(
                  second.name.toLowerCase(),
                );

                if (comparison != 0) {
                  return comparison;
                }

                return first.id.compareTo(second.id);
              });

              _isLoading = false;
              _loadError = null;

              _safeNotifyListeners();
            },
            onError: (Object error) {
              if (_isDisposed || currentVersion != _subscriptionVersion) {
                return;
              }

              _deliveryMethods = [];
              _isLoading = false;
              _loadError = _getErrorMessage(error);

              _safeNotifyListeners();
            },
          );
    } catch (error) {
      if (_isDisposed || currentVersion != _subscriptionVersion) {
        return;
      }

      _deliveryMethods = [];
      _isLoading = false;
      _loadError = _getErrorMessage(error);

      _safeNotifyListeners();
    }
  }

  // Refresh delivery methods.
  void refresh() {
    loadDeliveryMethods();
  }

  // Update the current search query.
  void setSearchQuery(String query) {
    if (_isDisposed) {
      return;
    }

    if (_searchQuery == query) {
      return;
    }

    _searchQuery = query;

    _safeNotifyListeners();
  }

  // Clear the search query.
  void clearSearch() {
    setSearchQuery('');
  }

  // Update the availability filter.
  void setFilter(AdminDeliveryMethodFilter filter) {
    if (_isDisposed) {
      return;
    }

    if (_selectedFilter == filter) {
      return;
    }

    _selectedFilter = filter;

    _safeNotifyListeners();
  }

  // Restore default search and filter settings.
  void resetFilters() {
    if (_isDisposed) {
      return;
    }

    _searchQuery = '';

    _selectedFilter = AdminDeliveryMethodFilter.all;

    _safeNotifyListeners();
  }

  // Clear operation feedback messages.
  void clearMessages() {
    if (_isDisposed) {
      return;
    }

    _errorMessage = null;
    _successMessage = null;

    _safeNotifyListeners();
  }

  // Ensure that a delivery method belongs to this restaurant.
  void _validateRestaurantOwnership(DeliveryMethodModel method) {
    if (method.restaurantId.trim() != restaurantId) {
      throw ArgumentError(
        'The delivery method does not belong to the selected restaurant.',
      );
    }
  }

  // Ensure that an existing method is in the current restaurant list.
  void _validateExistingMethod(String deliveryMethodId) {
    final id = deliveryMethodId.trim();

    if (!_isValidDocumentId(id)) {
      throw ArgumentError('A valid delivery method ID is required.');
    }

    final exists = _deliveryMethods.any((method) => method.id == id);

    if (!exists) {
      throw ArgumentError('The selected delivery method no longer exists.');
    }
  }

  // Execute management operations safely.
  Future<bool> _runOperation({
    required Future<void> Function() operation,
    required String successMessage,
  }) async {
    if (!canManageDeliveryMethods) {
      return false;
    }

    _isBusy = true;
    _errorMessage = null;
    _successMessage = null;

    _safeNotifyListeners();

    try {
      await operation();

      if (_isDisposed) {
        return false;
      }

      _successMessage = successMessage;

      return true;
    } catch (error) {
      if (_isDisposed) {
        return false;
      }

      _errorMessage = _getErrorMessage(error);

      return false;
    } finally {
      _isBusy = false;

      _safeNotifyListeners();
    }
  }

  // Add a new delivery method.
  Future<bool> createDeliveryMethod(DeliveryMethodModel deliveryMethod) {
    return _runOperation(
      operation: () async {
        _validateRestaurantOwnership(deliveryMethod);

        await _repository.createDeliveryMethod(deliveryMethod);
      },
      successMessage: 'Delivery method added successfully.',
    );
  }

  // Update an existing delivery method.
  Future<bool> updateDeliveryMethod(DeliveryMethodModel deliveryMethod) {
    return _runOperation(
      operation: () async {
        _validateRestaurantOwnership(deliveryMethod);

        _validateExistingMethod(deliveryMethod.id);

        await _repository.updateDeliveryMethod(deliveryMethod);
      },
      successMessage: 'Delivery method updated successfully.',
    );
  }

  // Update the fee of an existing delivery method.
  Future<bool> updateDeliveryFee({
    required String deliveryMethodId,
    required double deliveryFee,
  }) {
    return _runOperation(
      operation: () async {
        _validateExistingMethod(deliveryMethodId);

        await _repository.updateDeliveryFee(
          restaurantId: restaurantId,
          deliveryMethodId: deliveryMethodId.trim(),
          deliveryFee: deliveryFee,
        );
      },
      successMessage: 'Delivery fee updated successfully.',
    );
  }

  // Enable or disable a delivery method.
  Future<bool> setDeliveryMethodAvailability({
    required String deliveryMethodId,
    required bool isAvailable,
  }) {
    return _runOperation(
      operation: () async {
        _validateExistingMethod(deliveryMethodId);

        await _repository.setDeliveryMethodAvailability(
          restaurantId: restaurantId,
          deliveryMethodId: deliveryMethodId.trim(),
          isAvailable: isAvailable,
        );
      },
      successMessage: isAvailable
          ? 'Delivery method enabled successfully.'
          : 'Delivery method disabled successfully.',
    );
  }

  // Enable an existing delivery method.
  Future<bool> enableDeliveryMethod(String deliveryMethodId) {
    return setDeliveryMethodAvailability(
      deliveryMethodId: deliveryMethodId,
      isAvailable: true,
    );
  }

  // Disable an existing delivery method.
  Future<bool> disableDeliveryMethod(String deliveryMethodId) {
    return setDeliveryMethodAvailability(
      deliveryMethodId: deliveryMethodId,
      isAvailable: false,
    );
  }

  // Release resources when the screen is closed.
  @override
  void dispose() {
    _isDisposed = true;

    _subscriptionVersion++;

    final subscription = _deliveryMethodSubscription;

    _deliveryMethodSubscription = null;

    if (subscription != null) {
      unawaited(subscription.cancel());
    }

    super.dispose();
  }
}
