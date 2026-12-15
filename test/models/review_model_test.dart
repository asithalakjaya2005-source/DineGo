import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/review_model.dart';

void main() {
  const sampleReview = ReviewModel(
    id: 'user_001',
    restaurantId: 'restaurant_001',
    userId: 'user_001',
    authorName: 'Test Customer',
    rating: 5,
    comment: 'Excellent food and service!',
  );

  group('ReviewModel Tests', () {

    // TC-RM01: Create a valid review
    test('Creates a valid review correctly', () {
      expect(sampleReview.id, 'user_001');
      expect(
        sampleReview.restaurantId,
        'restaurant_001',
      );
      expect(sampleReview.userId, 'user_001');
      expect(sampleReview.authorName, 'Test Customer');
      expect(sampleReview.rating, 5);
      expect(
        sampleReview.comment,
        'Excellent food and service!',
      );
      expect(sampleReview.isValid, isTrue);
    });

    // TC-RM02: Convert Firestore map into a review
    test('Creates a review from map data', () {
      final date = DateTime.utc(2026, 1, 1);

      final review = ReviewModel.fromMap(
        id: 'user_001',
        data: {
          'restaurantId': 'restaurant_001',
          'userId': 'user_001',
          'authorName': 'Test Customer',
          'rating': 4,
          'comment': 'Good restaurant',
          'createdAt': Timestamp.fromDate(date),
          'updatedAt': Timestamp.fromDate(date),
        },
      );

      expect(review.id, 'user_001');
      expect(review.rating, 4);
      expect(review.comment, 'Good restaurant');

      expect(
        review.createdAt?.toUtc(),
        date,
      );

      expect(
        review.updatedAt?.toUtc(),
        date,
      );

      expect(review.isValid, isTrue);
    });

    // TC-RM03: Convert review into Firestore create map
    test('Converts review into create map correctly', () {
      final data = sampleReview.toCreateMap();

      expect(
        data['restaurantId'],
        'restaurant_001',
      );

      expect(data['userId'], 'user_001');
      expect(data['authorName'], 'Test Customer');
      expect(data['rating'], 5);

      expect(
        data['comment'],
        'Excellent food and service!',
      );

      expect(
        data['createdAt'],
        isA<FieldValue>(),
      );

      expect(
        data['updatedAt'],
        isA<FieldValue>(),
      );

      expect(data.containsKey('id'), isFalse);
      expect(data.length, 7);
    });

    // TC-RM04: Convert review into Firestore update map
    test('Only includes editable review fields', () {
      final data = sampleReview.toUpdateMap();

      expect(data['rating'], 5);

      expect(
        data['comment'],
        'Excellent food and service!',
      );

      expect(
        data['updatedAt'],
        isA<FieldValue>(),
      );

      expect(data.containsKey('userId'), isFalse);
      expect(data.containsKey('restaurantId'), isFalse);
      expect(data.containsKey('authorName'), isFalse);
      expect(data.containsKey('createdAt'), isFalse);
      expect(data.length, 3);
    });

    // TC-RM05: Validate ratings between 1 and 5
    test('Accepts valid rating values', () {
      for (int rating = 1; rating <= 5; rating++) {
        expect(
          ReviewModel.isValidRating(rating),
          isTrue,
        );
      }
    });

    // TC-RM06: Reject invalid rating values
    test('Rejects invalid rating values', () {
      expect(
        ReviewModel.isValidRating(0),
        isFalse,
      );

      expect(
        ReviewModel.isValidRating(6),
        isFalse,
      );

      expect(
        ReviewModel.isValidRating(-1),
        isFalse,
      );

      expect(
        ReviewModel.isValidRating(100),
        isFalse,
      );

      final invalidReview = sampleReview.copyWith(
        rating: 6,
      );

      expect(invalidReview.isValid, isFalse);

      expect(
            () => invalidReview.toCreateMap(),
        throwsStateError,
      );
    });

    // TC-RM07: Validate review comments
    test('Validates review comment length and content', () {
      expect(
        ReviewModel.isValidComment('Good food'),
        isTrue,
      );

      expect(
        ReviewModel.isValidComment(''),
        isFalse,
      );

      expect(
        ReviewModel.isValidComment('   '),
        isFalse,
      );

      final maxLengthComment =
      List.filled(500, 'a').join();

      final longComment =
      List.filled(501, 'a').join();

      expect(
        ReviewModel.isValidComment(maxLengthComment),
        isTrue,
      );

      expect(
        ReviewModel.isValidComment(longComment),
        isFalse,
      );
    });

    // TC-RM08: Check review ownership
    test('Identifies review ownership correctly', () {
      expect(
        sampleReview.isOwnedBy('user_001'),
        isTrue,
      );

      expect(
        sampleReview.isOwnedBy('user_002'),
        isFalse,
      );

      expect(
        sampleReview.isOwnedBy(''),
        isFalse,
      );

      const invalidReview = ReviewModel(
        id: 'different_id',
        restaurantId: 'restaurant_001',
        userId: 'user_001',
        authorName: 'Test Customer',
        rating: 5,
        comment: 'Good food',
      );

      expect(invalidReview.isValid, isFalse);
    });

    // TC-RM09: Update review using copyWith
    test('Updates review without changing ownership', () {
      final updatedReview = sampleReview.copyWith(
        rating: 4,
        comment: 'Updated restaurant review',
      );

      expect(updatedReview.rating, 4);

      expect(
        updatedReview.comment,
        'Updated restaurant review',
      );

      expect(updatedReview.id, sampleReview.id);

      expect(
        updatedReview.userId,
        sampleReview.userId,
      );

      expect(
        updatedReview.restaurantId,
        sampleReview.restaurantId,
      );

      expect(
        updatedReview.authorName,
        sampleReview.authorName,
      );

      expect(sampleReview.rating, 5);
      expect(updatedReview.isValid, isTrue);
    });

    // TC-RM10: Check rating labels and formatting
    test('Returns correct rating labels and formatting', () {
      const expectedLabels = {
        1: 'Very Poor',
        2: 'Poor',
        3: 'Average',
        4: 'Good',
        5: 'Excellent',
      };

      expectedLabels.forEach((rating, label) {
        final review = sampleReview.copyWith(
          rating: rating,
        );

        expect(review.ratingLabel, label);

        expect(
          review.formattedRating,
          rating.toStringAsFixed(1),
        );
      });
    });
  });
}