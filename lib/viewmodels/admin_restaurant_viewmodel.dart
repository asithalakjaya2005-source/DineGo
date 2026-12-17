import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/restaurant_model.dart';
import '../repositories/admin_restaurant_repository.dart';

// Available restaurant filters
enum AdminRestaurantFilter { all, active, inactive }

class AdminRestaurantViewModel extends ChangeNotifier {
  final AdminRestaurantRepository _repository;

  StreamSubscription<List<RestaurantModel>>? _restaurantSubscription;

  List<RestaurantModel> _restaurants = [];

  String _searchQuery = '';

  AdminRestaurantFilter _selectedFilter = AdminRestaurantFilter.all;

  bool _isLoading = true;
  bool _isBusy = false;
  bool _isDisposed = false;

  int _subscriptionVersion = 0;

  String? _loadError;
  String? _errorMessage;
  String? _successMessage;

  AdminRestaurantViewModel({AdminRestaurantRepository? repository})
    : _repository = repository ?? AdminRestaurantRepository() {
    loadRestaurants();
  }

  // Public getters
  bool get isLoading => _isLoading;

  bool get isBusy => _isBusy;

  String? get loadError => _loadError;

  String? get errorMessage => _errorMessage;

  String? get successMessage => _successMessage;

  String get searchQuery => _searchQuery;

  AdminRestaurantFilter get selectedFilter => _selectedFilter;

  List<RestaurantModel> get restaurants => List.unmodifiable(_restaurants);

  // Calculate restaurant statistics
  int get totalRestaurants => _restaurants.length;

  int get activeRestaurants =>
      _restaurants.where((restaurant) => restaurant.isActive).length;

  int get inactiveRestaurants =>
      _restaurants.where((restaurant) => !restaurant.isActive).length;

  bool get hasRestaurants => _restaurants.isNotEmpty;

  // Return restaurants matching the search and filter
  List<RestaurantModel> get filteredRestaurants {
    final query = _searchQuery.trim().toLowerCase();

    final filtered = _restaurants.where((restaurant) {
      final matchesSearch =
          query.isEmpty ||
          restaurant.name.toLowerCase().contains(query) ||
          restaurant.category.toLowerCase().contains(query) ||
          restaurant.address.toLowerCase().contains(query);

      bool matchesFilter;

      switch (_selectedFilter) {
        case AdminRestaurantFilter.all:
          matchesFilter = true;
          break;

        case AdminRestaurantFilter.active:
          matchesFilter = restaurant.isActive;
          break;

        case AdminRestaurantFilter.inactive:
          matchesFilter = !restaurant.isActive;
          break;
      }

      return matchesSearch && matchesFilter;
    }).toList();

    return List.unmodifiable(filtered);
  }

  // Notify active listeners safely
  void _notify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  // Convert errors into user-friendly messages
  String _getErrorMessage(Object error) {
    if (error is ArgumentError) {
      return error.message?.toString() ??
          'Please check the entered information.';
    }

    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission to '
              'perform this operation.';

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

  // Load and monitor restaurant data in real time
  void loadRestaurants() {
    if (_isDisposed) return;

    final version = ++_subscriptionVersion;

    final previousSubscription = _restaurantSubscription;

    if (previousSubscription != null) {
      unawaited(previousSubscription.cancel());
    }

    _restaurantSubscription = null;

    _isLoading = true;
    _loadError = null;

    _notify();

    try {
      _restaurantSubscription = _repository.watchRestaurants().listen(
        (restaurants) {
          if (_isDisposed || version != _subscriptionVersion) {
            return;
          }

          _restaurants = List.of(restaurants);

          _isLoading = false;
          _loadError = null;

          _notify();
        },

        onError: (Object error) {
          if (_isDisposed || version != _subscriptionVersion) {
            return;
          }

          _isLoading = false;
          _loadError = _getErrorMessage(error);

          _notify();
        },
      );
    } catch (error) {
      if (_isDisposed || version != _subscriptionVersion) {
        return;
      }

      _isLoading = false;
      _loadError = _getErrorMessage(error);

      _notify();
    }
  }

  // Refresh restaurant data
  void refreshRestaurants() {
    loadRestaurants();
  }

  // Update the restaurant search query
  void setSearchQuery(String query) {
    if (_isDisposed || _searchQuery == query) {
      return;
    }

    _searchQuery = query;

    _notify();
  }

  // Update the selected restaurant filter
  void setFilter(AdminRestaurantFilter filter) {
    if (_isDisposed || _selectedFilter == filter) {
      return;
    }

    _selectedFilter = filter;

    _notify();
  }

  // Clear restaurant search
  void clearSearch() {
    setSearchQuery('');
  }

  // Reset all search and filter settings
  void resetFilters() {
    if (_isDisposed) return;

    _searchQuery = '';
    _selectedFilter = AdminRestaurantFilter.all;

    _notify();
  }

  // Execute restaurant management operations safely
  Future<bool> _runOperation(
    Future<void> Function() operation, {
    required String successMessage,
  }) async {
    if (_isBusy || _isDisposed) {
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

  // Create a new restaurant
  Future<bool> createRestaurant(RestaurantModel restaurant) {
    return _runOperation(() async {
      await _repository.createRestaurant(restaurant);
    }, successMessage: 'Restaurant added successfully.');
  }

  // Update an existing restaurant
  Future<bool> updateRestaurant(RestaurantModel restaurant) {
    return _runOperation(() async {
      await _repository.updateRestaurant(restaurant);
    }, successMessage: 'Restaurant updated successfully.');
  }

  // Change restaurant activation status
  Future<bool> setRestaurantActive({
    required String restaurantId,
    required bool isActive,
  }) {
    return _runOperation(
      () async {
        await _repository.setRestaurantActive(
          restaurantId: restaurantId,
          isActive: isActive,
        );
      },

      successMessage: isActive
          ? 'Restaurant reactivated successfully.'
          : 'Restaurant deactivated successfully.',
    );
  }

  // Deactivate a restaurant
  Future<bool> deactivateRestaurant(String restaurantId) {
    return setRestaurantActive(restaurantId: restaurantId, isActive: false);
  }

  // Reactivate a restaurant
  Future<bool> reactivateRestaurant(String restaurantId) {
    return setRestaurantActive(restaurantId: restaurantId, isActive: true);
  }

  // Clear operation messages
  void clearMessages() {
    if (_isDisposed) return;

    _errorMessage = null;
    _successMessage = null;

    _notify();
  }

  // Release resources when the ViewModel is disposed
  @override
  void dispose() {
    _isDisposed = true;

    _subscriptionVersion++;

    final subscription = _restaurantSubscription;

    if (subscription != null) {
      unawaited(subscription.cancel());
    }

    super.dispose();
  }
}
