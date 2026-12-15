import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/review_model.dart';
import '../repositories/review_repository.dart';
import '../utils/rating_utils.dart';

// Review loading states
enum ReviewStatus {
  initial,
  loading,
  loaded,
  error,
}

class ReviewViewModel extends ChangeNotifier {
  final ReviewRepository _repository;

  StreamSubscription<List<ReviewModel>>?
  _reviewsSubscription;

  ReviewStatus _status = ReviewStatus.initial;

  List<ReviewModel> _reviews = [];

  String? _restaurantId;
  String? _activeUserId;

  String? _loadingError;
  String? _operationError;
  String? _successMessage;

  bool _isSubmitting = false;
  bool _isDisposed = false;

  int _sessionVersion = 0;

  ReviewViewModel({
    ReviewRepository? repository,
  }) : _repository =
      repository ?? ReviewRepository();

  // Public getters
  ReviewStatus get status => _status;

  String? get restaurantId => _restaurantId;

  String? get currentUserId =>
      _repository.currentUserId;

  bool get isLoading =>
      _status == ReviewStatus.loading;

  bool get isSubmitting => _isSubmitting;

  bool get isBusy => isLoading || isSubmitting;

  bool get hasError => errorMessage != null;

  String? get loadingError => _loadingError;

  String? get operationError => _operationError;

  String? get errorMessage =>
      _operationError ?? _loadingError;

  String? get successMessage => _successMessage;

  bool get canAccessReviews =>
      _repository.canAccessReviews;

  // Check whether the active user session is valid
  bool get _hasActiveSession =>
      _activeUserId != null &&
          _repository.canAccessReviews &&
          _repository.currentUserId == _activeUserId;

  // Return an immutable list of restaurant reviews
  List<ReviewModel> get reviews {
    if (!_hasActiveSession) {
      return const [];
    }

    return List.unmodifiable(_reviews);
  }

  // Check whether the restaurant has reviews
  bool get hasReviews => reviews.isNotEmpty;

  // Calculate the restaurant rating summary
  RatingSummary get ratingSummary =>
      RatingSummary.fromReviews(reviews);

  // Get the average restaurant rating
  double get averageRating =>
      ratingSummary.averageRating;

  // Get the total number of restaurant reviews
  int get reviewCount =>
      ratingSummary.reviewCount;

  // Get the formatted average rating
  String get formattedAverageRating =>
      ratingSummary.formattedAverageRating;

  // Get the overall restaurant rating description
  String get ratingLabel =>
      ratingSummary.ratingLabel;

  // Get the number of reviews for each star rating
  Map<int, int> get ratingCounts =>
      ratingSummary.ratingCounts;

  // Get the percentage of a particular star rating
  double ratingPercentage(int rating) {
    return ratingSummary.percentageForRating(rating);
  }

  // Get the current customer's existing review
  ReviewModel? get myReview {
    if (!_hasActiveSession) {
      return null;
    }

    for (final review in _reviews) {
      if (review.isOwnedBy(_activeUserId!)) {
        return review;
      }
    }

    return null;
  }

  // Check whether the customer has submitted a review
  bool get hasMyReview => myReview != null;

  // Check whether review operations are available
  bool get _canPerformOperation =>
      !_isDisposed &&
          !_isSubmitting &&
          _status == ReviewStatus.loaded &&
          _restaurantId != null &&
          _hasActiveSession;

  // Check whether the customer can submit a review
  bool get canAddReview =>
      _canPerformOperation && !hasMyReview;

  // Check whether the customer can edit a review
  bool get canEditReview =>
      _canPerformOperation && hasMyReview;

  // Check whether the customer can delete a review
  bool get canDeleteReview =>
      _canPerformOperation && hasMyReview;

  // Notify listeners safely
  void _notify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  // Check whether an asynchronous operation
  // belongs to the current loading session
  bool _isCurrentSession(int version) {
    return !_isDisposed &&
        version == _sessionVersion;
  }

  // Load real-time reviews for a restaurant
  Future<void> loadReviews(
      String restaurantId,
      ) async {
    if (_isDisposed || _isSubmitting) {
      return;
    }

    final version = ++_sessionVersion;

    final previousSubscription =
        _reviewsSubscription;

    _reviewsSubscription = null;

    _restaurantId = restaurantId;
    _activeUserId = _repository.currentUserId;

    _reviews = [];
    _loadingError = null;
    _operationError = null;
    _successMessage = null;

    _status = ReviewStatus.loading;

    _notify();

    try {
      await previousSubscription?.cancel();

      if (!_isCurrentSession(version)) {
        return;
      }

      if (!_hasActiveSession) {
        throw StateError(
          'Please sign in with a verified email '
              'address to access restaurant reviews.',
        );
      }

      if (restaurantId.trim().isEmpty) {
        throw ArgumentError(
          'Invalid restaurant ID.',
        );
      }

      // Subscribe to real-time Firestore updates
      _reviewsSubscription = _repository
          .watchReviews(restaurantId)
          .listen(
            (updatedReviews) {
          if (!_isCurrentSession(version)) {
            return;
          }

          if (!_hasActiveSession) {
            _handleSessionError();
            return;
          }

          _reviews = List.unmodifiable(
            updatedReviews,
          );

          _loadingError = null;
          _status = ReviewStatus.loaded;

          _notify();
        },

        onError: (Object error) {
          if (!_isCurrentSession(version)) {
            return;
          }

          _reviews = [];

          _loadingError =
              _getErrorMessage(error);

          _status = ReviewStatus.error;

          _notify();
        },
      );
    } catch (error) {
      if (!_isCurrentSession(version)) {
        return;
      }

      _reviews = [];

      _loadingError =
          _getErrorMessage(error);

      _status = ReviewStatus.error;

      _notify();
    }
  }

  // Handle an expired or changed authentication session
  void _handleSessionError() {
    _reviews = [];

    _loadingError =
    'Your authentication session has changed. '
        'Please sign in again.';

    _successMessage = null;

    _status = ReviewStatus.error;

    _notify();
  }

  // Reload reviews after a loading error
  Future<void> retry() async {
    final selectedRestaurant = _restaurantId;

    if (selectedRestaurant == null ||
        _isDisposed ||
        _isSubmitting) {
      return;
    }

    await loadReviews(selectedRestaurant);
  }

  // Validate review rating and comment
  String? _validateReview({
    required int rating,
    required String comment,
  }) {
    if (!ReviewModel.isValidRating(rating)) {
      return 'Please select a rating between '
          '1 and 5 stars.';
    }

    if (comment.trim().isEmpty) {
      return 'Please enter your review comment.';
    }

    if (!ReviewModel.isValidComment(comment)) {
      return 'Review comment must not exceed '
          '${ReviewModel.maxCommentLength} characters.';
    }

    return null;
  }

  // Display a validation or operation error
  bool _setOperationError(String message) {
    if (_isDisposed) {
      return false;
    }

    _operationError = message;
    _successMessage = null;

    _notify();

    return false;
  }

  // Execute review operations safely
  Future<bool> _runOperation(
      Future<void> Function() operation, {
        required String successMessage,
      }) async {
    if (_isDisposed || _isSubmitting) {
      return false;
    }

    if (!_canPerformOperation) {
      return _setOperationError(
        'Reviews are currently unavailable. '
            'Please try again.',
      );
    }

    final version = _sessionVersion;

    _isSubmitting = true;
    _operationError = null;
    _successMessage = null;

    _notify();

    try {
      await operation();

      if (!_isCurrentSession(version)) {
        return false;
      }

      if (!_hasActiveSession) {
        _handleSessionError();
        return false;
      }

      _successMessage = successMessage;

      // The Firestore listener automatically updates
      // reviews and their calculated rating summary
      return true;
    } catch (error) {
      if (!_isCurrentSession(version)) {
        return false;
      }

      _operationError =
          _getErrorMessage(error);

      return false;
    } finally {
      if (_isCurrentSession(version)) {
        _isSubmitting = false;

        _notify();
      }
    }
  }

  // Submit a new restaurant review
  Future<bool> addReview({
    required int rating,
    required String comment,
  }) async {
    if (_isDisposed || _isSubmitting) {
      return false;
    }

    if (!_canPerformOperation) {
      return _setOperationError(
        'Please wait until reviews are loaded.',
      );
    }

    if (hasMyReview) {
      return _setOperationError(
        'You have already reviewed this restaurant.',
      );
    }

    final validationError = _validateReview(
      rating: rating,
      comment: comment,
    );

    if (validationError != null) {
      return _setOperationError(
        validationError,
      );
    }

    final selectedRestaurant = _restaurantId!;

    return _runOperation(
          () async {
        await _repository.createReview(
          restaurantId: selectedRestaurant,
          rating: rating,
          comment: comment.trim(),
        );
      },

      successMessage:
      'Your review was submitted successfully.',
    );
  }

  // Update the customer's existing review
  Future<bool> updateReview({
    required int rating,
    required String comment,
  }) async {
    if (_isDisposed || _isSubmitting) {
      return false;
    }

    if (!_canPerformOperation) {
      return _setOperationError(
        'Please wait until reviews are loaded.',
      );
    }

    if (!hasMyReview) {
      return _setOperationError(
        'Your review was not found.',
      );
    }

    final validationError = _validateReview(
      rating: rating,
      comment: comment,
    );

    if (validationError != null) {
      return _setOperationError(
        validationError,
      );
    }

    final selectedRestaurant = _restaurantId!;

    return _runOperation(
          () async {
        await _repository.updateReview(
          restaurantId: selectedRestaurant,
          rating: rating,
          comment: comment.trim(),
        );
      },

      successMessage:
      'Your review was updated successfully.',
    );
  }

  // Delete the customer's existing review
  Future<bool> deleteReview() async {
    if (_isDisposed || _isSubmitting) {
      return false;
    }

    if (!_canPerformOperation) {
      return _setOperationError(
        'Please wait until reviews are loaded.',
      );
    }

    if (!hasMyReview) {
      return _setOperationError(
        'Your review was not found.',
      );
    }

    final selectedRestaurant = _restaurantId!;

    return _runOperation(
          () async {
        await _repository.deleteReview(
          selectedRestaurant,
        );
      },

      successMessage:
      'Your review was deleted successfully.',
    );
  }

  // Check whether a review belongs to
  // the currently authenticated user
  bool isMyReview(ReviewModel review) {
    return _hasActiveSession &&
        review.restaurantId == _restaurantId &&
        _repository.isMyReview(review);
  }

  // Convert errors into user-friendly messages
  String _getErrorMessage(Object error) {
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission to '
              'perform this operation.';

        case 'unauthenticated':
          return 'Please sign in to continue.';

        case 'unavailable':
          return 'The service is temporarily unavailable. '
              'Please check your internet connection.';

        case 'deadline-exceeded':
          return 'The request timed out. '
              'Please try again.';

        case 'not-found':
          return 'The requested information '
              'could not be found.';

        case 'already-exists':
          return 'You have already reviewed '
              'this restaurant.';

        case 'resource-exhausted':
          return 'The service limit has been reached. '
              'Please try again later.';

        case 'aborted':
          return 'The operation could not be completed. '
              'Please try again.';

        default:
          return 'Unable to complete the review '
              'operation. Please try again.';
      }
    }

    if (error is ArgumentError) {
      return error.message?.toString() ??
          'Invalid review information.';
    }

    if (error is StateError) {
      return error.message;
    }

    if (error is FormatException) {
      return 'Unable to load the review information.';
    }

    return 'Something went wrong. Please try again.';
  }

  // Clear operation error messages
  void clearError() {
    if (_isDisposed) return;

    _operationError = null;

    _notify();
  }

  // Clear the previous success message
  void clearSuccessMessage() {
    if (_isDisposed) return;

    _successMessage = null;

    _notify();
  }

  // Clear operation feedback messages
  void clearMessages() {
    if (_isDisposed) return;

    _operationError = null;
    _successMessage = null;

    _notify();
  }

  // Release stream subscriptions and resources
  @override
  void dispose() {
    _isDisposed = true;

    _sessionVersion++;

    final subscription =
        _reviewsSubscription;

    _reviewsSubscription = null;

    if (subscription != null) {
      unawaited(subscription.cancel());
    }

    _reviews = [];

    super.dispose();
  }
}