import '../models/review_model.dart';

class RatingSummary {
  final double averageRating;
  final int reviewCount;
  final Map<int, int> ratingCounts;

  RatingSummary._({
    required this.averageRating,
    required this.reviewCount,
    required Map<int, int> ratingCounts,
  }) : ratingCounts = Map.unmodifiable(ratingCounts);

  // Calculate rating information from restaurant reviews
  factory RatingSummary.fromReviews(
      Iterable<ReviewModel> reviews,
      ) {
    int totalRating = 0;
    int reviewCount = 0;

    final ratingCounts = <int, int>{
      1: 0,
      2: 0,
      3: 0,
      4: 0,
      5: 0,
    };

    for (final review in reviews) {
      if (!ReviewModel.isValidRating(review.rating)) {
        throw ArgumentError(
          'Invalid review rating.',
        );
      }

      totalRating += review.rating;

      reviewCount++;

      ratingCounts[review.rating] =
          ratingCounts[review.rating]! + 1;
    }

    final averageRating = reviewCount == 0
        ? 0.0
        : totalRating / reviewCount;

    return RatingSummary._(
      averageRating: averageRating,
      reviewCount: reviewCount,
      ratingCounts: ratingCounts,
    );
  }

  // Check whether the restaurant has reviews
  bool get hasReviews => reviewCount > 0;

  // Format the average rating for display
  String get formattedAverageRating =>
      averageRating.toStringAsFixed(1);

  // Get the number of reviews for a star rating
  int countForRating(int rating) {
    if (!ReviewModel.isValidRating(rating)) {
      throw ArgumentError(
        'Rating must be between 1 and 5.',
      );
    }

    return ratingCounts[rating] ?? 0;
  }

  // Calculate the percentage of a particular rating
  double percentageForRating(int rating) {
    final count = countForRating(rating);

    if (reviewCount == 0) {
      return 0.0;
    }

    return (count / reviewCount) * 100;
  }

  // Return a readable rating description
  String get ratingLabel {
    if (!hasReviews) {
      return 'No Reviews Yet';
    }

    if (averageRating >= 4.5) {
      return 'Excellent';
    }

    if (averageRating >= 3.5) {
      return 'Good';
    }

    if (averageRating >= 2.5) {
      return 'Average';
    }

    if (averageRating >= 1.5) {
      return 'Poor';
    }

    return 'Very Poor';
  }
}