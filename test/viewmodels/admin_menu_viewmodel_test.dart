import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/menu_item_model.dart';
import 'package:dine_go/repositories/admin_menu_repository.dart';
import 'package:dine_go/viewmodels/admin_menu_viewmodel.dart';

// Create sample food item data for testing.
MenuItemModel createTestMenuItem({
  String id = 'menu_001',
  String restaurantId = 'restaurant_001',
  String name = 'Chicken Fried Rice',
  String description = 'Fresh chicken fried rice.',
  String category = 'Main Course',
  double price = 850.00,
  String imageUrl = '',
  bool isAvailable = true,
}) {
  return MenuItemModel(
    id: id,
    restaurantId: restaurantId,
    name: name,
    description: description,
    category: category,
    price: price,
    imageUrl: imageUrl,
    isAvailable: isAvailable,
  );
}

// Fake repository used to avoid accessing Firebase.
class FakeAdminMenuRepository extends Fake implements AdminMenuRepository {
  final StreamController<List<MenuItemModel>> menuController =
      StreamController<List<MenuItemModel>>.broadcast();

  final List<String> calls = [];

  final List<String> watchedRestaurantIds = [];

  MenuItemModel? lastMenuItem;

  String? lastRestaurantId;

  String? lastMenuItemId;

  double? lastPrice;

  bool? lastAvailability;

  Object? operationError;

  Completer<String>? pendingCreate;

  int get watchCount => watchedRestaurantIds.length;

  // Simulate a repository operation error.
  void _throwIfRequired() {
    final error = operationError;

    if (error != null) {
      throw error;
    }
  }

  @override
  Stream<List<MenuItemModel>> watchMenuItems(String restaurantId) {
    watchedRestaurantIds.add(restaurantId);

    return menuController.stream;
  }

  @override
  Future<String> createMenuItem(MenuItemModel menuItem) async {
    calls.add('createMenuItem');

    lastMenuItem = menuItem;

    lastRestaurantId = menuItem.restaurantId;

    _throwIfRequired();

    if (pendingCreate != null) {
      return pendingCreate!.future;
    }

    return 'new_menu_item';
  }

  @override
  Future<void> updateMenuItem(MenuItemModel menuItem) async {
    calls.add('updateMenuItem');

    lastMenuItem = menuItem;

    lastRestaurantId = menuItem.restaurantId;

    lastMenuItemId = menuItem.id;

    _throwIfRequired();
  }

  @override
  Future<void> updateMenuItemPrice({
    required String restaurantId,
    required String menuItemId,
    required double price,
  }) async {
    calls.add('updateMenuItemPrice');

    lastRestaurantId = restaurantId;

    lastMenuItemId = menuItemId;

    lastPrice = price;

    _throwIfRequired();
  }

  @override
  Future<void> setMenuItemAvailability({
    required String restaurantId,
    required String menuItemId,
    required bool isAvailable,
  }) async {
    calls.add('setMenuItemAvailability');

    lastRestaurantId = restaurantId;

    lastMenuItemId = menuItemId;

    lastAvailability = isAvailable;

    _throwIfRequired();
  }

  @override
  Future<void> markAsUnavailable({
    required String restaurantId,
    required String menuItemId,
  }) async {
    await setMenuItemAvailability(
      restaurantId: restaurantId,
      menuItemId: menuItemId,
      isAvailable: false,
    );
  }

  @override
  Future<void> markAsAvailable({
    required String restaurantId,
    required String menuItemId,
  }) async {
    await setMenuItemAvailability(
      restaurantId: restaurantId,
      menuItemId: menuItemId,
      isAvailable: true,
    );
  }

  // Send sample data through the repository stream.
  void emitMenuItems(List<MenuItemModel> items) {
    menuController.add(items);
  }

  // Simulate a database loading error.
  void emitError(Object error) {
    menuController.addError(error);
  }

  // Release test resources.
  Future<void> dispose() async {
    await menuController.close();
  }
}

// Allow asynchronous stream events to complete.
Future<void> flushEvents() async {
  await Future<void>.delayed(Duration.zero);
}

void main() {
  late FakeAdminMenuRepository repository;

  late AdminMenuViewModel viewModel;

  late List<MenuItemModel> sampleMenuItems;

  late bool viewModelDisposed;

  setUp(() {
    repository = FakeAdminMenuRepository();

    viewModelDisposed = false;

    sampleMenuItems = [
      createTestMenuItem(),

      createTestMenuItem(
        id: 'menu_002',
        name: 'Chicken Kottu',
        description: 'Fresh kottu with chicken and spices.',
        price: 950.00,
      ),

      createTestMenuItem(
        id: 'menu_003',
        name: 'Mango Juice',
        description: 'Fresh mango drink.',
        category: 'Beverages',
        price: 350.00,
        isAvailable: false,
      ),
    ];

    viewModel = AdminMenuViewModel(
      restaurantId: 'restaurant_001',
      repository: repository,
    );
  });

  tearDown(() async {
    if (!viewModelDisposed) {
      viewModel.dispose();
    }

    await repository.dispose();
  });

  // Load the sample menu into the ViewModel.
  Future<void> loadSampleMenu() async {
    repository.emitMenuItems(sampleMenuItems);

    await flushEvents();
  }

  group('Admin Menu ViewModel - Loading and Statistics', () {
    // Test 01
    test('starts in the loading state', () {
      expect(viewModel.isLoading, isTrue);

      expect(viewModel.isBusy, isFalse);

      expect(viewModel.menuItems, isEmpty);

      expect(viewModel.loadError, isNull);

      expect(repository.watchCount, 1);

      expect(repository.watchedRestaurantIds, ['restaurant_001']);
    });

    // Test 02
    test('loads food items from the repository', () async {
      await loadSampleMenu();

      expect(viewModel.isLoading, isFalse);

      expect(viewModel.loadError, isNull);

      expect(viewModel.menuItems.length, 3);

      expect(viewModel.hasMenuItems, isTrue);
    });

    // Test 03
    test('handles an empty food menu', () async {
      repository.emitMenuItems([]);

      await flushEvents();

      expect(viewModel.isLoading, isFalse);

      expect(viewModel.menuItems, isEmpty);

      expect(viewModel.hasMenuItems, isFalse);

      expect(viewModel.totalMenuItems, 0);
    });

    // Test 04
    test('calculates food menu statistics correctly', () async {
      await loadSampleMenu();

      expect(viewModel.totalMenuItems, 3);

      expect(viewModel.availableMenuItems, 2);

      expect(viewModel.unavailableMenuItems, 1);
    });

    // Test 05
    test('receives real-time menu stream updates', () async {
      await loadSampleMenu();

      expect(viewModel.totalMenuItems, 3);

      repository.emitMenuItems([
        ...sampleMenuItems,

        createTestMenuItem(
          id: 'menu_004',
          name: 'Vegetable Fried Rice',
          price: 650.00,
        ),
      ]);

      await flushEvents();

      expect(viewModel.totalMenuItems, 4);

      expect(viewModel.availableMenuItems, 3);

      expect(viewModel.menuItems.any((item) => item.id == 'menu_004'), isTrue);
    });

    // Test 06
    test('returns unique and sorted food categories', () async {
      await loadSampleMenu();

      expect(viewModel.categories, ['Beverages', 'Main Course']);
    });

    // Test 07
    test('handles a repository stream error', () async {
      repository.emitError(StateError('Database loading failed.'));

      await flushEvents();

      expect(viewModel.isLoading, isFalse);

      expect(viewModel.loadError, isNotNull);
    });

    // Test 08
    test('refreshes the menu after a loading error', () async {
      repository.emitError(StateError('Database loading failed.'));

      await flushEvents();

      expect(viewModel.loadError, isNotNull);

      viewModel.refreshMenuItems();

      expect(viewModel.isLoading, isTrue);

      expect(repository.watchCount, 2);

      await loadSampleMenu();

      expect(viewModel.loadError, isNull);

      expect(viewModel.isLoading, isFalse);

      expect(viewModel.totalMenuItems, 3);
    });
  });

  group('Admin Menu ViewModel - Search and Filtering', () {
    setUp(() async {
      await loadSampleMenu();
    });

    // Test 09
    test('searches food items by name without case sensitivity', () {
      viewModel.setSearchQuery('CHICKEN');

      expect(viewModel.filteredMenuItems.length, 2);

      expect(
        viewModel.filteredMenuItems.every(
          (item) => item.name.toLowerCase().contains('chicken'),
        ),
        isTrue,
      );
    });

    // Test 10
    test('searches food items by description', () {
      viewModel.setSearchQuery('spices');

      expect(viewModel.filteredMenuItems.length, 1);

      expect(viewModel.filteredMenuItems.single.name, 'Chicken Kottu');
    });

    // Test 11
    test('searches food items by category', () {
      viewModel.setSearchQuery('Beverages');

      expect(viewModel.filteredMenuItems.length, 1);

      expect(viewModel.filteredMenuItems.single.name, 'Mango Juice');
    });

    // Test 12
    test('returns empty results for an unmatched search', () {
      viewModel.setSearchQuery('XYZ123');

      expect(viewModel.filteredMenuItems, isEmpty);

      expect(viewModel.totalMenuItems, 3);
    });

    // Test 13
    test('clears search and restores food items', () {
      viewModel.setSearchQuery('Chicken');

      expect(viewModel.filteredMenuItems.length, 2);

      viewModel.clearSearch();

      expect(viewModel.searchQuery, isEmpty);

      expect(viewModel.filteredMenuItems.length, 3);
    });

    // Test 14
    test('filters food items by category', () {
      viewModel.setCategory('Main Course');

      expect(viewModel.selectedCategory, 'Main Course');

      expect(viewModel.filteredMenuItems.length, 2);

      expect(
        viewModel.filteredMenuItems.every(
          (item) => item.category == 'Main Course',
        ),
        isTrue,
      );
    });

    // Test 15
    test('ignores an invalid food category', () {
      viewModel.setCategory('Main Course');

      viewModel.setCategory('Unknown Category');

      expect(viewModel.selectedCategory, 'Main Course');

      expect(viewModel.filteredMenuItems.length, 2);
    });

    // Test 16
    test('clears the selected category', () {
      viewModel.setCategory('Beverages');

      expect(viewModel.filteredMenuItems.length, 1);

      viewModel.clearCategory();

      expect(viewModel.selectedCategory, isNull);

      expect(viewModel.filteredMenuItems.length, 3);
    });

    // Test 17
    test('filters available food items', () {
      viewModel.setFilter(AdminMenuFilter.available);

      expect(viewModel.filteredMenuItems.length, 2);

      expect(
        viewModel.filteredMenuItems.every((item) => item.isAvailable),
        isTrue,
      );
    });

    // Test 18
    test('filters unavailable food items', () {
      viewModel.setFilter(AdminMenuFilter.unavailable);

      expect(viewModel.filteredMenuItems.length, 1);

      expect(viewModel.filteredMenuItems.single.name, 'Mango Juice');

      expect(viewModel.filteredMenuItems.single.isAvailable, isFalse);
    });

    // Test 19
    test('displays all food items using the all filter', () {
      viewModel.setFilter(AdminMenuFilter.unavailable);

      viewModel.setFilter(AdminMenuFilter.all);

      expect(viewModel.filteredMenuItems.length, 3);

      expect(viewModel.selectedFilter, AdminMenuFilter.all);
    });

    // Test 20
    test('combines search category and availability filters', () {
      viewModel.setSearchQuery('Kottu');

      viewModel.setCategory('Main Course');

      viewModel.setFilter(AdminMenuFilter.available);

      expect(viewModel.filteredMenuItems.length, 1);

      expect(viewModel.filteredMenuItems.single.name, 'Chicken Kottu');
    });

    // Test 21
    test('resets all search and filter settings', () {
      viewModel.setSearchQuery('Chicken');

      viewModel.setCategory('Main Course');

      viewModel.setFilter(AdminMenuFilter.available);

      viewModel.resetFilters();

      expect(viewModel.searchQuery, isEmpty);

      expect(viewModel.selectedCategory, isNull);

      expect(viewModel.selectedFilter, AdminMenuFilter.all);

      expect(viewModel.filteredMenuItems.length, 3);
    });

    // Test 22
    test('clears a category when it no longer exists', () async {
      viewModel.setCategory('Beverages');

      repository.emitMenuItems([sampleMenuItems[0], sampleMenuItems[1]]);

      await flushEvents();

      expect(viewModel.selectedCategory, isNull);

      expect(viewModel.categories, ['Main Course']);

      expect(viewModel.filteredMenuItems.length, 2);
    });
  });

  group('Admin Menu ViewModel - Food Management Operations', () {
    setUp(() async {
      await loadSampleMenu();
    });

    // Test 23
    test('creates a food item successfully', () async {
      final menuItem = createTestMenuItem(
        id: '',
        name: 'Vegetable Fried Rice',
        price: 650.00,
      );

      final success = await viewModel.createMenuItem(menuItem);

      expect(success, isTrue);

      expect(repository.calls, ['createMenuItem']);

      expect(repository.lastMenuItem?.name, 'Vegetable Fried Rice');

      expect(viewModel.successMessage, 'Food item added successfully.');

      expect(viewModel.errorMessage, isNull);

      expect(viewModel.isBusy, isFalse);
    });

    // Test 24
    test('updates food item details successfully', () async {
      final menuItem = createTestMenuItem(
        name: 'Special Chicken Fried Rice',
        description: 'Updated food description.',
      );

      final success = await viewModel.updateMenuItem(menuItem);

      expect(success, isTrue);

      expect(repository.calls, ['updateMenuItem']);

      expect(repository.lastMenuItem?.name, 'Special Chicken Fried Rice');

      expect(repository.lastMenuItemId, 'menu_001');

      expect(viewModel.successMessage, 'Food item updated successfully.');
    });

    // Test 25
    test('updates only the selected food item price', () async {
      final success = await viewModel.updateMenuItemPrice(
        menuItemId: 'menu_001',
        price: 900.00,
      );

      expect(success, isTrue);

      expect(repository.calls, ['updateMenuItemPrice']);

      expect(repository.lastRestaurantId, 'restaurant_001');

      expect(repository.lastMenuItemId, 'menu_001');

      expect(repository.lastPrice, 900.00);

      expect(repository.lastMenuItem, isNull);

      expect(viewModel.successMessage, 'Food item price updated successfully.');
    });

    // Test 26
    test('changes food item availability successfully', () async {
      final success = await viewModel.setMenuItemAvailability(
        menuItemId: 'menu_001',
        isAvailable: false,
      );

      expect(success, isTrue);

      expect(repository.calls, ['setMenuItemAvailability']);

      expect(repository.lastAvailability, isFalse);

      expect(repository.lastMenuItemId, 'menu_001');

      expect(viewModel.successMessage, 'Food item marked as unavailable.');
    });

    // Test 27
    test('marks an unavailable food item as available', () async {
      final success = await viewModel.markAsAvailable('menu_003');

      expect(success, isTrue);

      expect(repository.lastAvailability, isTrue);

      expect(repository.lastMenuItemId, 'menu_003');

      expect(viewModel.successMessage, 'Food item marked as available.');
    });

    // Test 28
    test('marks an available food item as unavailable', () async {
      final success = await viewModel.markAsUnavailable('menu_001');

      expect(success, isTrue);

      expect(repository.lastAvailability, isFalse);

      expect(repository.lastMenuItemId, 'menu_001');

      expect(viewModel.successMessage, 'Food item marked as unavailable.');
    });

    // Test 29
    test('rejects creating a food item for another restaurant', () async {
      final menuItem = createTestMenuItem(restaurantId: 'restaurant_002');

      final success = await viewModel.createMenuItem(menuItem);

      expect(success, isFalse);

      expect(repository.calls, isEmpty);

      expect(viewModel.errorMessage, isNotNull);

      expect(viewModel.isBusy, isFalse);
    });

    // Test 30
    test('rejects updating a food item from another restaurant', () async {
      final menuItem = createTestMenuItem(restaurantId: 'restaurant_002');

      final success = await viewModel.updateMenuItem(menuItem);

      expect(success, isFalse);

      expect(repository.calls, isEmpty);

      expect(viewModel.errorMessage, isNotNull);
    });
  });

  group('Admin Menu ViewModel - Errors and Lifecycle', () {
    setUp(() async {
      await loadSampleMenu();
    });

    // Test 31
    test('displays repository validation error messages', () async {
      repository.operationError = ArgumentError('Invalid food price.');

      final success = await viewModel.updateMenuItemPrice(
        menuItemId: 'menu_001',
        price: -500.00,
      );

      expect(success, isFalse);

      expect(viewModel.errorMessage, 'Invalid food price.');

      expect(viewModel.successMessage, isNull);

      expect(viewModel.isBusy, isFalse);
    });

    // Test 32
    test('handles unexpected repository operation errors', () async {
      repository.operationError = StateError('Unexpected repository error.');

      final success = await viewModel.createMenuItem(
        createTestMenuItem(id: ''),
      );

      expect(success, isFalse);

      expect(viewModel.errorMessage, isNotNull);

      expect(viewModel.successMessage, isNull);

      expect(viewModel.isBusy, isFalse);
    });

    // Test 33
    test('handles Firebase permission denied errors', () async {
      repository.operationError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );

      final success = await viewModel.updateMenuItemPrice(
        menuItemId: 'menu_001',
        price: 900.00,
      );

      expect(success, isFalse);

      expect(
        viewModel.errorMessage,
        'You do not have permission to perform this operation.',
      );

      expect(viewModel.isBusy, isFalse);
    });

    // Test 34
    test('prevents duplicate operations while busy', () async {
      repository.pendingCreate = Completer<String>();

      final firstOperation = viewModel.createMenuItem(
        createTestMenuItem(id: '', name: 'Vegetable Fried Rice'),
      );

      expect(viewModel.isBusy, isTrue);

      try {
        final secondOperation = await viewModel.createMenuItem(
          createTestMenuItem(id: '', name: 'Chocolate Milkshake'),
        );

        expect(secondOperation, isFalse);

        expect(repository.calls, ['createMenuItem']);
      } finally {
        repository.pendingCreate!.complete('new_menu_item');

        await firstOperation;
      }

      expect(await firstOperation, isTrue);

      expect(viewModel.isBusy, isFalse);
    });

    // Test 35
    test('clears success and error messages', () async {
      await viewModel.createMenuItem(createTestMenuItem(id: ''));

      expect(viewModel.successMessage, isNotNull);

      viewModel.clearMessages();

      expect(viewModel.successMessage, isNull);

      expect(viewModel.errorMessage, isNull);

      repository.operationError = ArgumentError('Invalid food data.');

      await viewModel.createMenuItem(createTestMenuItem(id: ''));

      expect(viewModel.errorMessage, isNotNull);

      viewModel.clearMessages();

      expect(viewModel.errorMessage, isNull);

      expect(viewModel.successMessage, isNull);
    });

    // Test 36
    test('stops receiving menu updates after disposal', () async {
      int notificationCount = 0;

      viewModel.addListener(() {
        notificationCount++;
      });

      repository.emitMenuItems(sampleMenuItems);

      await flushEvents();

      expect(notificationCount, greaterThan(0));

      final previousCount = notificationCount;

      viewModel.dispose();

      viewModelDisposed = true;

      repository.emitMenuItems([
        createTestMenuItem(id: 'menu_004', name: 'Chocolate Milkshake'),
      ]);

      await flushEvents();

      expect(notificationCount, previousCount);
    });
  });
}
