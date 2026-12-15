import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../models/review_model.dart';
import '../viewmodels/review_viewmodel.dart';
import '../views/reviews/review_form_screen.dart';
import 'rating_summary_card.dart';
import 'review_card.dart';
import 'custom_button.dart';
import 'error_message.dart';

class RestaurantReviewsSection extends StatefulWidget {
  final String restaurantId;
  final String restaurantName;

  const RestaurantReviewsSection({
    super.key,
    required this.restaurantId,
    required this.restaurantName,
  });

  @override
  State<RestaurantReviewsSection> createState() =>
      _RestaurantReviewsSectionState();
}

class _RestaurantReviewsSectionState
    extends State<RestaurantReviewsSection> {
  late final ReviewViewModel _viewModel;

  bool _isDialogOrFormOpen = false;

  @override
  void initState() {
    super.initState();

    _viewModel = ReviewViewModel();

    unawaited(
      _viewModel.loadReviews(widget.restaurantId),
    );
  }

  // Open the add or edit review screen
  Future<void> _openReviewForm({
    ReviewModel? existingReview,
  }) async {
    if (!mounted ||
        _viewModel.isBusy ||
        _isDialogOrFormOpen) {
      return;
    }

    if (existingReview == null &&
        !_viewModel.canAddReview) {
      return;
    }

    if (existingReview != null &&
        (!_viewModel.canEditReview ||
            !_viewModel.isMyReview(existingReview))) {
      return;
    }

    _isDialogOrFormOpen = true;

    _viewModel.clearMessages();

    try {
      final success = await Navigator.of(context)
          .push<bool>(
        MaterialPageRoute<bool>(
          builder: (context) {
            return ReviewFormScreen(
              viewModel: _viewModel,
              restaurantName: widget.restaurantName,
              existingReview: existingReview,
            );
          },
        ),
      );

      if (!mounted) return;

      if (success == true) {
        _showSuccessMessage();
      }
    } finally {
      _isDialogOrFormOpen = false;
    }
  }

  // Display a successful operation message
  void _showSuccessMessage() {
    if (!mounted) return;

    final message = _viewModel.successMessage;

    if (message == null || message.isEmpty) {
      return;
    }

    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );

    _viewModel.clearSuccessMessage();
  }

  // Confirm before deleting the customer's review
  Future<void> _confirmDeleteReview() async {
    if (!mounted ||
        !_viewModel.canDeleteReview ||
        _isDialogOrFormOpen) {
      return;
    }

    _isDialogOrFormOpen = true;

    _viewModel.clearMessages();

    try {
      final confirmed = await showDialog<bool>(
        context: context,

        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Delete Review?'),

            content: const Text(
              'Are you sure you want to delete '
                  'your review? This action cannot '
                  'be undone.',
            ),

            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext)
                      .pop(false);
                },

                child: const Text('Cancel'),
              ),

              ElevatedButton(
                onPressed: () {
                  Navigator.of(dialogContext)
                      .pop(true);
                },

                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                ),

                child: const Text('Delete Review'),
              ),
            ],
          );
        },
      );

      if (!mounted || confirmed != true) {
        return;
      }

      if (!_viewModel.canDeleteReview) {
        return;
      }

      final success =
      await _viewModel.deleteReview();

      if (!mounted) return;

      if (success) {
        _showSuccessMessage();
      }
    } finally {
      _isDialogOrFormOpen = false;
    }
  }

  // Display the review loading state
  Widget _buildLoadingState() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 40),

      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            CircularProgressIndicator(
              color: AppColors.primary,
            ),

            SizedBox(height: 16),

            Text(
              'Loading restaurant reviews...',

              textAlign: TextAlign.center,

              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Display the review loading error
  Widget _buildErrorState() {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: AppColors.surface,

        borderRadius: BorderRadius.circular(16),

        border: Border.all(
          color: AppColors.border,
        ),
      ),

      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 42,
            color: AppColors.error,
          ),

          const SizedBox(height: 14),

          const Text(
            'Unable to Load Reviews',

            textAlign: TextAlign.center,

            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            _viewModel.loadingError ??
                'Please check your internet '
                    'connection and try again.',

            textAlign: TextAlign.center,

            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),

          const SizedBox(height: 20),

          OutlinedButton.icon(
            onPressed: _viewModel.isBusy
                ? null
                : () {
              unawaited(_viewModel.retry());
            },

            icon: const Icon(
              Icons.refresh_rounded,
            ),

            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  // Display the add or edit review button
  Widget _buildReviewAction() {
    final myReview = _viewModel.myReview;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,

      children: [
        CustomButton(
          text: myReview == null
              ? 'Write a Review'
              : 'Edit Your Review',

          icon: myReview == null
              ? Icons.rate_review_outlined
              : Icons.edit_outlined,

          isLoading: _viewModel.isSubmitting,

          onPressed: myReview == null
              ? (_viewModel.canAddReview
              ? () => _openReviewForm()
              : null)
              : (_viewModel.canEditReview
              ? () => _openReviewForm(
            existingReview: myReview,
          )
              : null),
        ),

        const SizedBox(height: 10),

        Text(
          myReview == null
              ? 'Share your experience with '
              'other customers.'
              : 'You have already reviewed '
              'this restaurant.',

          textAlign: TextAlign.center,

          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  // Display the customer reviews heading
  Widget _buildReviewsHeading() {
    final count = _viewModel.reviewCount;

    return Wrap(
      alignment: WrapAlignment.spaceBetween,

      crossAxisAlignment:
      WrapCrossAlignment.center,

      spacing: 12,
      runSpacing: 8,

      children: [
        const Text(
          'Customer Reviews',

          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),

        Text(
          count == 1
              ? '1 review'
              : '$count reviews',

          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  // Display all restaurant reviews
  Widget _buildReviewsList() {
    final reviews = _viewModel.reviews;

    if (reviews.isEmpty) {
      return const SizedBox.shrink();
    }

    final myReview = _viewModel.myReview;

    // Display the current customer's review first
    final orderedReviews = [
      ?myReview,

      ...reviews.where(
            (review) => review.id != myReview?.id,
      ),
    ];

    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.stretch,

      children: [
        _buildReviewsHeading(),

        const SizedBox(height: 16),

        for (final review in orderedReviews)
          Padding(
            key: ValueKey(review.id),

            padding: const EdgeInsets.only(
              bottom: 14,
            ),

            child: ReviewCard(
              review: review,

              isMyReview:
              _viewModel.isMyReview(review),

              isBusy: _viewModel.isBusy,

              onEdit: _viewModel.isMyReview(review)
                  ? () => _openReviewForm(
                existingReview: review,
              )
                  : null,

              onDelete:
              _viewModel.isMyReview(review)
                  ? _confirmDeleteReview
                  : null,
            ),
          ),
      ],
    );
  }

  // Display the complete restaurant review section
  Widget _buildReviewSection() {
    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.stretch,

      children: [
        RatingSummaryCard(
          summary: _viewModel.ratingSummary,
        ),

        const SizedBox(height: 20),

        if (_viewModel.operationError != null) ...[
          ErrorMessage(
            message: _viewModel.operationError,

            onDismiss: _viewModel.clearError,
          ),

          const SizedBox(height: 16),
        ],

        _buildReviewAction(),

        const SizedBox(height: 28),

        _buildReviewsList(),
      ],
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,

      builder: (context, child) {
        if (_viewModel.status ==
            ReviewStatus.initial ||
            _viewModel.status ==
                ReviewStatus.loading) {
          return _buildLoadingState();
        }

        if (_viewModel.status ==
            ReviewStatus.error) {
          return _buildErrorState();
        }

        if (!_viewModel.canAccessReviews) {
          return const Padding(
            padding: EdgeInsets.all(16),

            child: Text(
              'Please sign in with a verified '
                  'email address to access reviews.',

              textAlign: TextAlign.center,
            ),
          );
        }

        return _buildReviewSection();
      },
    );
  }
}