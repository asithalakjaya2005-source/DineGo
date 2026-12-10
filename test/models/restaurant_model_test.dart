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

void main() {
  group('Restaurant Data Conversion', () {
    test('Convert valid restaurant data correctly', () {
      final restaurant = RestaurantModel.fromMap(
        'restaurant_001',
        sampleRestaurantData(),
      );

      expect(restaurant.id, 'restaurant_001');
      expect(restaurant.name, 'DineGo Sample Restaurant');
      expect(
        restaurant.description,
        'Traditional Sri Lankan food.',
      );
      expect(restaurant.category, 'Sri Lankan');
      expect(restaurant.address, 'Jaffna, Sri Lanka');
      expect(restaurant.latitude, 9.66);
      expect(restaurant.longitude, 80.01);
      expect(restaurant.rating, 4.75);
      expect(restaurant.reviewCount, 12);
      expect(
        restaurant.imageUrl,
        'https://example.com/restaurant.jpg',
      );
      expect(restaurant.isActive, isTrue);
    });

    test('Convert integer numeric values to double', () {
      final data = sampleRestaurantData();

      data['latitude'] = 9;
      data['longitude'] = 80;
      data['rating'] = 4;

      final restaurant = RestaurantModel.fromMap(
        'restaurant_002',
        data,
      );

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

      final restaurant = RestaurantModel.fromMap(
        'restaurant_003',
        data,
      );

      expect(restaurant.isActive, isFalse);
    });

    test('Reject data with a missing required field', () {
      final data = sampleRestaurantData();
      data.remove('name');

      expect(
            () => RestaurantModel.fromMap(
          'restaurant_004',
          data,
        ),
        throwsA(isA<TypeError>()),
      );
    });

    test('Reject an incorrect rating data type', () {
      final data = sampleRestaurantData();
      data['rating'] = 'invalid';

      expect(
            () => RestaurantModel.fromMap(
          'restaurant_005',
          data,
        ),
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

      final restaurant = RestaurantModel.fromMap(
        'restaurant_007',
        data,
      );

      expect(restaurant.hasImage, isFalse);
    });

    test('Reject a whitespace-only image URL', () {
      final data = sampleRestaurantData();
      data['imageUrl'] = '   ';

      final restaurant = RestaurantModel.fromMap(
        'restaurant_008',
        data,
      );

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

      final restaurant = RestaurantModel.fromMap(
        'restaurant_010',
        data,
      );

      expect(restaurant.hasReviews, isFalse);
      expect(restaurant.formattedRating, 'New');
    });
  });
}