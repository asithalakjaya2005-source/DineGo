
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/menu_item_model.dart';
import '../repositories/menu_repository.dart';

enum MenuStatus {
  initial,
  loading,
  loaded,
  error,
}

class MenuViewModel extends ChangeNotifier {
  final MenuRepository _repository;

  MenuViewModel({
    MenuRepository? repository,
  }) : _repository = repository ?? MenuRepository();

  StreamSubscription<List<MenuItemModel>>? _subscription;

  List<MenuItemModel> _items = [];

  MenuStatus _status = MenuStatus.initial;

  String _searchQuery = '';
  String _selectedCategory = 'All';
  String _errorMessage = '';

  String? _restaurantId;

  bool _disposed = false;
  int _loadVersion = 0;

  MenuStatus get status => _status;

  bool get isLoading =>
      _status == MenuStatus.loading;

  bool get hasError =>
      _status == MenuStatus.error;

  String get errorMessage => _errorMessage;

  String get searchQuery => _searchQuery;

  String get selectedCategory => _selectedCategory;

  List<MenuItemModel> get items =>
      List.unmodifiable(_items);

  // Get available food categories
  List<String> get categories {
    final values = _items
        .map((item) => item.category)
        .where(
          (category) =>
      category.isNotEmpty &&
          category != 'All',
    )
        .toSet()
        .toList();

    values.sort();

    return ['All', ...values];
  }

  // Filter menu items by search and category
  List<MenuItemModel> get filteredItems {
    return _items.where((item) {
      final matchesCategory =
          _selectedCategory == 'All' ||
              item.category == _selectedCategory;

      return matchesCategory &&
          item.matchesSearch(_searchQuery);
    }).toList();
  }

  bool get hasMenuItems => _items.isNotEmpty;

  bool get hasMatchingItems =>
      filteredItems.isNotEmpty;

  // Load menu items from the repository
  Future<void> loadMenu(String restaurantId) async {
    if (_disposed) {
      return;
    }

    final version = ++_loadVersion;

    _restaurantId = restaurantId;
    _status = MenuStatus.loading;
    _errorMessage = '';
    _items = [];
    _selectedCategory = 'All';
    _searchQuery = '';

    _notify();

    final previousSubscription = _subscription;
    _subscription = null;

    try {
      await previousSubscription?.cancel();

      if (_disposed || version != _loadVersion) {
        return;
      }

      _subscription = _repository
          .watchMenuItems(restaurantId)
          .listen(
            (items) {
          if (_disposed || version != _loadVersion) {
            return;
          }

          _items = items;
          _status = MenuStatus.loaded;
          _errorMessage = '';

          if (!categories.contains(_selectedCategory)) {
            _selectedCategory = 'All';
          }

          _notify();
        },
        onError: (Object error) {
          if (_disposed || version != _loadVersion) {
            return;
          }

          _status = MenuStatus.error;

          _errorMessage =
          'Unable to load the restaurant menu. '
              'Please try again.';

          _notify();
        },
      );
    } catch (_) {
      if (_disposed || version != _loadVersion) {
        return;
      }

      _status = MenuStatus.error;

      _errorMessage =
      'Unable to load the restaurant menu. '
          'Please try again.';

      _notify();
    }
  }

  // Search food items
  void searchMenu(String query) {
    _searchQuery = query;
    _notify();
  }

  // Select a food category
  void selectCategory(String category) {
    if (!categories.contains(category)) {
      return;
    }

    _selectedCategory = category;
    _notify();
  }

  // Reset search and category filters
  void clearFilters() {
    _searchQuery = '';
    _selectedCategory = 'All';

    _notify();
  }

  // Retry loading the restaurant menu
  Future<void> retry() async {
    final restaurantId = _restaurantId;

    if (restaurantId != null) {
      await loadMenu(restaurantId);
    }
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _loadVersion++;

    _subscription?.cancel();

    super.dispose();
  }
}
