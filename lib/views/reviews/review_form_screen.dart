import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/review_model.dart';
import '../../viewmodels/review_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/error_message.dart';
import '../../widgets/star_rating.dart';

class ReviewFormScreen extends StatefulWidget {
  final ReviewViewModel viewModel;
  final String restaurantName;
  final ReviewModel? existingReview;

  const ReviewFormScreen({
    super.key,
    required this.viewModel,
    required this.restaurantName,
    this.existingReview,
  });

  @override
  State<ReviewFormScreen> createState() =>
      _ReviewFormScreenState();
}

class _ReviewFormScreenState
    extends State<ReviewFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _commentController;

  int _selectedRating = 0;

  bool _showRatingError = false;

  bool _isExitDialogOpen = false;

  bool _allowExit = false;

  ReviewViewModel get _viewModel =>
      widget.viewModel;

  bool get _isEditing =>
      widget.existingReview != null;

  // Check whether the form contains unsaved changes
  bool get _hasUnsavedChanges {
    final originalRating =
        widget.existingReview?.rating ?? 0;

    final originalComment =
        widget.existingReview?.comment.trim() ?? '';

    return _selectedRating != originalRating ||
        _commentController.text.trim() !=
            originalComment;
  }

  @override
  void initState() {
    super.initState();

    _selectedRating =
        widget.existingReview?.rating ?? 0;

    _commentController = TextEditingController(
      text: widget.existingReview?.comment ?? '',
    );
  }

  // Return a description of the selected rating
  String get _ratingDescription {
    switch (_selectedRating) {
      case 1:
        return 'Very Poor';

      case 2:
        return 'Poor';

      case 3:
        return 'Average';

      case 4:
        return 'Good';

      case 5:
        return 'Excellent';

      default:
        return 'Select your rating';
    }
  }

  // Update the selected star rating
  void _selectRating(int rating) {
    if (_viewModel.isSubmitting) return;

    setState(() {
      _selectedRating = rating;

      _showRatingError = false;
    });

    _viewModel.clearError();
  }

  // Validate the review comment
  String? _validateComment(String? value) {
    final comment = value?.trim() ?? '';

    if (comment.isEmpty) {
      return 'Please enter your review comment.';
    }

    if (!ReviewModel.isValidComment(comment)) {
      return 'Review comment must not exceed '
          '${ReviewModel.maxCommentLength} characters.';
    }

    return null;
  }

  // Submit or update the review
  Future<void> _submitReview() async {
    if (_viewModel.isSubmitting) {
      return;
    }

    FocusScope.of(context).unfocus();

    _viewModel.clearMessages();

    final validRating =
    ReviewModel.isValidRating(
      _selectedRating,
    );

    setState(() {
      _showRatingError = !validRating;
    });

    final validComment =
        _formKey.currentState?.validate() ?? false;

    if (!validRating || !validComment) {
      return;
    }

    bool success;

    if (_isEditing) {
      success = await _viewModel.updateReview(
        rating: _selectedRating,
        comment: _commentController.text.trim(),
      );
    } else {
      success = await _viewModel.addReview(
        rating: _selectedRating,
        comment: _commentController.text.trim(),
      );
    }

    if (!mounted) return;

    if (success) {
      // Return a successful result to the details screen
      setState(() {
        _allowExit = true;
      });

      Navigator.of(context).pop(true);
    }
  }

  // Confirm before discarding unsaved changes
  Future<void> _handleBack() async {
    if (!mounted ||
        _viewModel.isSubmitting ||
        _isExitDialogOpen) {
      return;
    }

    FocusScope.of(context).unfocus();

    if (!_hasUnsavedChanges) {
      setState(() {
        _allowExit = true;
      });

      Navigator.of(context).pop(false);

      return;
    }

    _isExitDialogOpen = true;

    try {
      final discard = await showDialog<bool>(
        context: context,

        builder: (dialogContext) {
          return AlertDialog(
            title: const Text(
              'Discard Changes?',
            ),

            content: const Text(
              'Your unsaved review changes '
                  'will be lost. Do you want to leave?',
            ),

            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop(false);
                },

                child: const Text(
                  'Keep Editing',
                ),
              ),

              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop(true);
                },

                style: TextButton.styleFrom(
                  foregroundColor: AppColors.error,
                ),

                child: const Text(
                  'Discard',
                ),
              ),
            ],
          );
        },
      );

      if (!mounted) return;

      if (discard == true) {
        _viewModel.clearMessages();

        setState(() {
          _allowExit = true;
        });

        Navigator.of(context).pop(false);
      }
    } finally {
      _isExitDialogOpen = false;
    }
  }

  // Display restaurant information
  Widget _buildRestaurantInformation() {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: AppColors.primary.withValues(
          alpha: 0.08,
        ),

        borderRadius: BorderRadius.circular(16),

        border: Border.all(
          color: AppColors.primary.withValues(
            alpha: 0.25,
          ),
        ),
      ),

      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,

            decoration: BoxDecoration(
              color: AppColors.primary.withValues(
                alpha: 0.15,
              ),

              borderRadius:
              BorderRadius.circular(14),
            ),

            child: const Icon(
              Icons.restaurant_rounded,
              size: 28,
              color: AppColors.primaryDark,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,

              children: [
                const Text(
                  'Reviewing Restaurant',

                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  widget.restaurantName,

                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Display the star rating selection
  Widget _buildRatingSection() {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: AppColors.surface,

        borderRadius: BorderRadius.circular(16),

        border: Border.all(
          color: _showRatingError
              ? AppColors.error
              : AppColors.border,
        ),
      ),

      child: Column(
        children: [
          const Text(
            'Rate Your Experience',

            textAlign: TextAlign.center,

            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'How was your restaurant experience?',

            textAlign: TextAlign.center,

            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),

          const SizedBox(height: 20),

          StarRating(
            rating: _selectedRating.toDouble(),

            size: 36,

            enabled: !_viewModel.isSubmitting,

            onRatingChanged: _selectRating,
          ),

          const SizedBox(height: 12),

          Text(
            _ratingDescription,

            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,

              color: _selectedRating == 0
                  ? AppColors.textSecondary
                  : AppColors.primaryDark,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            '$_selectedRating / 5 stars',

            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),

          if (_showRatingError) ...[
            const SizedBox(height: 12),

            const Text(
              'Please select a rating between '
                  '1 and 5 stars.',

              textAlign: TextAlign.center,

              style: TextStyle(
                fontSize: 13,
                color: AppColors.error,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // Display the review comment input
  Widget _buildCommentSection() {
    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.start,

      children: [
        const Text(
          'Write Your Review',

          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),

        const SizedBox(height: 8),

        const Text(
          'Share your experience with the food, '
              'service and restaurant atmosphere.',

          style: TextStyle(
            fontSize: 14,
            height: 1.5,
            color: AppColors.textSecondary,
          ),
        ),

        const SizedBox(height: 14),

        TextFormField(
          controller: _commentController,

          enabled: !_viewModel.isSubmitting,

          keyboardType: TextInputType.multiline,

          textCapitalization:
          TextCapitalization.sentences,

          minLines: 5,

          maxLines: 8,

          maxLength: ReviewModel.maxCommentLength,

          validator: _validateComment,

          onChanged: (_) {
            if (_viewModel.operationError != null) {
              _viewModel.clearError();
            }
          },

          style: const TextStyle(
            fontSize: 15,
            height: 1.5,
            color: AppColors.textPrimary,
          ),

          decoration: InputDecoration(
            hintText:
            'Tell us about your experience...',

            hintStyle: const TextStyle(
              color: AppColors.textSecondary,
            ),

            filled: true,

            fillColor: AppColors.surface,

            contentPadding:
            const EdgeInsets.all(16),

            border: OutlineInputBorder(
              borderRadius:
              BorderRadius.circular(14),

              borderSide: const BorderSide(
                color: AppColors.border,
              ),
            ),

            enabledBorder: OutlineInputBorder(
              borderRadius:
              BorderRadius.circular(14),

              borderSide: const BorderSide(
                color: AppColors.border,
              ),
            ),

            focusedBorder: OutlineInputBorder(
              borderRadius:
              BorderRadius.circular(14),

              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.5,
              ),
            ),

            errorBorder: OutlineInputBorder(
              borderRadius:
              BorderRadius.circular(14),

              borderSide: const BorderSide(
                color: AppColors.error,
              ),
            ),

            focusedErrorBorder:
            OutlineInputBorder(
              borderRadius:
              BorderRadius.circular(14),

              borderSide: const BorderSide(
                color: AppColors.error,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Display the review guidelines
  Widget _buildReviewGuidelines() {
    return Container(
      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: AppColors.primary.withValues(
          alpha: 0.06,
        ),

        borderRadius: BorderRadius.circular(12),
      ),

      child: const Row(
        crossAxisAlignment:
        CrossAxisAlignment.start,

        children: [
          Icon(
            Icons.info_outline_rounded,
            color: AppColors.primaryDark,
            size: 22,
          ),

          SizedBox(width: 10),

          Expanded(
            child: Text(
              'Please share honest and respectful '
                  'feedback based on your own experience. '
                  'Your profile name will be displayed '
                  'with your review.',

              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Display the submit or update button
  Widget _buildSubmitButton() {
    return CustomButton(
      text: _isEditing
          ? 'Update Review'
          : 'Submit Review',

      icon: _isEditing
          ? Icons.save_outlined
          : Icons.send_rounded,

      isLoading: _viewModel.isSubmitting,

      onPressed: _viewModel.isBusy
          ? null
          : _submitReview,
    );
  }

  @override
  void dispose() {
    _commentController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,

      builder: (context, child) {
        return PopScope<bool>(
          canPop: _allowExit,

          onPopInvokedWithResult:
              (didPop, result) {
            if (didPop) return;

            _handleBack();
          },

          child: Scaffold(
            backgroundColor: AppColors.background,

            appBar: AppBar(
              backgroundColor: AppColors.background,

              elevation: 0,

              title: Text(
                _isEditing
                    ? 'Edit Review'
                    : 'Write a Review',
              ),

              leading: IconButton(
                onPressed: _viewModel.isSubmitting
                    ? null
                    : _handleBack,

                tooltip: 'Back',

                icon: const Icon(
                  Icons.arrow_back_rounded,
                ),
              ),
            ),

            body: SafeArea(
              child: Align(
                alignment: Alignment.topCenter,

                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior
                      .onDrag,

                  padding: const EdgeInsets.all(20),

                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 600,
                    ),

                    child: Form(
                      key: _formKey,

                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.stretch,

                        children: [
                          Text(
                            _isEditing
                                ? 'Update Your Experience'
                                : 'Share Your Experience',

                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),

                          const SizedBox(height: 8),

                          const Text(
                            'Your feedback helps other '
                                'customers discover great '
                                'restaurants.',

                            style: TextStyle(
                              fontSize: 14,
                              height: 1.5,
                              color:
                              AppColors.textSecondary,
                            ),
                          ),

                          const SizedBox(height: 24),

                          _buildRestaurantInformation(),

                          const SizedBox(height: 20),

                          if (_viewModel.errorMessage !=
                              null) ...[
                            ErrorMessage(
                              message:
                              _viewModel.errorMessage,

                              onDismiss:
                              _viewModel.clearError,
                            ),

                            const SizedBox(height: 16),
                          ],

                          _buildRatingSection(),

                          const SizedBox(height: 24),

                          _buildCommentSection(),

                          const SizedBox(height: 16),

                          _buildReviewGuidelines(),

                          const SizedBox(height: 24),

                          _buildSubmitButton(),

                          const SizedBox(height: 12),

                          TextButton(
                            onPressed:
                            _viewModel.isSubmitting
                                ? null
                                : _handleBack,

                            child: const Text(
                              'Cancel',
                            ),
                          ),

                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}