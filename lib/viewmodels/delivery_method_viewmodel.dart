import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../models/delivery_method_model.dart';
import '../repositories/delivery_method_repository.dart';

class DeliveryMethodViewModel extends ChangeNotifier {
  final DeliveryMethodRepository _repository;

  final String restaurantId;

  StreamSubscription<List<DeliveryMethodModel>>? _deliveryMethodSubscription;

  List<DeliveryMethodModel> _deliveryMethods = [];

  bool _isLoading = true;
  bool _isDisposed = false;

  int _subscriptionVersion = 0;

  String? _errorMessage;

  DeliveryMethodViewModel({
    required String restaurantId,
    DeliveryMethodRepository? repository,
  }) : restaurantId = restaurantId.trim(),
       _repository = repository ?? DeliveryMethodRepository() {
    loadDeliveryMethods();
  }

  // Loading and error states.
  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  bool get hasError => _errorMessage != null;

  // Return a read-only list of delivery methods.
  List<DeliveryMethodModel> get deliveryMethods =>
      List<DeliveryMethodModel>.unmodifiable(_deliveryMethods);

  // Check whether delivery methods are available.
  bool get hasDeliveryMethods => _deliveryMethods.isNotEmpty;

  // Return the total number of available delivery methods.
  int get totalDeliveryMethods => _deliveryMethods.length;

  // Return the total number of free delivery methods.
  int get freeDeliveryMethods =>
      _deliveryMethods.where((method) => method.isFreeDelivery).length;

  // Check whether free delivery options are available.
  bool get hasFreeDelivery => freeDeliveryMethods > 0;

  // Return free delivery methods.
  List<DeliveryMethodModel> get freeMethods =>
      List<DeliveryMethodModel>.unmodifiable(
        _deliveryMethods.where((method) => method.isFreeDelivery),
      );

  // Return paid delivery methods.
  List<DeliveryMethodModel> get paidMethods =>
      List<DeliveryMethodModel>.unmodifiable(
        _deliveryMethods.where(
          (method) => method.hasValidDeliveryFee && method.deliveryFee > 0,
        ),
      );

  // Validate the selected restaurant ID.
  bool _isValidRestaurantId(String value) {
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
      return error.message?.toString() ?? 'Invalid restaurant information.';
    }

    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'Delivery methods are currently unavailable '
              'for this restaurant.';

        case 'unavailable':
          return 'Unable to connect to the database. '
              'Please try again.';

        case 'unauthenticated':
          return 'Your session has expired. '
              'Please sign in again.';

        case 'not-found':
          return 'The selected restaurant is no longer available.';

        case 'deadline-exceeded':
          return 'The request took too long. '
              'Please try again.';

        default:
          return 'Unable to load delivery methods. '
              'Please try again.';
      }
    }

    return 'Something went wrong while loading '
        'delivery methods. Please try again.';
  }

  // Load and observe available delivery methods.
  void loadDeliveryMethods() {
    if (_isDisposed) {
      return;
    }

    final currentVersion = ++_subscriptionVersion;

    final previousSubscription = _deliveryMethodSubscription;

    _deliveryMethodSubscription = null;

    if (previousSubscription != null) {
      unawaited(previousSubscription.cancel());
    }

    _isLoading = true;
    _errorMessage = null;
    _deliveryMethods = [];

    _safeNotifyListeners();

    // Stop if the restaurant ID is invalid.
    if (!_isValidRestaurantId(restaurantId)) {
      _isLoading = false;

      _errorMessage = 'A valid restaurant ID is required.';

      _safeNotifyListeners();

      return;
    }

    try {
      _deliveryMethodSubscription = _repository
          .watchAvailableDeliveryMethods(restaurantId)
          .listen(
            (methods) {
              if (_isDisposed || currentVersion != _subscriptionVersion) {
                return;
              }

              // Keep valid and available methods belonging
              // to the selected restaurant.
              _deliveryMethods = methods
                  .where(
                    (method) =>
                        method.restaurantId == restaurantId &&
                        method.isAvailable &&
                        method.hasValidDetails,
                  )
                  .toList();

              // Sort delivery methods alphabetically.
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
              _errorMessage = null;

              _safeNotifyListeners();
            },
            onError: (Object error) {
              if (_isDisposed || currentVersion != _subscriptionVersion) {
                return;
              }

              _deliveryMethods = [];
              _isLoading = false;

              _errorMessage = _getErrorMessage(error);

              _safeNotifyListeners();
            },
            onDone: () {
              if (_isDisposed || currentVersion != _subscriptionVersion) {
                return;
              }

              _deliveryMethods = [];
              _isLoading = false;

              _errorMessage ??=
                  'The delivery methods connection has closed. '
                  'Please refresh and try again.';

              _safeNotifyListeners();
            },
          );
    } catch (error) {
      if (_isDisposed || currentVersion != _subscriptionVersion) {
        return;
      }

      _deliveryMethods = [];
      _isLoading = false;

      _errorMessage = _getErrorMessage(error);

      _safeNotifyListeners();
    }
  }

  // Refresh available delivery methods.
  void refresh() {
    loadDeliveryMethods();
  }

  // Retry loading after an error.
  void retry() {
    loadDeliveryMethods();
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
