import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../models/review_model.dart';
import 'star_rating.dart';

class ReviewCard extends StatelessWidget {
  final ReviewModel review;
  final bool isMyReview;
  final bool isBusy;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const ReviewCard({
    super.key,
    required this.review,
    this.isMyReview = false,
    this.isBusy = false,
    this.onEdit,
    this.onDelete,
  });

  // Get the first character of the customer's name
  String get _authorInitial {
    final name = review.authorName.trim();

    if (name.isEmpty) {
      return '?';
    }

    return name.characters.first.toUpperCase();
  }

  // Format review date
  String _formatDate(DateTime? date) {
    if (date == null) {
      return 'Date unavailable';
    }

    final localDate = date.toLocal();

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${localDate.day} '
        '${months[localDate.month - 1]} '
        '${localDate.year}';
  }

  // Check whether the review has been edited
  bool get _isEdited {
    final createdAt = review.createdAt;
    final updatedAt = review.updatedAt;

    if (createdAt == null || updatedAt == null) {
      return false;
    }

    return updatedAt.isAfter(createdAt);
  }

  // Display the customer's profile initial
  Widget _buildAvatar() {
    return CircleAvatar(
      radius: 24,

      backgroundColor: AppColors.primary.withValues(
        alpha: 0.12,
      ),

      child: Text(
        _authorInitial,

        style: const TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.bold,
          color: AppColors.primaryDark,
        ),
      ),
    );
  }

  // Display the current user's review label
  Widget _buildOwnershipLabel() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),

      decoration: BoxDecoration(
        color: AppColors.primary.withValues(
          alpha: 0.10,
        ),

        borderRadius: BorderRadius.circular(8),
      ),

      child: const Text(
        'Your Review',

        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.primaryDark,
        ),
      ),
    );
  }

  // Display customer name and review date
  Widget _buildReviewHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        _buildAvatar(),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,

            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,

                crossAxisAlignment:
                WrapCrossAlignment.center,

                children: [
                  Text(
                    review.authorName.trim().isEmpty
                        ? 'Customer'
                        : review.authorName,

                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),

                  if (isMyReview)
                    _buildOwnershipLabel(),
                ],
              ),

              const SizedBox(height: 5),

              Wrap(
                spacing: 6,
                runSpacing: 4,

                children: [
                  Text(
                    _formatDate(review.createdAt),

                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),

                  if (_isEdited)
                    const Text(
                      '· Edited',

                      style: TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Display rating stars and rating description
  Widget _buildRating() {
    return Wrap(
      spacing: 12,
      runSpacing: 8,

      crossAxisAlignment:
      WrapCrossAlignment.center,

      children: [
        StarRating(
          rating: review.rating.toDouble(),
          size: 22,
          showRatingValue: true,
        ),

        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 5,
          ),

          decoration: BoxDecoration(
            color: AppColors.primary.withValues(
              alpha: 0.08,
            ),

            borderRadius: BorderRadius.circular(8),
          ),

          child: Text(
            review.ratingLabel,

            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryDark,
            ),
          ),
        ),
      ],
    );
  }

  // Display the customer's review comment
  Widget _buildComment() {
    return SelectableText(
      review.comment,

      style: const TextStyle(
        fontSize: 14,
        height: 1.6,
        color: AppColors.textPrimary,
      ),
    );
  }

  // Display actions for the review owner
  Widget _buildActions() {
    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.stretch,

      children: [
        const SizedBox(height: 16),

        const Divider(
          color: AppColors.border,
        ),

        const SizedBox(height: 4),

        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,

          children: [
            if (onEdit != null)
              TextButton.icon(
                onPressed: isBusy
                    ? null
                    : onEdit,

                icon: const Icon(
                  Icons.edit_outlined,
                  size: 19,
                ),

                label: const Text(
                  'Edit Review',
                ),

                style: TextButton.styleFrom(
                  foregroundColor:
                  AppColors.primaryDark,
                ),
              ),

            if (onDelete != null)
              TextButton.icon(
                onPressed: isBusy
                    ? null
                    : onDelete,

                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 19,
                ),

                label: const Text(
                  'Delete',
                ),

                style: TextButton.styleFrom(
                  foregroundColor:
                  AppColors.error,
                ),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,

      color: AppColors.surface,

      elevation: 1,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),

        side: BorderSide(
          color: isMyReview
              ? AppColors.primary.withValues(
            alpha: 0.45,
          )
              : AppColors.border,

          width: isMyReview ? 1.3 : 1,
        ),
      ),

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment.stretch,

          children: [
            // Customer information
            _buildReviewHeader(),

            const SizedBox(height: 16),

            // Star rating
            _buildRating(),

            const SizedBox(height: 14),

            // Customer feedback
            _buildComment(),

            // Only the review owner can see actions
            if (isMyReview &&
                (onEdit != null ||
                    onDelete != null))
              _buildActions(),
          ],
        ),
      ),
    );
  }
}