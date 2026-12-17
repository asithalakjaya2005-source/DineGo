import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../models/restaurant_model.dart';
import '../repositories/admin_restaurant_repository.dart';

class AdminOpeningHoursViewModel extends ChangeNotifier {
  final String restaurantId;

  final AdminRestaurantRepository _repository;

  StreamSubscription<List<RestaurantModel>>? _restaurantSubscription;

  RestaurantModel? _restaurant;

  bool _isLoading = true;

  bool _isBusy = false;

  bool _isDisposed = false;

  int _subscriptionVersion = 0;

  String? _loadError;

  String? _errorMessage;

  String? _successMessage;

  AdminOpeningHoursViewModel({
    required String restaurantId,
    AdminRestaurantRepository? repository,
  }) : restaurantId = restaurantId.trim(),
       _repository = repository ?? AdminRestaurantRepository() {
    loadRestaurant();
  }

  // Return the selected restaurant
  RestaurantModel? get restaurant => _restaurant;

  // Loading and operation states
  bool get isLoading => _isLoading;

  bool get isBusy => _isBusy;

  bool get hasRestaurant => _restaurant != null;

  // Error and success messages
  String? get loadError => _loadError;

  String? get errorMessage => _errorMessage;

  String? get successMessage => _successMessage;

  // Return the current opening and closing times
  String get openingTime => _restaurant?.openingTime ?? '';

  String get closingTime => _restaurant?.closingTime ?? '';

  // Check whether valid opening hours are available
  bool get hasOpeningHours => _restaurant?.hasOpeningHours ?? false;

  // Check whether any opening hour values are stored
  bool get hasStoredOpeningHours =>
      openingTime.trim().isNotEmpty || closingTime.trim().isNotEmpty;

  // Return formatted opening hours
  String get formattedOpeningHours =>
      _restaurant?.formattedOpeningHours ?? 'Opening hours not available';

  // Return the current restaurant opening status
  RestaurantOpeningStatus get openingStatus =>
      _restaurant?.openingStatus ?? RestaurantOpeningStatus.unknown;

  // Return the current opening status text
  String get openingStatusText =>
      _restaurant?.openingStatusText ?? 'Hours Unavailable';

  // Check whether the restaurant is currently open
  bool get isOpenNow => openingStatus == RestaurantOpeningStatus.open;

  // Check whether opening hours can be managed
  bool get canManageOpeningHours =>
      !_isDisposed &&
      !_isLoading &&
      !_isBusy &&
      _loadError == null &&
      _restaurant != null;

  // Notify listeners only when the ViewModel is active
  void _notify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  // Convert application and Firebase errors into readable messages
  String _getErrorMessage(Object error) {
    if (error is ArgumentError) {
      final message = error.message;

      return message is String && message.isNotEmpty
          ? message
          : 'Please check the entered information.';
    }

    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission '
              'to perform this operation.';

        case 'unavailable':
          return 'The database is currently unavailable. '
              'Please try again.';

        case 'not-found':
          return 'The selected restaurant no longer exists.';

        case 'unauthenticated':
          return 'Your session has expired. '
              'Please sign in again.';

        case 'deadline-exceeded':
          return 'The operation took too long. '
              'Please try again.';
      }
    }

    return 'Something went wrong. Please try again.';
  }

  // Load and monitor the selected restaurant
  void loadRestaurant() {
    if (_isDisposed || _isBusy) {
      return;
    }

    final currentVersion = ++_subscriptionVersion;

    final previousSubscription = _restaurantSubscription;

    _restaurantSubscription = null;

    if (previousSubscription != null) {
      unawaited(previousSubscription.cancel());
    }

    _isLoading = true;

    _loadError = null;

    _restaurant = null;

    _notify();

    // Validate the selected restaurant ID
    if (restaurantId.isEmpty ||
        restaurantId.contains('/') ||
        restaurantId == '.' ||
        restaurantId == '..') {
      _isLoading = false;

      _loadError = 'A valid restaurant ID is required.';

      _notify();

      return;
    }

    try {
      _restaurantSubscription = _repository.watchRestaurants().listen(
        (restaurants) {
          if (_isDisposed || currentVersion != _subscriptionVersion) {
            return;
          }

          RestaurantModel? selectedRestaurant;

          // Find only the selected restaurant
          for (final restaurant in restaurants) {
            if (restaurant.id == restaurantId) {
              selectedRestaurant = restaurant;

              break;
            }
          }

          _restaurant = selectedRestaurant;

          _isLoading = false;

          if (selectedRestaurant == null) {
            _loadError = 'The selected restaurant no longer exists.';
          } else {
            _loadError = null;
          }

          _notify();
        },

        onError: (Object error) {
          if (_isDisposed || currentVersion != _subscriptionVersion) {
            return;
          }

          _isLoading = false;

          _restaurant = null;

          _loadError = _getErrorMessage(error);

          _notify();
        },
      );
    } catch (error) {
      if (_isDisposed || currentVersion != _subscriptionVersion) {
        return;
      }

      _isLoading = false;

      _restaurant = null;

      _loadError = _getErrorMessage(error);

      _notify();
    }
  }

  // Refresh restaurant data
  void refreshRestaurant() {
    loadRestaurant();
  }

  // Clear previous operation messages
  void clearMessages() {
    if (_isDisposed) {
      return;
    }

    _errorMessage = null;

    _successMessage = null;

    _notify();
  }

  // Execute database operations safely
  Future<bool> _runOperation({
    required Future<void> Function() operation,
    required String successMessage,
  }) async {
    if (!canManageOpeningHours) {
      return false;
    }

    _isBusy = true;

    _errorMessage = null;

    _successMessage = null;

    _notify();

    try {
      await operation();

      if (_isDisposed) {
        return false;
      }

      _successMessage = successMessage;

      return true;
    } catch (error) {
      if (!_isDisposed) {
        _errorMessage = _getErrorMessage(error);
      }

      return false;
    } finally {
      if (!_isDisposed) {
        _isBusy = false;

        _notify();
      }
    }
  }

  // Update restaurant opening and closing times
  Future<bool> updateOpeningHours({
    required String openingTime,
    required String closingTime,
  }) async {
    return _runOperation(
      operation: () {
        return _repository.updateOpeningHours(
          restaurantId: restaurantId,
          openingTime: openingTime.trim(),
          closingTime: closingTime.trim(),
        );
      },

      successMessage: 'Opening hours updated successfully.',
    );
  }

  // Clear the selected restaurant's opening hours
  Future<bool> clearOpeningHours() async {
    return _runOperation(
      operation: () {
        return _repository.clearOpeningHours(restaurantId);
      },

      successMessage: 'Opening hours cleared successfully.',
    );
  }

  // Release resources when the screen is closed
  @override
  void dispose() {
    _isDisposed = true;

    _subscriptionVersion++;

    final subscription = _restaurantSubscription;

    _restaurantSubscription = null;

    if (subscription != null) {
      unawaited(subscription.cancel());
    }

    super.dispose();
  }
}
