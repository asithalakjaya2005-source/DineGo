import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/restaurant_model.dart';
import '../repositories/restaurant_repository.dart';

// Restaurant loading states
enum RestaurantStatus {
  loading,
  loaded,
  error,
}

class RestaurantViewModel extends ChangeNotifier {
  final RestaurantRepository _repository;

  StreamSubscription<List<RestaurantModel>>?
  _restaurantSubscription;

  RestaurantStatus _status = RestaurantStatus.loading;

  List<RestaurantModel> _restaurants = [];

  String _searchQuery = '';
  String _selectedCategory = 'All';

  String? _errorMessage;

  bool _isDisposed = false;

  int _requestVersion = 0;

  RestaurantViewModel({
    RestaurantRepository? repository,
  }) : _repository =
      repository ?? RestaurantRepository() {
    unawaited(refreshRestaurants());
  }

  // State getters
  RestaurantStatus get status => _status;

  bool get isLoading =>
      _status == RestaurantStatus.loading;

  bool get hasError =>
      _status == RestaurantStatus.error;

  String? get errorMessage => _errorMessage;

  String get searchQuery => _searchQuery;

  String get selectedCategory => _selectedCategory;

  // Return an immutable restaurant list
  List<RestaurantModel> get restaurants =>
      List<RestaurantModel>.unmodifiable(
        _restaurants,
      );

  // Total available restaurants
  int get totalRestaurants => _restaurants.length;

  // Check whether filters are active
  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
          _selectedCategory != 'All';

  // Retrieve unique restaurant categories
  List<String> get categories {
    final categoryMap = <String, String>{};

    for (final restaurant in _restaurants) {
      final category = restaurant.category.trim();

      if (category.isNotEmpty &&
          category.toLowerCase() != 'all') {
        categoryMap.putIfAbsent(
          category.toLowerCase(),
              () => category,
        );
      }
    }

    final result = categoryMap.values.toList();

    result.sort(
          (a, b) => a.toLowerCase().compareTo(
        b.toLowerCase(),
      ),
    );

    return ['All', ...result];
  }

  // Apply search and category filters
  List<RestaurantModel> get filteredRestaurants {
    final query = _searchQuery.trim().toLowerCase();

    final category =
    _selectedCategory.trim().toLowerCase();

    return _restaurants.where((restaurant) {
      final matchesCategory =
          category == 'all' ||
              restaurant.category.trim().toLowerCase() ==
                  category;

      final matchesSearch =
          query.isEmpty ||
              restaurant.name.toLowerCase().contains(query) ||
              restaurant.category.toLowerCase().contains(query) ||
              restaurant.address.toLowerCase().contains(query);

      return matchesCategory && matchesSearch;
    }).toList(growable: false);
  }

  // Retrieve the top 10 rated restaurants
  List<RestaurantModel> get topRatedRestaurants {
    return _restaurants
        .where((restaurant) => restaurant.hasReviews)
        .take(10)
        .toList(growable: false);
  }

  // Check whether the restaurant list is empty
  bool get isEmpty =>
      _status == RestaurantStatus.loaded &&
          _restaurants.isEmpty;

  // Check whether search and filters return no results
  bool get hasNoSearchResults =>
      _status == RestaurantStatus.loaded &&
          _restaurants.isNotEmpty &&
          filteredRestaurants.isEmpty;

  // Start or restart real-time restaurant monitoring
  Future<void> refreshRestaurants() async {
    if (_isDisposed) return;

    final requestVersion = ++_requestVersion;

    final previousSubscription =
        _restaurantSubscription;

    _restaurantSubscription = null;

    _status = RestaurantStatus.loading;
    _errorMessage = null;

    _notifySafely();

    try {
      await previousSubscription?.cancel();

      if (_isDisposed ||
          requestVersion != _requestVersion) {
        return;
      }

      _restaurantSubscription =
          _repository.watchRestaurants().listen(
                (restaurants) {
              if (_isDisposed ||
                  requestVersion != _requestVersion) {
                return;
              }

              _restaurants = List<RestaurantModel>.from(
                restaurants,
              );

              if (!categories.contains(_selectedCategory)) {
                _selectedCategory = 'All';
              }

              _status = RestaurantStatus.loaded;
              _errorMessage = null;

              _notifySafely();
            },

            onError: (Object error, StackTrace stackTrace) {
              if (_isDisposed ||
                  requestVersion != _requestVersion) {
                return;
              }

              _status = RestaurantStatus.error;

              _errorMessage = _getErrorMessage(error);

              _notifySafely();
            },
          );
    } catch (error) {
      if (_isDisposed ||
          requestVersion != _requestVersion) {
        return;
      }

      _status = RestaurantStatus.error;

      _errorMessage = _getErrorMessage(error);

      _notifySafely();
    }
  }

  // Update restaurant search query
  void setSearchQuery(String query) {
    if (_isDisposed || _searchQuery == query) {
      return;
    }

    _searchQuery = query;

    _notifySafely();
  }

  // Update the selected restaurant category
  void setCategory(String category) {
    if (_isDisposed) return;

    final normalizedCategory =
    category.trim().toLowerCase();

    String selectedCategory = 'All';

    for (final availableCategory in categories) {
      if (availableCategory.toLowerCase() ==
          normalizedCategory) {
        selectedCategory = availableCategory;
        break;
      }
    }

    if (_selectedCategory == selectedCategory) {
      return;
    }

    _selectedCategory = selectedCategory;

    _notifySafely();
  }

  // Clear all search and category filters
  void clearFilters() {
    if (_isDisposed) return;

    _searchQuery = '';
    _selectedCategory = 'All';

    _notifySafely();
  }

  // Convert technical errors into user-friendly messages
  String _getErrorMessage(Object error) {
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission to '
              'access restaurant information.';

        case 'unavailable':
          return 'Unable to connect to the database. '
              'Please check your internet connection.';

        case 'unauthenticated':
          return 'Please sign in to continue.';

        case 'deadline-exceeded':
          return 'The request took too long. '
              'Please try again.';
      }
    }

    if (error is TypeError || error is StateError) {
      return 'Some restaurant information is invalid. '
          'Please try again later.';
    }

    return 'Unable to load restaurants. '
        'Please try again.';
  }

  // Prevent notifications after disposal
  void _notifySafely() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  // Release Firestore stream resources
  @override
  void dispose() {
    _isDisposed = true;

    _requestVersion++;

    unawaited(_restaurantSubscription?.cancel());

    _restaurantSubscription = null;

    super.dispose();
  }
}