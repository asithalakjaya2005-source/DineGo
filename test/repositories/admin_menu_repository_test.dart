import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/menu_item_model.dart';
import 'package:dine_go/repositories/admin_menu_repository.dart';
import 'package:dine_go/services/admin_menu_service.dart';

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

// Fake service used to avoid accessing the real Firebase database.
class FakeAdminMenuService extends Fake implements AdminMenuService {
  final List<String> calls = [];

  List<MenuItemModel> menuItems = [];

  MenuItemModel? lastMenuItem;

  String? lastRestaurantId;
  String? lastMenuItemId;

  double? lastPrice;

  bool? lastAvailability;

  @override
  Stream<List<MenuItemModel>> watchMenuItems(String restaurantId) {
    calls.add('watchMenuItems');

    lastRestaurantId = restaurantId;

    return Stream.value(menuItems);
  }

  @override
  Future<MenuItemModel?> getMenuItemById({
    required String restaurantId,
    required String menuItemId,
  }) async {
    calls.add('getMenuItemById');

    lastRestaurantId = restaurantId;
    lastMenuItemId = menuItemId;

    for (final item in menuItems) {
      if (item.id == menuItemId && item.restaurantId == restaurantId) {
        return item;
      }
    }

    return null;
  }

  @override
  Future<String> createMenuItem(MenuItemModel menuItem) async {
    calls.add('createMenuItem');

    lastMenuItem = menuItem;
    lastRestaurantId = menuItem.restaurantId;

    return 'new_menu_item';
  }

  @override
  Future<void> updateMenuItem(MenuItemModel menuItem) async {
    calls.add('updateMenuItem');

    lastMenuItem = menuItem;
    lastRestaurantId = menuItem.restaurantId;
    lastMenuItemId = menuItem.id;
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
}

void main() {
  late FakeAdminMenuService service;

  late AdminMenuRepository repository;

  setUp(() {
    service = FakeAdminMenuService();

    repository = AdminMenuRepository(service: service);

    service.menuItems = [
      createTestMenuItem(),
      createTestMenuItem(
        id: 'menu_002',
        name: 'Mango Juice',
        category: 'Beverages',
        price: 350.00,
      ),
    ];
  });

  // Verify that invalid operations never reach the service.
  Future<void> expectRejected(Future<dynamic> Function() action) async {
    await expectLater(Future<dynamic>.sync(action), throwsArgumentError);

    expect(service.calls, isEmpty);
  }

  group('Admin Menu Repository - Valid Operations', () {
    // Test 01
    test('returns menu items from selected restaurant', () async {
      final items = await repository.watchMenuItems('restaurant_001').first;

      expect(items.length, 2);

      expect(items.first.name, 'Chicken Fried Rice');

      expect(service.lastRestaurantId, 'restaurant_001');

      expect(service.calls, ['watchMenuItems']);
    });

    // Test 02
    test('returns an existing food item by ID', () async {
      final item = await repository.getMenuItemById(
        restaurantId: 'restaurant_001',
        menuItemId: 'menu_001',
      );

      expect(item, isNotNull);

      expect(item!.id, 'menu_001');

      expect(item.name, 'Chicken Fried Rice');

      expect(service.calls, ['getMenuItemById']);
    });

    // Test 03
    test('returns null when food item does not exist', () async {
      final item = await repository.getMenuItemById(
        restaurantId: 'restaurant_001',
        menuItemId: 'missing_menu_item',
      );

      expect(item, isNull);
    });

    // Test 04
    test('creates a valid food item', () async {
      final menuItem = createTestMenuItem(
        id: '',
        name: 'Vegetable Fried Rice',
        price: 650.00,
      );

      final id = await repository.createMenuItem(menuItem);

      expect(id, 'new_menu_item');

      expect(service.lastMenuItem?.name, 'Vegetable Fried Rice');

      expect(service.lastMenuItem?.price, 650.00);

      expect(service.calls, ['createMenuItem']);
    });

    // Test 05
    test('updates existing food item details', () async {
      final menuItem = createTestMenuItem(
        name: 'Special Chicken Fried Rice',
        description: 'Updated food description.',
      );

      await repository.updateMenuItem(menuItem);

      expect(service.lastMenuItem?.name, 'Special Chicken Fried Rice');

      expect(service.lastMenuItem?.description, 'Updated food description.');

      expect(service.lastMenuItemId, 'menu_001');

      expect(service.calls, ['updateMenuItem']);
    });

    // Test 06
    test('updates only the selected food item price', () async {
      await repository.updateMenuItemPrice(
        restaurantId: 'restaurant_001',
        menuItemId: 'menu_001',
        price: 950.00,
      );

      expect(service.lastRestaurantId, 'restaurant_001');

      expect(service.lastMenuItemId, 'menu_001');

      expect(service.lastPrice, 950.00);

      expect(service.lastMenuItem, isNull);

      expect(service.calls, ['updateMenuItemPrice']);
    });

    // Test 07
    test('changes food item availability to false', () async {
      await repository.setMenuItemAvailability(
        restaurantId: 'restaurant_001',
        menuItemId: 'menu_001',
        isAvailable: false,
      );

      expect(service.lastAvailability, isFalse);

      expect(service.lastMenuItemId, 'menu_001');

      expect(service.calls, ['setMenuItemAvailability']);
    });

    // Test 08
    test('changes food item availability to true', () async {
      await repository.setMenuItemAvailability(
        restaurantId: 'restaurant_001',
        menuItemId: 'menu_001',
        isAvailable: true,
      );

      expect(service.lastAvailability, isTrue);

      expect(service.calls, ['setMenuItemAvailability']);
    });

    // Test 09
    test('marks a food item as unavailable', () async {
      await repository.markAsUnavailable(
        restaurantId: 'restaurant_001',
        menuItemId: 'menu_001',
      );

      expect(service.lastAvailability, isFalse);

      expect(service.lastRestaurantId, 'restaurant_001');
    });

    // Test 10
    test('marks a food item as available', () async {
      await repository.markAsAvailable(
        restaurantId: 'restaurant_001',
        menuItemId: 'menu_001',
      );

      expect(service.lastAvailability, isTrue);

      expect(service.lastMenuItemId, 'menu_001');
    });

    // Test 11
    test('accepts a valid HTTPS image URL', () async {
      final menuItem = createTestMenuItem(
        id: '',
        imageUrl: 'https://example.com/food.jpg',
      );

      await repository.createMenuItem(menuItem);

      expect(service.lastMenuItem?.imageUrl, 'https://example.com/food.jpg');
    });

    // Test 12
    test('accepts the minimum valid price', () async {
      await repository.updateMenuItemPrice(
        restaurantId: 'restaurant_001',
        menuItemId: 'menu_001',
        price: 0.01,
      );

      expect(service.lastPrice, 0.01);
    });

    // Test 13
    test('accepts the maximum valid price', () async {
      await repository.updateMenuItemPrice(
        restaurantId: 'restaurant_001',
        menuItemId: 'menu_001',
        price: 1000000.00,
      );

      expect(service.lastPrice, 1000000.00);
    });

    // Test 14
    test('accepts prices with two decimal places', () async {
      await repository.updateMenuItemPrice(
        restaurantId: 'restaurant_001',
        menuItemId: 'menu_001',
        price: 750.25,
      );

      expect(service.lastPrice, 750.25);
    });
  });

  group('Admin Menu Repository - Restaurant ID Validation', () {
    final invalidRestaurantIds = ['', '   ', 'restaurant/001', '..'];

    // Tests 15-18
    for (final restaurantId in invalidRestaurantIds) {
      test('rejects invalid restaurant ID "$restaurantId"', () async {
        final menuItem = createTestMenuItem(restaurantId: restaurantId);

        await expectRejected(() => repository.createMenuItem(menuItem));
      });
    }
  });

  group('Admin Menu Repository - Menu Item ID Validation', () {
    final invalidMenuItemIds = ['', '   ', 'menu/001', '..'];

    // Tests 19-22
    for (final menuItemId in invalidMenuItemIds) {
      test('rejects invalid menu item ID "$menuItemId"', () async {
        final menuItem = createTestMenuItem(id: menuItemId);

        await expectRejected(() => repository.updateMenuItem(menuItem));
      });
    }
  });

  group('Admin Menu Repository - Name Validation', () {
    final invalidNames = ['', 'A', List.filled(101, 'A').join()];

    // Tests 23-25
    for (int index = 0; index < invalidNames.length; index++) {
      test('rejects invalid food name case ${index + 1}', () async {
        final menuItem = createTestMenuItem(name: invalidNames[index]);

        await expectRejected(() => repository.createMenuItem(menuItem));
      });
    }
  });

  group('Admin Menu Repository - Description Validation', () {
    final invalidDescriptions = ['', List.filled(501, 'D').join()];

    // Tests 26-27
    for (int index = 0; index < invalidDescriptions.length; index++) {
      test('rejects invalid description case ${index + 1}', () async {
        final menuItem = createTestMenuItem(
          description: invalidDescriptions[index],
        );

        await expectRejected(() => repository.createMenuItem(menuItem));
      });
    }
  });

  group('Admin Menu Repository - Category Validation', () {
    final invalidCategories = ['', List.filled(51, 'C').join()];

    // Tests 28-29
    for (int index = 0; index < invalidCategories.length; index++) {
      test('rejects invalid category case ${index + 1}', () async {
        final menuItem = createTestMenuItem(category: invalidCategories[index]);

        await expectRejected(() => repository.createMenuItem(menuItem));
      });
    }
  });

  group('Admin Menu Repository - Price Validation', () {
    final invalidPrices = <double>[
      0.00,
      -500.00,
      1000001.00,
      0.001,
      750.567,
      double.nan,
      double.infinity,
      double.negativeInfinity,
    ];

    // Tests 30-37
    for (final price in invalidPrices) {
      test('rejects invalid food price $price', () async {
        final menuItem = createTestMenuItem(price: price);

        await expectRejected(() => repository.createMenuItem(menuItem));
      });
    }
  });

  group('Admin Menu Repository - Image URL Validation', () {
    final invalidUrls = [
      'invalid-image-url',
      'ftp://example.com/food.jpg',
      'https://user:pass@example.com/food.jpg',
      'https://example.com/food image.jpg',
    ];

    // Tests 38-41
    for (final imageUrl in invalidUrls) {
      test('rejects invalid image URL "$imageUrl"', () async {
        final menuItem = createTestMenuItem(imageUrl: imageUrl);

        await expectRejected(() => repository.createMenuItem(menuItem));
      });
    }
  });

  group('Admin Menu Repository - Invalid Update Operations', () {
    // Test 42
    test('rejects updating a food item with an invalid name', () async {
      final menuItem = createTestMenuItem(name: '');

      await expectRejected(() => repository.updateMenuItem(menuItem));
    });

    // Test 43
    test('rejects updating a food item with a negative price', () async {
      await expectRejected(
        () => repository.updateMenuItemPrice(
          restaurantId: 'restaurant_001',
          menuItemId: 'menu_001',
          price: -100.00,
        ),
      );
    });

    // Test 44
    test('rejects availability update with an invalid ID', () async {
      await expectRejected(
        () => repository.setMenuItemAvailability(
          restaurantId: 'restaurant_001',
          menuItemId: '',
          isAvailable: false,
        ),
      );
    });
  });
}
