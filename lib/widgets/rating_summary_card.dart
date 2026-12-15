import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../utils/rating_utils.dart';
import 'star_rating.dart';

class RatingSummaryCard extends StatelessWidget {
  final RatingSummary summary;

  const RatingSummaryCard({
    super.key,
    required this.summary,
  });

  // Display the overall rating information
  Widget _buildOverallRating() {
    return Column(
      mainAxisSize: MainAxisSize.min,

      children: [
        Text(
          summary.formattedAverageRating,

          style: const TextStyle(
            fontSize: 48,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),

        const SizedBox(height: 4),

        StarRating(
          rating: summary.averageRating,
          size: 23,
        ),

        const SizedBox(height: 10),

        Text(
          summary.ratingLabel,

          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryDark,
          ),
        ),

        const SizedBox(height: 6),

        Text(
          summary.reviewCount == 1
              ? 'Based on 1 review'
              : 'Based on ${summary.reviewCount} reviews',

          textAlign: TextAlign.center,

          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  // Display the distribution of a single star rating
  Widget _buildRatingBar(int rating) {
    final count = summary.countForRating(rating);

    final percentage =
    summary.percentageForRating(rating);

    final progress = (percentage / 100)
        .clamp(0.0, 1.0)
        .toDouble();

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 6,
      ),

      child: Semantics(
        label: '$rating star rating, '
            '$count reviews, '
            '${percentage.toStringAsFixed(0)} percent',

        child: ExcludeSemantics(
          child: Row(
            children: [
              SizedBox(
                width: 14,

                child: Text(
                  rating.toString(),

                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),

              const Icon(
                Icons.star_rounded,
                size: 18,
                color: AppColors.rating,
              ),

              const SizedBox(width: 8),

              Expanded(
                child: ClipRRect(
                  borderRadius:
                  BorderRadius.circular(10),

                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 9,

                    backgroundColor:
                    AppColors.border,

                    valueColor:
                    const AlwaysStoppedAnimation<Color>(
                      AppColors.rating,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 10),

              ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: 24,
                ),

                child: Text(
                  count.toString(),

                  textAlign: TextAlign.right,

                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),

              const SizedBox(width: 8),

              SizedBox(
                width: 42,

                child: Text(
                  '${percentage.toStringAsFixed(0)}%',

                  textAlign: TextAlign.right,

                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Display the complete rating distribution
  Widget _buildRatingDistribution() {
    return Column(
      mainAxisSize: MainAxisSize.min,

      children: List.generate(
        5,
            (index) => _buildRatingBar(5 - index),
      ),
    );
  }

  // Display a message when there are no reviews
  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 20,
      ),

      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,

            decoration: BoxDecoration(
              color: AppColors.primary.withValues(
                alpha: 0.10,
              ),

              shape: BoxShape.circle,
            ),

            child: const Icon(
              Icons.star_border_rounded,
              size: 42,
              color: AppColors.primaryDark,
            ),
          ),

          const SizedBox(height: 16),

          const Text(
            'No Reviews Yet',

            textAlign: TextAlign.center,

            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Be the first to share your experience '
                'and rate this restaurant.',

            textAlign: TextAlign.center,

            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),

          const SizedBox(height: 14),

          const StarRating(
            rating: 0,
            size: 25,
          ),
        ],
      ),
    );
  }

  // Adapt the layout to Android and Web screen sizes
  Widget _buildResponsiveSummary() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final useWideLayout =
            constraints.maxWidth >= 500 &&
                MediaQuery.textScalerOf(context)
                    .scale(14) <= 20;

        // Horizontal layout for wider screens
        if (useWideLayout) {
          return Row(
            crossAxisAlignment:
            CrossAxisAlignment.center,

            children: [
              Expanded(
                flex: 2,
                child: _buildOverallRating(),
              ),

              const SizedBox(width: 24),

              Container(
                width: 1,
                height: 150,
                color: AppColors.border,
              ),

              const SizedBox(width: 24),

              Expanded(
                flex: 3,
                child: _buildRatingDistribution(),
              ),
            ],
          );
        }

        // Vertical layout for mobile screens
        return Column(
          crossAxisAlignment:
          CrossAxisAlignment.stretch,

          children: [
            _buildOverallRating(),

            const SizedBox(height: 20),

            const Divider(
              color: AppColors.border,
            ),

            const SizedBox(height: 12),

            _buildRatingDistribution(),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,

      color: AppColors.surface,

      elevation: 2,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),

        side: const BorderSide(
          color: AppColors.border,
        ),
      ),

      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment.stretch,

          children: [
            const Row(
              children: [
                Icon(
                  Icons.star_rounded,
                  color: AppColors.rating,
                  size: 27,
                ),

                SizedBox(width: 10),

                Expanded(
                  child: Text(
                    'Ratings & Reviews',

                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 22),

            if (summary.hasReviews)
              _buildResponsiveSummary()
            else
              _buildEmptyState(),
          ],
        ),
      ),
    );
  }
}