import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/favorite_model.dart';

void main() {
  group('FavoriteModel Tests', () {
    const restaurantId = 'restaurant_001';

    final testDate = DateTime(2026, 12, 15, 10, 30);

    // TC-FM01: Convert a valid Firestore timestamp.
    test('Creates favorite from valid Firestore data', () {
      final favorite = FavoriteModel.fromMap(
        restaurantId,
        {
          'restaurantId': restaurantId,
          'createdAt': Timestamp.fromDate(testDate),
        },
      );

      expect(favorite.id, restaurantId);
      expect(favorite.restaurantId, restaurantId);
      expect(favorite.createdAt, testDate);
      expect(favorite.isValid, isTrue);
    });

    // TC-FM02: Convert a DateTime value.
    test('Accepts DateTime as createdAt', () {
      final favorite = FavoriteModel.fromMap(
        restaurantId,
        {
          'restaurantId': restaurantId,
          'createdAt': testDate,
        },
      );

      expect(favorite.createdAt, testDate);
    });

    // TC-FM03: Handle a pending server timestamp.
    test('Accepts a null pending timestamp', () {
      final favorite = FavoriteModel.fromMap(
        restaurantId,
        {
          'restaurantId': restaurantId,
          'createdAt': null,
        },
      );

      expect(favorite.createdAt, isNull);
      expect(favorite.isValid, isTrue);
    });

    // TC-FM04: Reject mismatched document IDs.
    test('Rejects mismatched restaurant ID', () {
      expect(
            () => FavoriteModel.fromMap(
          'restaurant_002',
          {
            'restaurantId': restaurantId,
            'createdAt': testDate,
          },
        ),
        throwsFormatException,
      );
    });

    // TC-FM05: Validate restaurant document IDs.
    test('Validates restaurant IDs correctly', () {
      expect(
        FavoriteModel.isValidRestaurantId(restaurantId),
        isTrue,
      );

      final invalidIds = [
        '',
        ' ',
        ' restaurant_001',
        'restaurant_001 ',
        'restaurants/restaurant_001',
        '.',
        '..',
      ];

      for (final id in invalidIds) {
        expect(
          FavoriteModel.isValidRestaurantId(id),
          isFalse,
          reason: 'Invalid ID must be rejected: "$id"',
        );
      }
    });

    // TC-FM06: Reject missing or invalid restaurant data.
    test('Rejects invalid restaurant data', () {
      expect(
            () => FavoriteModel.fromMap(
          restaurantId,
          {},
        ),
        throwsFormatException,
      );

      expect(
            () => FavoriteModel.fromMap(
          restaurantId,
          {
            'restaurantId': 123,
            'createdAt': testDate,
          },
        ),
        throwsFormatException,
      );
    });

    // TC-FM07: Reject an invalid timestamp.
    test('Rejects invalid createdAt timestamp', () {
      expect(
            () => FavoriteModel.fromMap(
          restaurantId,
          {
            'restaurantId': restaurantId,
            'createdAt': 'invalid-date',
          },
        ),
        throwsFormatException,
      );
    });

    // TC-FM08: Convert favorite into a Firestore map.
    test('Creates a valid Firestore document map', () {
      const favorite = FavoriteModel(
        id: restaurantId,
        restaurantId: restaurantId,
      );

      final data = favorite.toCreateMap();

      expect(data.length, 2);

      expect(
        data['restaurantId'],
        restaurantId,
      );

      expect(
        data['createdAt'],
        isA<FieldValue>(),
      );

      expect(data.containsKey('id'), isFalse);
    });

    // TC-FM09: Prevent invalid favorites from being saved.
    test('Rejects invalid favorite before saving', () {
      const favorite = FavoriteModel(
        id: 'restaurant_002',
        restaurantId: restaurantId,
      );

      expect(favorite.isValid, isFalse);

      expect(
            () => favorite.toCreateMap(),
        throwsFormatException,
      );
    });

    // TC-FM10: Identify a matching restaurant.
    test('Matches the correct restaurant ID', () {
      const favorite = FavoriteModel(
        id: restaurantId,
        restaurantId: restaurantId,
      );

      expect(
        favorite.matchesRestaurant(restaurantId),
        isTrue,
      );

      expect(
        favorite.matchesRestaurant('restaurant_002'),
        isFalse,
      );
    });
  });
}