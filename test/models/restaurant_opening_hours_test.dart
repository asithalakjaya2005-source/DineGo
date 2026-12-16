
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/restaurant_model.dart';

RestaurantModel createRestaurant({
  String openingTime = '09:00',
  String closingTime = '22:00',
  bool isActive = true,
}) {
  return RestaurantModel(
    id: 'restaurant_001',
    name: 'Test Restaurant',
    description: 'Restaurant opening hours test.',
    category: 'Sri Lankan',
    address: 'Jaffna, Sri Lanka',
    latitude: 9.66,
    longitude: 80.01,
    rating: 0.0,
    reviewCount: 0,
    imageUrl: '',
    isActive: isActive,
    openingTime: openingTime,
    closingTime: closingTime,
  );
}

// Create an instant using Sri Lanka time
DateTime sriLankaTime(int hour, int minute) {
  return DateTime.utc(
    2026,
    12,
    16,
    hour,
    minute,
  ).subtract(
    const Duration(hours: 5, minutes: 30),
  );
}

Map<String, dynamic> restaurantData() {
  return {
    'name': 'Test Restaurant',
    'description': 'Restaurant test data.',
    'category': 'Sri Lankan',
    'address': 'Jaffna, Sri Lanka',
    'latitude': 9.66,
    'longitude': 80.01,
    'rating': 0.0,
    'reviewCount': 0,
    'imageUrl': '',
    'isActive': true,
  };
}

void main() {
  group('Restaurant Opening Hours Unit Tests', () {
    test('TC-OH01 - Read opening hours from Firestore data', () {
      final data = restaurantData();

      data['openingTime'] = '09:00';
      data['closingTime'] = '22:00';

      final restaurant = RestaurantModel.fromMap(
        'restaurant_001',
        data,
      );

      expect(restaurant.openingTime, '09:00');
      expect(restaurant.closingTime, '22:00');
      expect(restaurant.hasOpeningHours, isTrue);
    });

    test('TC-OH02 - Missing opening hours', () {
      final restaurant = RestaurantModel.fromMap(
        'restaurant_001',
        restaurantData(),
      );

      expect(restaurant.openingTime, isEmpty);
      expect(restaurant.closingTime, isEmpty);
      expect(restaurant.hasOpeningHours, isFalse);

      expect(
        restaurant.openingStatusAt(sriLankaTime(12, 0)),
        RestaurantOpeningStatus.unknown,
      );
    });

    test('TC-OH03 - Invalid Firestore field types', () {
      final data = restaurantData();

      data['openingTime'] = 900;
      data['closingTime'] = null;

      final restaurant = RestaurantModel.fromMap(
        'restaurant_001',
        data,
      );

      expect(restaurant.openingTime, isEmpty);
      expect(restaurant.closingTime, isEmpty);
      expect(restaurant.hasOpeningHours, isFalse);
    });

    test('TC-OH04 - Invalid time formats', () {
      final invalidTimes = [
        '',
        '9:00',
        '25:00',
        '12:60',
        'invalid',
        '24:00',
        '09:00 AM',
      ];

      for (final time in invalidTimes) {
        final invalidOpening = createRestaurant(
          openingTime: time,
        );

        final invalidClosing = createRestaurant(
          closingTime: time,
        );

        expect(
          invalidOpening.hasOpeningHours,
          isFalse,
        );

        expect(
          invalidClosing.hasOpeningHours,
          isFalse,
        );

        expect(
          invalidOpening.openingStatusAt(
            sriLankaTime(12, 0),
          ),
          RestaurantOpeningStatus.unknown,
        );
      }
    });

    test('TC-OH05 - Same opening and closing time', () {
      final restaurant = createRestaurant(
        openingTime: '09:00',
        closingTime: '09:00',
      );

      expect(restaurant.hasOpeningHours, isFalse);

      expect(
        restaurant.openingStatusAt(sriLankaTime(12, 0)),
        RestaurantOpeningStatus.unknown,
      );
    });

    test('TC-OH06 - Before opening time', () {
      final restaurant = createRestaurant();

      expect(
        restaurant.openingStatusAt(sriLankaTime(8, 59)),
        RestaurantOpeningStatus.closed,
      );
    });

    test('TC-OH07 - Exactly at opening time', () {
      final restaurant = createRestaurant();

      expect(
        restaurant.openingStatusAt(sriLankaTime(9, 0)),
        RestaurantOpeningStatus.open,
      );
    });

    test('TC-OH08 - During opening hours', () {
      final restaurant = createRestaurant();

      expect(
        restaurant.openingStatusAt(sriLankaTime(15, 30)),
        RestaurantOpeningStatus.open,
      );

      expect(
        restaurant.openingStatusAt(sriLankaTime(21, 59)),
        RestaurantOpeningStatus.open,
      );
    });

    test('TC-OH09 - Exactly at closing time', () {
      final restaurant = createRestaurant();

      expect(
        restaurant.openingStatusAt(sriLankaTime(22, 0)),
        RestaurantOpeningStatus.closed,
      );
    });

    test('TC-OH10 - After closing time', () {
      final restaurant = createRestaurant();

      expect(
        restaurant.openingStatusAt(sriLankaTime(23, 0)),
        RestaurantOpeningStatus.closed,
      );
    });

    test('TC-OH11 - Overnight restaurant opening hours', () {
      final restaurant = createRestaurant(
        openingTime: '18:00',
        closingTime: '02:00',
      );

      expect(restaurant.hasOpeningHours, isTrue);

      expect(
        restaurant.openingStatusAt(sriLankaTime(17, 59)),
        RestaurantOpeningStatus.closed,
      );

      expect(
        restaurant.openingStatusAt(sriLankaTime(18, 0)),
        RestaurantOpeningStatus.open,
      );

      expect(
        restaurant.openingStatusAt(sriLankaTime(23, 30)),
        RestaurantOpeningStatus.open,
      );

      expect(
        restaurant.openingStatusAt(sriLankaTime(1, 59)),
        RestaurantOpeningStatus.open,
      );

      expect(
        restaurant.openingStatusAt(sriLankaTime(2, 0)),
        RestaurantOpeningStatus.closed,
      );

      expect(
        restaurant.openingStatusAt(sriLankaTime(12, 0)),
        RestaurantOpeningStatus.closed,
      );
    });

    test('TC-OH12 - Inactive restaurant remains closed', () {
      final restaurant = createRestaurant(
        isActive: false,
      );

      expect(
        restaurant.openingStatusAt(sriLankaTime(12, 0)),
        RestaurantOpeningStatus.closed,
      );
    });

    test('TC-OH13 - Sri Lanka timezone conversion', () {
      final restaurant = createRestaurant();

      // 03:30 UTC is 09:00 in Sri Lanka
      final openingInstant = DateTime.utc(
        2026, 12, 16, 3, 30,
      );

      expect(
        restaurant.openingStatusAt(openingInstant),
        RestaurantOpeningStatus.open,
      );

      // 16:30 UTC is 22:00 in Sri Lanka
      final closingInstant = DateTime.utc(
        2026, 12, 16, 16, 30,
      );

      expect(
        restaurant.openingStatusAt(closingInstant),
        RestaurantOpeningStatus.closed,
      );

      // Test the Sri Lanka date changing after midnight
      final overnightRestaurant = createRestaurant(
        openingTime: '18:00',
        closingTime: '02:00',
      );

      expect(
        overnightRestaurant.openingStatusAt(
          DateTime.utc(2026, 12, 15, 19, 0),
        ),
        RestaurantOpeningStatus.open,
      );
    });

    test('TC-OH14 - Opening hours display formatting', () {
      final restaurant = createRestaurant();

      expect(
        restaurant.formattedOpeningTime,
        '09:00 AM',
      );

      expect(
        restaurant.formattedClosingTime,
        '10:00 PM',
      );

      expect(
        restaurant.formattedOpeningHours,
        '09:00 AM - 10:00 PM',
      );

      final midnightRestaurant = createRestaurant(
        openingTime: '00:00',
        closingTime: '12:00',
      );

      expect(
        midnightRestaurant.formattedOpeningTime,
        '12:00 AM',
      );

      expect(
        midnightRestaurant.formattedClosingTime,
        '12:00 PM',
      );

      final invalidRestaurant = createRestaurant(
        openingTime: '',
      );

      expect(
        invalidRestaurant.formattedOpeningHours,
        'Opening hours not available',
      );
    });
  });
}
