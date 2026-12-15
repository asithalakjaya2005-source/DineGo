import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/review_model.dart';
import 'package:dine_go/utils/rating_utils.dart';

void main() {
  // Create sample review data for testing
  List<ReviewModel> createReviews(
      List<int> ratings,
      ) {
    return List.generate(
      ratings.length,
          (index) => ReviewModel(
        id: 'user_$index',
        restaurantId: 'restaurant_001',
        userId: 'user_$index',
        authorName: 'Customer $index',
        rating: ratings[index],
        comment: 'Sample restaurant review',
      ),
    );
  }

  group('RatingSummary Tests', () {

    // TC-RU01: Handle restaurants without reviews
    test('Handles empty review list correctly', () {
      final summary = RatingSummary.fromReviews([]);

      expect(summary.averageRating, 0.0);
      expect(summary.reviewCount, 0);
      expect(summary.hasReviews, isFalse);
      expect(summary.formattedAverageRating, '0.0');
      expect(summary.ratingLabel, 'No Reviews Yet');

      for (int rating = 1; rating <= 5; rating++) {
        expect(summary.countForRating(rating), 0);

        expect(
          summary.percentageForRating(rating),
          0.0,
        );
      }
    });

    // TC-RU02: Calculate average for a single review
    test('Calculates single review rating correctly', () {
      final summary = RatingSummary.fromReviews(
        createReviews([5]),
      );

      expect(summary.averageRating, 5.0);
      expect(summary.reviewCount, 1);
      expect(summary.hasReviews, isTrue);
      expect(summary.countForRating(5), 1);
      expect(summary.percentageForRating(5), 100.0);
      expect(summary.ratingLabel, 'Excellent');
    });

    // TC-RU03: Calculate average for multiple reviews
    test('Calculates average rating correctly', () {
      final summary = RatingSummary.fromReviews(
        createReviews([5, 5, 5, 4, 2]),
      );

      expect(summary.averageRating, closeTo(4.2, 0.001));
      expect(summary.reviewCount, 5);
      expect(summary.formattedAverageRating, '4.2');
      expect(summary.hasReviews, isTrue);
    });

    // TC-RU04: Count reviews correctly
    test('Calculates total review count correctly', () {
      final summary = RatingSummary.fromReviews(
        createReviews([1, 2, 3, 4, 5, 5]),
      );

      expect(summary.reviewCount, 6);

      expect(
        summary.ratingCounts.values.reduce(
              (first, second) => first + second,
        ),
        6,
      );
    });

    // TC-RU05: Calculate star rating distribution
    test('Calculates rating distribution correctly', () {
      final summary = RatingSummary.fromReviews(
        createReviews([5, 5, 5, 4, 2]),
      );

      expect(summary.countForRating(1), 0);
      expect(summary.countForRating(2), 1);
      expect(summary.countForRating(3), 0);
      expect(summary.countForRating(4), 1);
      expect(summary.countForRating(5), 3);

      expect(summary.ratingCounts, {
        1: 0,
        2: 1,
        3: 0,
        4: 1,
        5: 3,
      });
    });

    // TC-RU06: Calculate rating percentages
    test('Calculates rating percentages correctly', () {
      final summary = RatingSummary.fromReviews(
        createReviews([5, 5, 5, 4, 2]),
      );

      expect(summary.percentageForRating(1), 0.0);
      expect(summary.percentageForRating(2), 20.0);
      expect(summary.percentageForRating(3), 0.0);
      expect(summary.percentageForRating(4), 20.0);
      expect(summary.percentageForRating(5), 60.0);

      double totalPercentage = 0.0;

      for (int rating = 1; rating <= 5; rating++) {
        totalPercentage +=
            summary.percentageForRating(rating);
      }

      expect(
        totalPercentage,
        closeTo(100.0, 0.001),
      );
    });

    // TC-RU07: Format average rating
    test('Formats rating to one decimal place', () {
      final summary = RatingSummary.fromReviews(
        createReviews([5, 4, 4]),
      );

      expect(
        summary.averageRating,
        closeTo(4.333333, 0.001),
      );

      expect(
        summary.formattedAverageRating,
        '4.3',
      );

      final perfectSummary = RatingSummary.fromReviews(
        createReviews([5, 5]),
      );

      expect(
        perfectSummary.formattedAverageRating,
        '5.0',
      );
    });

    // TC-RU08: Validate rating descriptions
    test('Returns correct rating descriptions', () {
      final expectedLabels = {
        1: 'Very Poor',
        2: 'Poor',
        3: 'Average',
        4: 'Good',
        5: 'Excellent',
      };

      expectedLabels.forEach((rating, label) {
        final summary = RatingSummary.fromReviews(
          createReviews([rating]),
        );

        expect(summary.ratingLabel, label);
      });

      final boundarySummary = RatingSummary.fromReviews(
        createReviews([4, 5]),
      );

      expect(boundarySummary.averageRating, 4.5);
      expect(boundarySummary.ratingLabel, 'Excellent');

      final goodSummary = RatingSummary.fromReviews(
        createReviews([3, 4]),
      );

      expect(goodSummary.averageRating, 3.5);
      expect(goodSummary.ratingLabel, 'Good');
    });

    // TC-RU09: Reject invalid rating values
    test('Rejects invalid ratings correctly', () {
      expect(
            () => RatingSummary.fromReviews(
          createReviews([0]),
        ),
        throwsArgumentError,
      );

      expect(
            () => RatingSummary.fromReviews(
          createReviews([6]),
        ),
        throwsArgumentError,
      );

      final summary = RatingSummary.fromReviews(
        createReviews([5]),
      );

      expect(
            () => summary.countForRating(0),
        throwsArgumentError,
      );

      expect(
            () => summary.percentageForRating(6),
        throwsArgumentError,
      );
    });

    // TC-RU10: Recalculate ratings after CRUD operations
    test('Recalculates ratings after review changes', () {
      final reviews = createReviews([5, 3]);

      final initialSummary =
      RatingSummary.fromReviews(reviews);

      expect(initialSummary.averageRating, 4.0);
      expect(initialSummary.reviewCount, 2);

      // Add a new review
      reviews.add(
        const ReviewModel(
          id: 'user_new',
          restaurantId: 'restaurant_001',
          userId: 'user_new',
          authorName: 'New Customer',
          rating: 4,
          comment: 'Good restaurant',
        ),
      );

      final addedSummary =
      RatingSummary.fromReviews(reviews);

      expect(addedSummary.averageRating, 4.0);
      expect(addedSummary.reviewCount, 3);

      // Update an existing review
      reviews[1] = reviews[1].copyWith(
        rating: 5,
      );

      final updatedSummary =
      RatingSummary.fromReviews(reviews);

      expect(
        updatedSummary.averageRating,
        closeTo(4.666667, 0.001),
      );

      expect(updatedSummary.reviewCount, 3);

      // Delete a review
      reviews.removeLast();

      final deletedSummary =
      RatingSummary.fromReviews(reviews);

      expect(deletedSummary.averageRating, 5.0);
      expect(deletedSummary.reviewCount, 2);

      // Check that previous summaries remain unchanged
      expect(initialSummary.averageRating, 4.0);

      // Prevent external changes to rating distribution
      expect(
            () => deletedSummary.ratingCounts[5] = 100,
        throwsUnsupportedError,
      );
    });
  });
}