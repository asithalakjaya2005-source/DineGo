import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/restaurant_model.dart';

// Sample restaurant data for unit testing
Map<String, dynamic> sampleRestaurantData() {
  return {
    'name': 'DineGo Sample Restaurant',
    'description': 'Traditional Sri Lankan food.',
    'category': 'Sri Lankan',
    'address': 'Jaffna, Sri Lanka',
    'latitude': 9.66,
    'longitude': 80.01,
    'rating': 4.75,
    'reviewCount': 12,
    'imageUrl': 'https://example.com/restaurant.jpg',
    'isActive': true,
  };
}

// Sample restaurant for admin management testing
RestaurantModel sampleAdminRestaurant({bool isActive = true}) {
  return RestaurantModel(
    id: 'restaurant_001',
    name: '  DineGo Sample Restaurant  ',
    description: '  Traditional Sri Lankan food.  ',
    category: '  Sri Lankan  ',
    address: '  Jaffna, Sri Lanka  ',
    latitude: 9.66,
    longitude: 80.01,
    rating: 4.75,
    reviewCount: 12,
    imageUrl: '  https://example.com/restaurant.jpg  ',
    isActive: isActive,
    openingTime: '09:00',
    closingTime: '22:00',
    phoneNumber: '  0771234567  ',
    whatsappNumber: '  0771234567  ',
    email: '  restaurant@example.com  ',
    websiteUrl: '  https://example.com  ',
  );
}

void main() {
  group('Restaurant Data Conversion', () {
    test('Convert valid restaurant data correctly', () {
      final restaurant = RestaurantModel.fromMap(
        'restaurant_001',
        sampleRestaurantData(),
      );

      expect(restaurant.id, 'restaurant_001');
      expect(restaurant.name, 'DineGo Sample Restaurant');
      expect(restaurant.description, 'Traditional Sri Lankan food.');
      expect(restaurant.category, 'Sri Lankan');
      expect(restaurant.address, 'Jaffna, Sri Lanka');
      expect(restaurant.latitude, 9.66);
      expect(restaurant.longitude, 80.01);
      expect(restaurant.rating, 4.75);
      expect(restaurant.reviewCount, 12);
      expect(restaurant.imageUrl, 'https://example.com/restaurant.jpg');
      expect(restaurant.isActive, isTrue);
    });

    test('Convert integer numeric values to double', () {
      final data = sampleRestaurantData();

      data['latitude'] = 9;
      data['longitude'] = 80;
      data['rating'] = 4;

      final restaurant = RestaurantModel.fromMap('restaurant_002', data);

      expect(restaurant.latitude, 9.0);
      expect(restaurant.longitude, 80.0);
      expect(restaurant.rating, 4.0);

      expect(restaurant.latitude, isA<double>());
      expect(restaurant.longitude, isA<double>());
      expect(restaurant.rating, isA<double>());
    });

    test('Identify an inactive restaurant', () {
      final data = sampleRestaurantData();

      data['isActive'] = false;

      final restaurant = RestaurantModel.fromMap('restaurant_003', data);

      expect(restaurant.isActive, isFalse);
    });

    test('Reject data with a missing required field', () {
      final data = sampleRestaurantData();

      data.remove('name');

      expect(
        () => RestaurantModel.fromMap('restaurant_004', data),
        throwsA(isA<TypeError>()),
      );
    });

    test('Reject an incorrect rating data type', () {
      final data = sampleRestaurantData();

      data['rating'] = 'invalid';

      expect(
        () => RestaurantModel.fromMap('restaurant_005', data),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('Restaurant Image Availability', () {
    test('Identify a non-empty image URL', () {
      final restaurant = RestaurantModel.fromMap(
        'restaurant_006',
        sampleRestaurantData(),
      );

      expect(restaurant.hasImage, isTrue);
    });

    test('Identify an empty image URL', () {
      final data = sampleRestaurantData();

      data['imageUrl'] = '';

      final restaurant = RestaurantModel.fromMap('restaurant_007', data);

      expect(restaurant.hasImage, isFalse);
    });

    test('Reject a whitespace-only image URL', () {
      final data = sampleRestaurantData();

      data['imageUrl'] = '   ';

      final restaurant = RestaurantModel.fromMap('restaurant_008', data);

      expect(restaurant.hasImage, isFalse);
    });
  });

  group('Restaurant Rating and Reviews', () {
    test('Format the rating to one decimal place', () {
      final restaurant = RestaurantModel.fromMap(
        'restaurant_009',
        sampleRestaurantData(),
      );

      expect(restaurant.hasReviews, isTrue);
      expect(restaurant.formattedRating, '4.8');
    });

    test('Display New when there are no reviews', () {
      final data = sampleRestaurantData();

      data['rating'] = 0.0;
      data['reviewCount'] = 0;

      final restaurant = RestaurantModel.fromMap('restaurant_010', data);

      expect(restaurant.hasReviews, isFalse);
      expect(restaurant.formattedRating, 'New');
    });
  });

  // Admin restaurant management unit tests
  group('Admin Restaurant Model Tests', () {
    // TC-ARM01: Verify restaurant creation map
    test('Convert restaurant data into creation map', () {
      final restaurant = sampleAdminRestaurant();

      final data = restaurant.toCreateMap();

      expect(data['name'], 'DineGo Sample Restaurant');
      expect(data['description'], 'Traditional Sri Lankan food.');
      expect(data['category'], 'Sri Lankan');
      expect(data['address'], 'Jaffna, Sri Lanka');
      expect(data['latitude'], 9.66);
      expect(data['longitude'], 80.01);
      expect(data['imageUrl'], 'https://example.com/restaurant.jpg');

      expect(data.length, 16);

      // Verify that the saved data can be read again
      final restoredRestaurant = RestaurantModel.fromMap(
        'restaurant_002',
        data,
      );

      expect(restoredRestaurant.name, 'DineGo Sample Restaurant');

      expect(restoredRestaurant.hasValidLocation, isTrue);
    });

    // TC-ARM02: Verify initial restaurant rating
    test('New restaurant rating is initialised to zero', () {
      final restaurant = sampleAdminRestaurant();

      final data = restaurant.toCreateMap();

      expect(restaurant.rating, 4.75);
      expect(data['rating'], 0.0);
      expect(data['rating'], isA<double>());
    });

    // TC-ARM03: Verify initial restaurant review count
    test('New restaurant review count is initialised to zero', () {
      final restaurant = sampleAdminRestaurant();

      final data = restaurant.toCreateMap();

      expect(restaurant.reviewCount, 12);
      expect(data['reviewCount'], 0);
      expect(data['reviewCount'], isA<int>());
    });

    // TC-ARM04: Preserve restaurant active status
    test('Preserve active status during restaurant creation', () {
      final activeRestaurant = sampleAdminRestaurant(isActive: true);

      final inactiveRestaurant = sampleAdminRestaurant(isActive: false);

      expect(activeRestaurant.toCreateMap()['isActive'], isTrue);

      expect(inactiveRestaurant.toCreateMap()['isActive'], isFalse);
    });

    // TC-ARM05: Include restaurant opening hours
    test('Include opening and closing hours during creation', () {
      final restaurant = sampleAdminRestaurant();

      final data = restaurant.toCreateMap();

      expect(data['openingTime'], '09:00');
      expect(data['closingTime'], '22:00');
    });

    // TC-ARM06: Verify editable restaurant details
    test('Convert editable restaurant details into update map', () {
      final restaurant = sampleAdminRestaurant();

      final data = restaurant.toUpdateMap();

      expect(
        data,
        equals({
          'name': 'DineGo Sample Restaurant',
          'description': 'Traditional Sri Lankan food.',
          'category': 'Sri Lankan',
          'address': 'Jaffna, Sri Lanka',
          'latitude': 9.66,
          'longitude': 80.01,
          'imageUrl': 'https://example.com/restaurant.jpg',
          'phoneNumber': '0771234567',
          'whatsappNumber': '0771234567',
          'email': 'restaurant@example.com',
          'websiteUrl': 'https://example.com',
        }),
      );
    });

    // TC-ARM07: Protect existing ratings and reviews
    test('Exclude rating and review count from general updates', () {
      final restaurant = sampleAdminRestaurant();

      final data = restaurant.toUpdateMap();

      expect(data.containsKey('rating'), isFalse);
      expect(data.containsKey('reviewCount'), isFalse);

      expect(restaurant.rating, 4.75);
      expect(restaurant.reviewCount, 12);
    });

    // TC-ARM08: Protect restaurant active status
    test('Exclude active status from general updates', () {
      final restaurant = sampleAdminRestaurant();

      final data = restaurant.toUpdateMap();

      expect(data.containsKey('isActive'), isFalse);
      expect(restaurant.isActive, isTrue);
    });

    // TC-ARM09: Protect restaurant opening hours
    test('Exclude opening hours from general updates', () {
      final restaurant = sampleAdminRestaurant();

      final data = restaurant.toUpdateMap();

      expect(data.containsKey('openingTime'), isFalse);
      expect(data.containsKey('closingTime'), isFalse);

      expect(restaurant.openingTime, '09:00');
      expect(restaurant.closingTime, '22:00');
    });

    // TC-ARM10: Remove unnecessary whitespace
    test('Trim whitespace from editable restaurant information', () {
      final restaurant = sampleAdminRestaurant();

      final creationData = restaurant.toCreateMap();
      final updateData = restaurant.toUpdateMap();

      for (final data in [creationData, updateData]) {
        expect(data['name'], 'DineGo Sample Restaurant');
        expect(data['description'], 'Traditional Sri Lankan food.');
        expect(data['category'], 'Sri Lankan');
        expect(data['address'], 'Jaffna, Sri Lanka');
        expect(data['imageUrl'], 'https://example.com/restaurant.jpg');

        expect(data['phoneNumber'], '0771234567');
        expect(data['whatsappNumber'], '0771234567');
        expect(data['email'], 'restaurant@example.com');
        expect(data['websiteUrl'], 'https://example.com');
      }
    });

    // TC-ARM11: Verify restaurant contact information
    test('Include contact information in creation and update maps', () {
      final restaurant = sampleAdminRestaurant();

      final creationData = restaurant.toCreateMap();
      final updateData = restaurant.toUpdateMap();

      for (final data in [creationData, updateData]) {
        expect(data['phoneNumber'], '0771234567');
        expect(data['whatsappNumber'], '0771234567');
        expect(data['email'], 'restaurant@example.com');
        expect(data['websiteUrl'], 'https://example.com');
      }
    });

    // TC-ARM12: Exclude Firestore document ID
    test('Exclude restaurant document ID from Firestore data', () {
      final restaurant = sampleAdminRestaurant();

      final creationData = restaurant.toCreateMap();
      final updateData = restaurant.toUpdateMap();

      expect(creationData.containsKey('id'), isFalse);
      expect(updateData.containsKey('id'), isFalse);

      expect(restaurant.id, 'restaurant_001');
    });
  });

  // Restaurant opening hours unit tests
  group('Restaurant Opening Hours Tests', () {
    RestaurantModel restaurantWithHours({
      String openingTime = '09:00',
      String closingTime = '22:00',
      bool isActive = true,
    }) {
      final data = sampleRestaurantData()
        ..['openingTime'] = openingTime
        ..['closingTime'] = closingTime
        ..['isActive'] = isActive;

      return RestaurantModel.fromMap('restaurant_001', data);
    }

    // Use fixed Sri Lanka times to avoid depending on the device clock
    DateTime sriLankaTime(String time, {String date = '2026-01-15'}) {
      return DateTime.parse('${date}T$time:00+05:30');
    }

    // TC-AOH-M01: Valid opening hours
    test('Read valid opening and closing times', () {
      final restaurant = restaurantWithHours();

      expect(restaurant.openingTime, '09:00');
      expect(restaurant.closingTime, '22:00');
      expect(restaurant.hasOpeningHours, isTrue);
    });

    // TC-AOH-M02: Missing opening hours
    test('Handle missing opening hours', () {
      final restaurant = RestaurantModel.fromMap(
        'restaurant_001',
        sampleRestaurantData(),
      );

      expect(restaurant.openingTime, isEmpty);
      expect(restaurant.closingTime, isEmpty);
      expect(restaurant.hasOpeningHours, isFalse);

      expect(
        restaurant.openingStatusAt(sriLankaTime('12:00')),
        RestaurantOpeningStatus.unknown,
      );

      expect(restaurant.openingStatusText, 'Hours Unavailable');

      expect(restaurant.formattedOpeningHours, 'Opening hours not available');
    });

    // TC-AOH-M03: Cleared opening hours
    test('Handle explicitly cleared opening hours', () {
      final restaurant = restaurantWithHours(openingTime: '', closingTime: '');

      expect(restaurant.hasOpeningHours, isFalse);

      expect(
        restaurant.openingStatusAt(sriLankaTime('12:00')),
        RestaurantOpeningStatus.unknown,
      );

      expect(restaurant.isOpenNow, isFalse);
    });

    // TC-AOH-M04: Incomplete opening hours
    test('Reject incomplete opening hours', () {
      final restaurants = [
        restaurantWithHours(openingTime: ''),
        restaurantWithHours(closingTime: ''),
      ];

      for (final restaurant in restaurants) {
        expect(restaurant.hasOpeningHours, isFalse);

        expect(
          restaurant.openingStatusAt(sriLankaTime('12:00')),
          RestaurantOpeningStatus.unknown,
        );
      }
    });

    // TC-AOH-M05: Invalid time formats
    test('Reject invalid time formats for either field', () {
      for (final invalidTime in ['24:00', '12:60', '9:00', '09:0', 'abc']) {
        final restaurants = [
          restaurantWithHours(openingTime: invalidTime),
          restaurantWithHours(closingTime: invalidTime),
        ];

        for (final restaurant in restaurants) {
          expect(restaurant.hasOpeningHours, isFalse, reason: invalidTime);

          expect(
            restaurant.openingStatusAt(sriLankaTime('12:00')),
            RestaurantOpeningStatus.unknown,
            reason: invalidTime,
          );

          expect(
            restaurant.formattedOpeningHours,
            'Opening hours not available',
          );
        }
      }
    });

    // TC-AOH-M06: Identical times
    test('Reject identical opening and closing times', () {
      final restaurant = restaurantWithHours(closingTime: '09:00');

      expect(restaurant.hasOpeningHours, isFalse);

      expect(
        restaurant.openingStatusAt(sriLankaTime('09:00')),
        RestaurantOpeningStatus.unknown,
      );
    });

    // TC-AOH-M07: Whitespace handling
    test('Trim opening and closing times when reading data', () {
      final restaurant = restaurantWithHours(
        openingTime: ' 09:00 ',
        closingTime: ' 22:00 ',
      );

      expect(restaurant.openingTime, '09:00');
      expect(restaurant.closingTime, '22:00');
      expect(restaurant.hasOpeningHours, isTrue);
    });

    // TC-AOH-M08: Before opening
    test('Normal hours are closed one minute before opening', () {
      expect(
        restaurantWithHours().openingStatusAt(sriLankaTime('08:59')),
        RestaurantOpeningStatus.closed,
      );
    });

    // TC-AOH-M09: Opening boundary
    test('Normal hours are open at the exact opening time', () {
      expect(
        restaurantWithHours().openingStatusAt(sriLankaTime('09:00')),
        RestaurantOpeningStatus.open,
      );
    });

    // TC-AOH-M10: During opening hours
    test('Normal hours are open during business hours', () {
      expect(
        restaurantWithHours().openingStatusAt(sriLankaTime('12:00')),
        RestaurantOpeningStatus.open,
      );
    });

    // TC-AOH-M11: Before closing
    test('Normal hours are open one minute before closing', () {
      expect(
        restaurantWithHours().openingStatusAt(sriLankaTime('21:59')),
        RestaurantOpeningStatus.open,
      );
    });

    // TC-AOH-M12: Closing boundary
    test('Normal hours are closed at the exact closing time', () {
      expect(
        restaurantWithHours().openingStatusAt(sriLankaTime('22:00')),
        RestaurantOpeningStatus.closed,
      );
    });

    // TC-AOH-M13: After closing
    test('Normal hours are closed after business hours', () {
      expect(
        restaurantWithHours().openingStatusAt(sriLankaTime('23:00')),
        RestaurantOpeningStatus.closed,
      );
    });

    // Sample restaurant with overnight opening hours
    RestaurantModel overnightRestaurant() {
      return restaurantWithHours(openingTime: '18:00', closingTime: '02:00');
    }

    // TC-AOH-M14: Before overnight opening
    test('Overnight hours are closed before evening opening', () {
      final restaurant = overnightRestaurant();

      expect(restaurant.hasOpeningHours, isTrue);

      expect(
        restaurant.openingStatusAt(sriLankaTime('17:59')),
        RestaurantOpeningStatus.closed,
      );
    });

    // TC-AOH-M15: Overnight opening boundary
    test('Overnight hours are open at the evening opening time', () {
      expect(
        overnightRestaurant().openingStatusAt(sriLankaTime('18:00')),
        RestaurantOpeningStatus.open,
      );
    });

    // TC-AOH-M16: Before midnight
    test('Overnight hours are open before midnight', () {
      expect(
        overnightRestaurant().openingStatusAt(sriLankaTime('23:59')),
        RestaurantOpeningStatus.open,
      );
    });

    // TC-AOH-M17: Midnight boundary
    test('Overnight hours remain open at midnight on the next day', () {
      expect(
        overnightRestaurant().openingStatusAt(
          sriLankaTime('00:00', date: '2026-01-16'),
        ),
        RestaurantOpeningStatus.open,
      );
    });

    // TC-AOH-M18: Before overnight closing
    test('Overnight hours are open one minute before morning closing', () {
      expect(
        overnightRestaurant().openingStatusAt(
          sriLankaTime('01:59', date: '2026-01-16'),
        ),
        RestaurantOpeningStatus.open,
      );
    });

    // TC-AOH-M19: Overnight closing boundary
    test('Overnight hours are closed at the exact morning closing time', () {
      expect(
        overnightRestaurant().openingStatusAt(
          sriLankaTime('02:00', date: '2026-01-16'),
        ),
        RestaurantOpeningStatus.closed,
      );
    });

    // TC-AOH-M20: After overnight closing
    test('Overnight hours are closed after morning closing', () {
      expect(
        overnightRestaurant().openingStatusAt(sriLankaTime('03:00')),
        RestaurantOpeningStatus.closed,
      );
    });

    // TC-AOH-M21: Inactive restaurant
    test('Inactive restaurants remain closed regardless of opening hours', () {
      final normal = restaurantWithHours(isActive: false);

      final overnight = restaurantWithHours(
        openingTime: '18:00',
        closingTime: '02:00',
        isActive: false,
      );

      final cleared = restaurantWithHours(
        openingTime: '',
        closingTime: '',
        isActive: false,
      );

      expect(
        normal.openingStatusAt(sriLankaTime('12:00')),
        RestaurantOpeningStatus.closed,
      );

      expect(
        overnight.openingStatusAt(sriLankaTime('23:00')),
        RestaurantOpeningStatus.closed,
      );

      expect(
        cleared.openingStatusAt(sriLankaTime('12:00')),
        RestaurantOpeningStatus.closed,
      );

      expect(normal.openingStatusText, 'Closed');
      expect(normal.isOpenNow, isFalse);
    });

    // TC-AOH-M22: Sri Lanka time zone conversion
    test('Calculate opening status using Sri Lanka time instead of UTC', () {
      final restaurant = restaurantWithHours();

      // 03:29 UTC = 08:59 Sri Lanka time
      expect(
        restaurant.openingStatusAt(DateTime.utc(2026, 1, 15, 3, 29)),
        RestaurantOpeningStatus.closed,
      );

      // 03:30 UTC = 09:00 Sri Lanka time
      expect(
        restaurant.openingStatusAt(DateTime.utc(2026, 1, 15, 3, 30)),
        RestaurantOpeningStatus.open,
      );

      // 16:30 UTC = 22:00 Sri Lanka time
      expect(
        restaurant.openingStatusAt(DateTime.utc(2026, 1, 15, 16, 30)),
        RestaurantOpeningStatus.closed,
      );
    });

    // TC-AOH-M23: Local and UTC DateTime equivalence
    test('Calculate the same status for local and UTC DateTime values', () {
      final restaurant = overnightRestaurant();

      final instant = DateTime.utc(2026, 1, 15, 19);

      // 19:00 UTC = 00:30 Sri Lanka time on the following day
      expect(restaurant.openingStatusAt(instant), RestaurantOpeningStatus.open);

      expect(
        restaurant.openingStatusAt(instant.toLocal()),
        RestaurantOpeningStatus.open,
      );
    });

    // TC-AOH-M24: Normal time formatting
    test('Format normal opening hours using 12-hour time', () {
      final restaurant = restaurantWithHours();

      expect(restaurant.formattedOpeningTime, '09:00 AM');

      expect(restaurant.formattedClosingTime, '10:00 PM');

      expect(restaurant.formattedOpeningHours, '09:00 AM - 10:00 PM');
    });

    // TC-AOH-M25: Midnight and noon formatting
    test('Format midnight and noon correctly', () {
      final restaurant = restaurantWithHours(
        openingTime: '00:00',
        closingTime: '12:00',
      );

      expect(restaurant.formattedOpeningTime, '12:00 AM');

      expect(restaurant.formattedClosingTime, '12:00 PM');

      expect(restaurant.formattedOpeningHours, '12:00 AM - 12:00 PM');
    });

    // TC-AOH-M26: Overnight time formatting
    test('Format overnight opening hours correctly', () {
      expect(
        overnightRestaurant().formattedOpeningHours,
        '06:00 PM - 02:00 AM',
      );
    });
  });
}
