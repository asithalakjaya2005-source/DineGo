import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/restaurant_model.dart';
import 'package:dine_go/repositories/admin_restaurant_repository.dart';
import 'package:dine_go/services/admin_restaurant_service.dart';

// Fake service for testing without connecting to Firebase.
class FakeAdminRestaurantService implements AdminRestaurantService {
  List<RestaurantModel> restaurantList = [];

  final List<RestaurantModel> createdRestaurants = [];

  final List<RestaurantModel> updatedRestaurants = [];

  String? requestedRestaurantId;
  String? statusRestaurantId;

  bool? updatedActiveStatus;

  int statusUpdateCount = 0;

  Object? createError;

  // Opening hours operation tracking.
  String? openingHoursRestaurantId;
  String? clearedRestaurantId;

  String? updatedOpeningTime;
  String? updatedClosingTime;

  int openingHoursUpdateCount = 0;
  int openingHoursClearCount = 0;

  Object? openingHoursUpdateError;
  Object? openingHoursClearError;

  @override
  Stream<List<RestaurantModel>> watchRestaurants() {
    return Stream.value(restaurantList);
  }

  @override
  Future<RestaurantModel?> getRestaurantById(String restaurantId) async {
    requestedRestaurantId = restaurantId;

    for (final restaurant in restaurantList) {
      if (restaurant.id == restaurantId) {
        return restaurant;
      }
    }

    return null;
  }

  @override
  Future<String> createRestaurant(RestaurantModel restaurant) async {
    final error = createError;

    if (error != null) {
      throw error;
    }

    createdRestaurants.add(restaurant);

    return 'generated_restaurant_id';
  }

  @override
  Future<void> updateRestaurant(RestaurantModel restaurant) async {
    updatedRestaurants.add(restaurant);
  }

  @override
  Future<void> setRestaurantActive({
    required String restaurantId,
    required bool isActive,
  }) async {
    statusRestaurantId = restaurantId;
    updatedActiveStatus = isActive;

    statusUpdateCount++;
  }

  @override
  Future<void> deactivateRestaurant(String restaurantId) async {
    await setRestaurantActive(restaurantId: restaurantId, isActive: false);
  }

  @override
  Future<void> reactivateRestaurant(String restaurantId) async {
    await setRestaurantActive(restaurantId: restaurantId, isActive: true);
  }

  // Simulate updating restaurant opening hours.
  @override
  Future<void> updateOpeningHours({
    required String restaurantId,
    required String openingTime,
    required String closingTime,
  }) async {
    openingHoursUpdateCount++;

    openingHoursRestaurantId = restaurantId;

    updatedOpeningTime = openingTime;
    updatedClosingTime = closingTime;

    final error = openingHoursUpdateError;

    if (error != null) {
      throw error;
    }
  }

  // Simulate clearing restaurant opening hours.
  @override
  Future<void> clearOpeningHours(String restaurantId) async {
    openingHoursClearCount++;

    clearedRestaurantId = restaurantId;

    final error = openingHoursClearError;

    if (error != null) {
      throw error;
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }
}

// Create reusable restaurant test data.
RestaurantModel createTestRestaurant({
  String id = 'restaurant_001',
  String name = 'DineGo Test Restaurant',
  String description = 'A sample restaurant for testing.',
  String category = 'Sri Lankan',
  String address = 'Colombo, Sri Lanka',
  double latitude = 6.9271,
  double longitude = 79.8612,
  String imageUrl = '',
  bool isActive = true,
  String openingTime = '',
  String closingTime = '',
  String phoneNumber = '',
  String whatsappNumber = '',
  String email = '',
  String websiteUrl = '',
}) {
  return RestaurantModel(
    id: id,
    name: name,
    description: description,
    category: category,
    address: address,
    latitude: latitude,
    longitude: longitude,
    rating: 0.0,
    reviewCount: 0,
    imageUrl: imageUrl,
    isActive: isActive,
    openingTime: openingTime,
    closingTime: closingTime,
    phoneNumber: phoneNumber,
    whatsappNumber: whatsappNumber,
    email: email,
    websiteUrl: websiteUrl,
  );
}

void main() {
  late FakeAdminRestaurantService fakeService;

  late AdminRestaurantRepository repository;

  setUp(() {
    fakeService = FakeAdminRestaurantService();

    repository = AdminRestaurantRepository(service: fakeService);
  });

  group('AdminRestaurantRepository - Read Operations', () {
    // TC01
    test('Returns all restaurants from the service', () async {
      final activeRestaurant = createTestRestaurant();

      final inactiveRestaurant = createTestRestaurant(
        id: 'restaurant_002',
        name: 'Inactive Restaurant',
        isActive: false,
      );

      fakeService.restaurantList = [activeRestaurant, inactiveRestaurant];

      final result = await repository.watchRestaurants().first;

      expect(result.length, 2);
      expect(result.first.name, activeRestaurant.name);
      expect(result.last.isActive, isFalse);
    });

    // TC02
    test('Returns restaurant using its ID', () async {
      final restaurant = createTestRestaurant();

      fakeService.restaurantList = [restaurant];

      final result = await repository.getRestaurantById(restaurant.id);

      expect(result, isNotNull);
      expect(result?.id, restaurant.id);
      expect(fakeService.requestedRestaurantId, restaurant.id);
    });

    // TC03
    test('Returns null when restaurant does not exist', () async {
      final result = await repository.getRestaurantById('missing_restaurant');

      expect(result, isNull);
    });
  });

  group('AdminRestaurantRepository - Create Operations', () {
    // TC04
    test('Creates a valid restaurant successfully', () async {
      final restaurant = createTestRestaurant(id: '');

      final result = await repository.createRestaurant(restaurant);

      expect(result, 'generated_restaurant_id');

      expect(fakeService.createdRestaurants.length, 1);

      expect(fakeService.createdRestaurants.first.name, restaurant.name);
    });

    // TC05
    test('Accepts valid opening and closing times', () async {
      final restaurant = createTestRestaurant(
        openingTime: '08:00',
        closingTime: '22:00',
      );

      await repository.createRestaurant(restaurant);

      expect(fakeService.createdRestaurants.length, 1);

      expect(fakeService.createdRestaurants.first.openingTime, '08:00');

      expect(fakeService.createdRestaurants.first.closingTime, '22:00');
    });

    // TC06
    test('Rejects incomplete opening hours', () async {
      final restaurant = createTestRestaurant(
        openingTime: '08:00',
        closingTime: '',
      );

      await expectLater(
        repository.createRestaurant(restaurant),
        throwsArgumentError,
      );

      expect(fakeService.createdRestaurants, isEmpty);
    });

    // TC07
    test('Rejects identical opening and closing times', () async {
      final restaurant = createTestRestaurant(
        openingTime: '08:00',
        closingTime: '08:00',
      );

      await expectLater(
        repository.createRestaurant(restaurant),
        throwsArgumentError,
      );

      expect(fakeService.createdRestaurants, isEmpty);
    });

    // TC08
    test('Rejects invalid opening time format', () async {
      final restaurant = createTestRestaurant(
        openingTime: '25:00',
        closingTime: '22:00',
      );

      await expectLater(
        repository.createRestaurant(restaurant),
        throwsArgumentError,
      );

      expect(fakeService.createdRestaurants, isEmpty);
    });
  });

  group('AdminRestaurantRepository - Update Operations', () {
    // TC09
    test('Updates restaurant details successfully', () async {
      final restaurant = createTestRestaurant(
        name: 'Updated Restaurant',
        category: 'Indian',

        // Opening hours are managed separately.
        openingTime: 'legacy_value',
      );

      await repository.updateRestaurant(restaurant);

      expect(fakeService.updatedRestaurants.length, 1);

      expect(fakeService.updatedRestaurants.first.name, 'Updated Restaurant');

      expect(fakeService.updatedRestaurants.first.category, 'Indian');
    });

    // TC10
    test('Rejects update when restaurant ID is empty', () async {
      final restaurant = createTestRestaurant(id: '');

      await expectLater(
        repository.updateRestaurant(restaurant),
        throwsArgumentError,
      );

      expect(fakeService.updatedRestaurants, isEmpty);
    });
  });

  group('AdminRestaurantRepository - Status Operations', () {
    // TC11
    test('Updates restaurant active status', () async {
      await repository.setRestaurantActive(
        restaurantId: 'restaurant_001',
        isActive: true,
      );

      expect(fakeService.statusRestaurantId, 'restaurant_001');

      expect(fakeService.updatedActiveStatus, isTrue);
      expect(fakeService.statusUpdateCount, 1);
    });

    // TC12
    test('Deactivates a restaurant successfully', () async {
      await repository.deactivateRestaurant('restaurant_001');

      expect(fakeService.statusRestaurantId, 'restaurant_001');

      expect(fakeService.updatedActiveStatus, isFalse);
      expect(fakeService.statusUpdateCount, 1);
    });

    // TC13
    test('Reactivates a restaurant successfully', () async {
      await repository.reactivateRestaurant('restaurant_001');

      expect(fakeService.statusRestaurantId, 'restaurant_001');

      expect(fakeService.updatedActiveStatus, isTrue);
      expect(fakeService.statusUpdateCount, 1);
    });

    // TC14
    test('Rejects status update with an empty ID', () async {
      await expectLater(
        repository.setRestaurantActive(restaurantId: ' ', isActive: false),
        throwsArgumentError,
      );

      expect(fakeService.statusUpdateCount, 0);
    });
  });

  group('AdminRestaurantRepository - Error Handling', () {
    // TC15
    test('Propagates service errors to the caller', () async {
      final error = StateError('Database operation failed');

      fakeService.createError = error;

      await expectLater(
        repository.createRestaurant(createTestRestaurant()),
        throwsA(same(error)),
      );

      expect(fakeService.createdRestaurants, isEmpty);
    });

    // TC16
    test('Rejects invalid restaurant information during update', () async {
      final restaurant = createTestRestaurant(name: '');

      await expectLater(
        repository.updateRestaurant(restaurant),
        throwsArgumentError,
      );

      expect(fakeService.updatedRestaurants, isEmpty);
    });
  });

  group('AdminRestaurantRepository - Input Validation', () {
    final invalidRestaurants = <String, RestaurantModel>{
      // TC17
      'Rejects a restaurant name that is too short': createTestRestaurant(
        name: 'A',
      ),

      // TC18
      'Rejects a restaurant name that is too long': createTestRestaurant(
        name: List.filled(101, 'A').join(),
      ),

      // TC19
      'Rejects an empty description': createTestRestaurant(description: '   '),

      // TC20
      'Rejects a description that is too long': createTestRestaurant(
        description: List.filled(1001, 'A').join(),
      ),

      // TC21
      'Rejects an empty category': createTestRestaurant(category: ''),

      // TC22
      'Rejects a category that is too long': createTestRestaurant(
        category: List.filled(51, 'A').join(),
      ),

      // TC23
      'Rejects an empty address': createTestRestaurant(address: ''),

      // TC24
      'Rejects an address that is too long': createTestRestaurant(
        address: List.filled(251, 'A').join(),
      ),

      // TC25
      'Rejects invalid latitude': createTestRestaurant(latitude: 100.0),

      // TC26
      'Rejects invalid longitude': createTestRestaurant(longitude: 200.0),

      // TC27
      'Rejects NaN coordinates': createTestRestaurant(latitude: double.nan),

      // TC28
      'Rejects infinite coordinates': createTestRestaurant(
        longitude: double.infinity,
      ),

      // TC29
      'Rejects an invalid image URL': createTestRestaurant(
        imageUrl: 'invalidimage',
      ),

      // TC30
      'Rejects an invalid phone number': createTestRestaurant(
        phoneNumber: '123',
      ),

      // TC31
      'Rejects an invalid WhatsApp number': createTestRestaurant(
        whatsappNumber: '12345',
      ),

      // TC32
      'Rejects an invalid email address': createTestRestaurant(
        email: 'invalidemail',
      ),

      // TC33
      'Rejects an invalid website URL': createTestRestaurant(
        websiteUrl: 'invalidwebsite',
      ),
    };

    for (final entry in invalidRestaurants.entries) {
      test(entry.key, () async {
        await expectLater(
          repository.createRestaurant(entry.value),
          throwsArgumentError,
        );

        // Invalid data must not reach the database service.
        expect(fakeService.createdRestaurants, isEmpty);
      });
    }
  });

  // Opening hours management repository tests.
  group('AdminRestaurantRepository - Opening Hours', () {
    // Reusable helper for verifying invalid opening hours.
    Future<void> expectInvalidHours({
      String restaurantId = 'restaurant_001',
      required String openingTime,
      required String closingTime,
    }) async {
      await expectLater(
        repository.updateOpeningHours(
          restaurantId: restaurantId,
          openingTime: openingTime,
          closingTime: closingTime,
        ),
        throwsArgumentError,
      );

      expect(fakeService.openingHoursUpdateCount, 0);
      expect(fakeService.openingHoursClearCount, 0);
    }

    // TC-AOH-R01: Normal opening hours.
    test('Updates valid normal opening hours', () async {
      await repository.updateOpeningHours(
        restaurantId: 'restaurant_001',
        openingTime: '08:00',
        closingTime: '22:00',
      );

      expect(fakeService.openingHoursRestaurantId, 'restaurant_001');

      expect(fakeService.updatedOpeningTime, '08:00');
      expect(fakeService.updatedClosingTime, '22:00');

      expect(fakeService.openingHoursUpdateCount, 1);
      expect(fakeService.openingHoursClearCount, 0);
    });

    // TC-AOH-R02: Overnight opening hours.
    test('Updates valid overnight opening hours', () async {
      await repository.updateOpeningHours(
        restaurantId: 'restaurant_001',
        openingTime: '18:00',
        closingTime: '02:00',
      );

      expect(fakeService.openingHoursRestaurantId, 'restaurant_001');

      expect(fakeService.updatedOpeningTime, '18:00');
      expect(fakeService.updatedClosingTime, '02:00');

      expect(fakeService.openingHoursUpdateCount, 1);
    });

    // TC-AOH-R03: Midnight opening time.
    test('Accepts midnight as the opening time', () async {
      await repository.updateOpeningHours(
        restaurantId: 'restaurant_001',
        openingTime: '00:00',
        closingTime: '12:00',
      );

      expect(fakeService.updatedOpeningTime, '00:00');
      expect(fakeService.updatedClosingTime, '12:00');

      expect(fakeService.openingHoursUpdateCount, 1);
    });

    // TC-AOH-R04: Midnight closing time.
    test('Accepts midnight as the closing time', () async {
      await repository.updateOpeningHours(
        restaurantId: 'restaurant_001',
        openingTime: '18:00',
        closingTime: '00:00',
      );

      expect(fakeService.updatedOpeningTime, '18:00');
      expect(fakeService.updatedClosingTime, '00:00');

      expect(fakeService.openingHoursUpdateCount, 1);
    });

    // TC-AOH-R05: Identical opening and closing times.
    test('Rejects identical opening and closing times during update', () async {
      await expectInvalidHours(openingTime: '08:00', closingTime: '08:00');

      await expectInvalidHours(openingTime: ' 08:00 ', closingTime: '08:00');
    });

    // TC-AOH-R06: Missing opening time.
    test('Rejects an empty opening time', () async {
      await expectInvalidHours(openingTime: '', closingTime: '22:00');

      await expectInvalidHours(openingTime: '   ', closingTime: '22:00');
    });

    // TC-AOH-R07: Missing closing time.
    test('Rejects an empty closing time', () async {
      await expectInvalidHours(openingTime: '08:00', closingTime: '');

      await expectInvalidHours(openingTime: '08:00', closingTime: '   ');
    });

    // TC-AOH-R08: Both times are empty.
    test('Rejects both empty times during an opening hours update', () async {
      await expectInvalidHours(openingTime: '', closingTime: '');

      await expectInvalidHours(openingTime: ' ', closingTime: ' ');
    });

    // TC-AOH-R09: Invalid hour values.
    test('Rejects invalid hour values', () async {
      for (final invalidTime in ['24:00', '25:00', '99:00', '-1:00']) {
        await expectInvalidHours(
          openingTime: invalidTime,
          closingTime: '22:00',
        );

        await expectInvalidHours(
          openingTime: '08:00',
          closingTime: invalidTime,
        );
      }
    });

    // TC-AOH-R10: Invalid minute values.
    test('Rejects invalid minute values', () async {
      for (final invalidTime in ['08:60', '12:99', '23:70']) {
        await expectInvalidHours(
          openingTime: invalidTime,
          closingTime: '22:00',
        );

        await expectInvalidHours(
          openingTime: '08:00',
          closingTime: invalidTime,
        );
      }
    });

    // TC-AOH-R11: Invalid time formats.
    test('Rejects unsupported time formats', () async {
      for (final invalidTime in [
        '8:00',
        '08:0',
        '0800',
        '08.00',
        '8 AM',
        '08:00 AM',
        '08:00:00',
        'invalid',
      ]) {
        await expectInvalidHours(
          openingTime: invalidTime,
          closingTime: '22:00',
        );

        await expectInvalidHours(
          openingTime: '08:00',
          closingTime: invalidTime,
        );
      }
    });

    // TC-AOH-R12: Whitespace handling.
    test('Trims whitespace from restaurant ID and opening hours', () async {
      await repository.updateOpeningHours(
        restaurantId: '  restaurant_001  ',
        openingTime: '  08:00  ',
        closingTime: '  22:00  ',
      );

      expect(fakeService.openingHoursRestaurantId, 'restaurant_001');

      expect(fakeService.updatedOpeningTime, '08:00');
      expect(fakeService.updatedClosingTime, '22:00');

      expect(fakeService.openingHoursUpdateCount, 1);
    });

    // TC-AOH-R13: Empty restaurant ID.
    test(
      'Rejects an empty restaurant ID during opening hours update',
      () async {
        for (final invalidId in ['', '   ']) {
          await expectInvalidHours(
            restaurantId: invalidId,
            openingTime: '08:00',
            closingTime: '22:00',
          );
        }
      },
    );

    // TC-AOH-R14: Invalid restaurant ID.
    test('Rejects invalid restaurant document IDs during update', () async {
      for (final invalidId in [
        '.',
        '..',
        '/',
        'restaurant/001',
        'restaurants/restaurant_001',
      ]) {
        await expectInvalidHours(
          restaurantId: invalidId,
          openingTime: '08:00',
          closingTime: '22:00',
        );
      }
    });

    // TC-AOH-R15: Clear opening hours.
    test('Clears restaurant opening hours successfully', () async {
      await repository.clearOpeningHours('  restaurant_001  ');

      expect(fakeService.clearedRestaurantId, 'restaurant_001');

      expect(fakeService.openingHoursClearCount, 1);
      expect(fakeService.openingHoursUpdateCount, 0);

      expect(fakeService.statusUpdateCount, 0);
      expect(fakeService.updatedRestaurants, isEmpty);
    });

    // TC-AOH-R16: Invalid ID during clearing.
    test(
      'Rejects invalid restaurant IDs when clearing opening hours',
      () async {
        for (final invalidId in ['', '   ', '.', '..', '/', 'restaurant/001']) {
          await expectLater(
            repository.clearOpeningHours(invalidId),
            throwsArgumentError,
          );
        }

        expect(fakeService.openingHoursClearCount, 0);
        expect(fakeService.openingHoursUpdateCount, 0);

        expect(fakeService.clearedRestaurantId, isNull);
      },
    );

    // TC-AOH-R17: Restaurant-specific operations.
    test('Forwards the correct restaurant ID for each operation', () async {
      await repository.updateOpeningHours(
        restaurantId: 'restaurant_001',
        openingTime: '08:00',
        closingTime: '22:00',
      );

      expect(fakeService.openingHoursRestaurantId, 'restaurant_001');

      await repository.updateOpeningHours(
        restaurantId: 'restaurant_002',
        openingTime: '18:00',
        closingTime: '02:00',
      );

      expect(fakeService.openingHoursRestaurantId, 'restaurant_002');

      expect(fakeService.updatedOpeningTime, '18:00');
      expect(fakeService.updatedClosingTime, '02:00');

      await repository.clearOpeningHours('restaurant_003');

      expect(fakeService.clearedRestaurantId, 'restaurant_003');

      expect(fakeService.openingHoursUpdateCount, 2);
      expect(fakeService.openingHoursClearCount, 1);

      expect(fakeService.statusUpdateCount, 0);
      expect(fakeService.updatedRestaurants, isEmpty);
    });

    // TC-AOH-R18: Update service error.
    test('Propagates opening hours update service errors', () async {
      final error = StateError('Opening hours update failed');

      fakeService.openingHoursUpdateError = error;

      await expectLater(
        repository.updateOpeningHours(
          restaurantId: 'restaurant_001',
          openingTime: '08:00',
          closingTime: '22:00',
        ),
        throwsA(same(error)),
      );

      expect(fakeService.openingHoursUpdateCount, 1);
      expect(fakeService.openingHoursClearCount, 0);
    });

    // TC-AOH-R19: Clear service error.
    test('Propagates opening hours clear service errors', () async {
      final error = StateError('Opening hours clear operation failed');

      fakeService.openingHoursClearError = error;

      await expectLater(
        repository.clearOpeningHours('restaurant_001'),
        throwsA(same(error)),
      );

      expect(fakeService.openingHoursClearCount, 1);
      expect(fakeService.openingHoursUpdateCount, 0);
    });

    // TC-AOH-R20: Prevent invalid data from reaching the service.
    test(
      'Prevents invalid opening hours from reaching the database service',
      () async {
        await expectInvalidHours(openingTime: '25:00', closingTime: '22:00');

        await expectInvalidHours(openingTime: '08:00', closingTime: '08:00');

        await expectInvalidHours(
          restaurantId: '',
          openingTime: '08:00',
          closingTime: '22:00',
        );

        await expectLater(
          repository.clearOpeningHours(''),
          throwsArgumentError,
        );

        expect(fakeService.openingHoursUpdateCount, 0);
        expect(fakeService.openingHoursClearCount, 0);

        expect(fakeService.openingHoursRestaurantId, isNull);

        expect(fakeService.clearedRestaurantId, isNull);

        expect(fakeService.updatedOpeningTime, isNull);
        expect(fakeService.updatedClosingTime, isNull);

        expect(fakeService.createdRestaurants, isEmpty);
        expect(fakeService.updatedRestaurants, isEmpty);

        expect(fakeService.statusUpdateCount, 0);
      },
    );
  });
}
