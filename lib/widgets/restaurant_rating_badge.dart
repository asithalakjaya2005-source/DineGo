import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../models/review_model.dart';
import '../repositories/review_repository.dart';
import '../utils/rating_utils.dart';

class RestaurantRatingBadge extends StatefulWidget {
  final String restaurantId;

  // Optional review stream for widget testing
  final Stream<List<ReviewModel>> Function(String)?
  watchReviews;

  const RestaurantRatingBadge({
    super.key,
    required this.restaurantId,
    this.watchReviews,
  });

  @override
  State<RestaurantRatingBadge> createState() =>
      _RestaurantRatingBadgeState();
}

class _RestaurantRatingBadgeState
    extends State<RestaurantRatingBadge> {
  late Stream<List<ReviewModel>> _reviewsStream;

  @override
  void initState() {
    super.initState();

    _reviewsStream = _createReviewStream();
  }

  // Create a real-time review stream
  Stream<List<ReviewModel>> _createReviewStream() {
    final restaurantId = widget.restaurantId;
    final watchReviews = widget.watchReviews;

    try {
      if (watchReviews != null) {
        return watchReviews(restaurantId);
      }

      return ReviewRepository().watchReviews(
        restaurantId,
      );
    } catch (error, stackTrace) {
      return Stream<List<ReviewModel>>.error(
        error,
        stackTrace,
      );
    }
  }

  // Update the stream when the restaurant changes
  @override
  void didUpdateWidget(
      covariant RestaurantRatingBadge oldWidget,
      ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.restaurantId !=
        widget.restaurantId ||
        oldWidget.watchReviews !=
            widget.watchReviews) {
      _reviewsStream = _createReviewStream();
    }
  }

  // Display loading or error information
  Widget _buildStatus(String message) {
    return Text(
      message,

      style: const TextStyle(
        fontSize: 12,
        color: AppColors.textSecondary,
      ),
    );
  }

  // Display the restaurant rating
  Widget _buildRating(RatingSummary summary) {
    return Wrap(
      spacing: 5,
      runSpacing: 4,

      crossAxisAlignment:
      WrapCrossAlignment.center,

      children: [
        const Icon(
          Icons.star_rounded,
          size: 20,
          color: AppColors.rating,
        ),

        Text(
          summary.hasReviews
              ? summary.formattedAverageRating
              : 'New',

          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),

        Text(
          summary.reviewCount == 1
              ? '(1 review)'
              : '(${summary.reviewCount} reviews)',

          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ReviewModel>>(
      key: ValueKey(widget.restaurantId),

      stream: _reviewsStream,

      builder: (context, snapshot) {
        // Handle review loading errors
        if (snapshot.hasError) {
          return _buildStatus(
            'Rating unavailable',
          );
        }

        // Display loading information
        if (snapshot.connectionState ==
            ConnectionState.waiting ||
            !snapshot.hasData) {
          return _buildStatus(
            'Loading rating...',
          );
        }

        // Calculate ratings using actual reviews
        final summary = RatingSummary.fromReviews(
          snapshot.data!,
        );

        return _buildRating(summary);
      },
    );
  }
}