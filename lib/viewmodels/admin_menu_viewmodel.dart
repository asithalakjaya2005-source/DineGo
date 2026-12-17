import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../models/menu_item_model.dart';
import '../repositories/admin_menu_repository.dart';

// Food item availability filters.
enum AdminMenuFilter { all, available, unavailable }

class AdminMenuViewModel extends ChangeNotifier {
  final String restaurantId;

  final AdminMenuRepository _repository;

  StreamSubscription<List<MenuItemModel>>? _menuSubscription;

  List<MenuItemModel> _menuItems = [];

  String _searchQuery = '';

  String? _selectedCategory;

  AdminMenuFilter _selectedFilter = AdminMenuFilter.all;

  bool _isLoading = true;
  bool _isBusy = false;
  bool _isDisposed = false;

  int _subscriptionVersion = 0;

  String? _loadError;
  String? _errorMessage;
  String? _successMessage;

  AdminMenuViewModel({
    required String restaurantId,
    AdminMenuRepository? repository,
  }) : restaurantId = restaurantId.trim(),
       _repository = repository ?? AdminMenuRepository() {
    loadMenuItems();
  }

  // Public state getters.

  bool get isLoading => _isLoading;

  bool get isBusy => _isBusy;

  String? get loadError => _loadError;

  String? get errorMessage => _errorMessage;

  String? get successMessage => _successMessage;

  String get searchQuery => _searchQuery;

  String? get selectedCategory => _selectedCategory;

  AdminMenuFilter get selectedFilter => _selectedFilter;

  List<MenuItemModel> get menuItems => List.unmodifiable(_menuItems);

  bool get hasMenuItems => _menuItems.isNotEmpty;

  // Calculate food menu statistics.

  int get totalMenuItems => _menuItems.length;

  int get availableMenuItems =>
      _menuItems.where((item) => item.isAvailable).length;

  int get unavailableMenuItems =>
      _menuItems.where((item) => !item.isAvailable).length;

  // Return unique food categories.

  List<String> get categories {
    final result = _menuItems
        .map((item) => item.category.trim())
        .where((category) => category.isNotEmpty)
        .toSet()
        .toList();

    result.sort(
      (first, second) => first.toLowerCase().compareTo(second.toLowerCase()),
    );

    return List.unmodifiable(result);
  }

  // Return food items matching search and filters.

  List<MenuItemModel> get filteredMenuItems {
    final query = _searchQuery.trim().toLowerCase();

    final filtered = _menuItems.where((item) {
      final matchesSearch =
          query.isEmpty ||
          item.name.toLowerCase().contains(query) ||
          item.description.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query);

      final matchesCategory =
          _selectedCategory == null ||
          item.category.trim() == _selectedCategory;

      bool matchesAvailability;

      switch (_selectedFilter) {
        case AdminMenuFilter.all:
          matchesAvailability = true;
          break;

        case AdminMenuFilter.available:
          matchesAvailability = item.isAvailable;
          break;

        case AdminMenuFilter.unavailable:
          matchesAvailability = !item.isAvailable;
          break;
      }

      return matchesSearch && matchesCategory && matchesAvailability;
    }).toList();

    return List.unmodifiable(filtered);
  }

  // Notify listeners only while the ViewModel is active.

  void _notify() {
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
          return 'You do not have permission to '
              'perform this operation.';

        case 'unavailable':
          return 'The database is currently unavailable. '
              'Please try again.';

        case 'not-found':
          return 'The selected food item no longer exists.';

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

  // Load and monitor food items in real time.

  void loadMenuItems() {
    if (_isDisposed) return;

    final version = ++_subscriptionVersion;

    final previousSubscription = _menuSubscription;

    if (previousSubscription != null) {
      unawaited(previousSubscription.cancel());
    }

    _menuSubscription = null;

    _isLoading = true;
    _loadError = null;

    _notify();

    try {
      _menuSubscription = _repository
          .watchMenuItems(restaurantId)
          .listen(
            (menuItems) {
              if (_isDisposed || version != _subscriptionVersion) {
                return;
              }

              _menuItems = List.of(menuItems);

              // Reset the category filter if the selected
              // category no longer exists.
              if (_selectedCategory != null &&
                  !categories.contains(_selectedCategory)) {
                _selectedCategory = null;
              }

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

  // Refresh food menu information.

  void refreshMenuItems() {
    loadMenuItems();
  }

  // Update the food search query.

  void setSearchQuery(String query) {
    if (_isDisposed || _searchQuery == query) {
      return;
    }

    _searchQuery = query;

    _notify();
  }

  // Update the selected food category.
  // Null represents all categories.

  void setCategory(String? category) {
    if (_isDisposed) return;

    final normalizedCategory = category?.trim();

    final nextCategory =
        normalizedCategory == null || normalizedCategory.isEmpty
        ? null
        : normalizedCategory;

    if (nextCategory != null && !categories.contains(nextCategory)) {
      return;
    }

    if (_selectedCategory == nextCategory) {
      return;
    }

    _selectedCategory = nextCategory;

    _notify();
  }

  // Update the selected availability filter.

  void setFilter(AdminMenuFilter filter) {
    if (_isDisposed || _selectedFilter == filter) {
      return;
    }

    _selectedFilter = filter;

    _notify();
  }

  // Clear food item search.

  void clearSearch() {
    setSearchQuery('');
  }

  // Reset category selection.

  void clearCategory() {
    setCategory(null);
  }

  // Reset search and all filters.

  void resetFilters() {
    if (_isDisposed) return;

    _searchQuery = '';
    _selectedCategory = null;
    _selectedFilter = AdminMenuFilter.all;

    _notify();
  }

  // Ensure the food item belongs to the selected restaurant.

  void _validateRestaurant(MenuItemModel menuItem) {
    if (menuItem.restaurantId.trim() != restaurantId) {
      throw ArgumentError(
        'The food item does not belong to '
        'the selected restaurant.',
      );
    }
  }

  // Execute food management operations safely.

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

  // Create a new food item.

  Future<bool> createMenuItem(MenuItemModel menuItem) {
    return _runOperation(() async {
      _validateRestaurant(menuItem);

      await _repository.createMenuItem(menuItem);
    }, successMessage: 'Food item added successfully.');
  }

  // Update an existing food item.

  Future<bool> updateMenuItem(MenuItemModel menuItem) {
    return _runOperation(() async {
      _validateRestaurant(menuItem);

      await _repository.updateMenuItem(menuItem);
    }, successMessage: 'Food item updated successfully.');
  }

  // Update only the price of a food item.

  Future<bool> updateMenuItemPrice({
    required String menuItemId,
    required double price,
  }) {
    return _runOperation(() async {
      await _repository.updateMenuItemPrice(
        restaurantId: restaurantId,
        menuItemId: menuItemId,
        price: price,
      );
    }, successMessage: 'Food item price updated successfully.');
  }

  // Change food item availability.

  Future<bool> setMenuItemAvailability({
    required String menuItemId,
    required bool isAvailable,
  }) {
    return _runOperation(
      () async {
        await _repository.setMenuItemAvailability(
          restaurantId: restaurantId,
          menuItemId: menuItemId,
          isAvailable: isAvailable,
        );
      },

      successMessage: isAvailable
          ? 'Food item marked as available.'
          : 'Food item marked as unavailable.',
    );
  }

  // Mark a food item as unavailable.

  Future<bool> markAsUnavailable(String menuItemId) {
    return setMenuItemAvailability(menuItemId: menuItemId, isAvailable: false);
  }

  // Mark a food item as available.

  Future<bool> markAsAvailable(String menuItemId) {
    return setMenuItemAvailability(menuItemId: menuItemId, isAvailable: true);
  }

  // Clear operation feedback messages.

  void clearMessages() {
    if (_isDisposed) return;

    _errorMessage = null;
    _successMessage = null;

    _notify();
  }

  // Release resources when the ViewModel is disposed.

  @override
  void dispose() {
    _isDisposed = true;

    _subscriptionVersion++;

    final subscription = _menuSubscription;

    if (subscription != null) {
      unawaited(subscription.cancel());
    }

    super.dispose();
  }
}
