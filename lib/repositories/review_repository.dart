import 'package:firebase_auth/firebase_auth.dart';
import '../models/review_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/review_service.dart';

class ReviewRepository {
  final ReviewService _reviewService;
  final AuthService _authService;
  final FirestoreService _firestoreService;

  ReviewRepository({
    ReviewService? reviewService,
    AuthService? authService,
    FirestoreService? firestoreService,
  })  : _reviewService =
      reviewService ?? ReviewService(),
        _authService =
            authService ?? AuthService(),
        _firestoreService =
            firestoreService ?? FirestoreService();

  // Get the currently authenticated user
  User? get currentUser =>
      _authService.currentUser;

  // Get the current user's Firebase UID
  String? get currentUserId =>
      currentUser?.uid;

  // Check whether the customer can access reviews
  bool get canAccessReviews =>
      currentUser != null &&
          _authService.isEmailVerified;

  // Require an authenticated and verified user
  User _requireVerifiedUser() {
    final user = currentUser;

    if (user == null) {
      throw StateError(
        'Please sign in to access restaurant reviews.',
      );
    }

    if (!user.emailVerified) {
      throw StateError(
        'Please verify your email address '
            'before accessing restaurant reviews.',
      );
    }

    return user;
  }

  // Ensure the authentication session has not changed
  void _ensureSameUser(String userId) {
    final user = _requireVerifiedUser();

    if (user.uid != userId) {
      throw StateError(
        'Your authentication session has changed. '
            'Please try again.',
      );
    }
  }

  // Validate the restaurant ID
  void _validateRestaurantId(
      String restaurantId,
      ) {
    if (restaurantId.trim().isEmpty ||
        restaurantId != restaurantId.trim() ||
        restaurantId.contains('/') ||
        restaurantId == '.' ||
        restaurantId == '..') {
      throw ArgumentError(
        'Invalid restaurant ID.',
      );
    }
  }

  // Validate the review rating and comment
  void _validateReview({
    required int rating,
    required String comment,
  }) {
    if (!ReviewModel.isValidRating(rating)) {
      throw ArgumentError(
        'Please select a rating between '
            '1 and 5 stars.',
      );
    }

    if (comment.trim().isEmpty) {
      throw ArgumentError(
        'Please enter your review comment.',
      );
    }

    if (!ReviewModel.isValidComment(comment)) {
      throw ArgumentError(
        'Review comment must not exceed '
            '${ReviewModel.maxCommentLength} characters.',
      );
    }
  }

  // Create a new restaurant review
  Future<void> createReview({
    required String restaurantId,
    required int rating,
    required String comment,
  }) async {
    final user = _requireVerifiedUser();

    _validateRestaurantId(restaurantId);

    _validateReview(
      rating: rating,
      comment: comment,
    );

    // Retrieve the customer's registered profile
    final profile =
    await _firestoreService.getUserProfile(
      user.uid,
    );

    _ensureSameUser(user.uid);

    if (profile == null) {
      throw StateError(
        'User profile was not found. '
            'Please complete your profile first.',
      );
    }

    final authorName = profile.fullName.trim();

    if (authorName.isEmpty) {
      throw StateError(
        'Your profile name is unavailable.',
      );
    }

    // Use the Firebase UID as the review document ID
    final review = ReviewModel(
      id: user.uid,
      restaurantId: restaurantId,
      userId: user.uid,
      authorName: authorName,
      rating: rating,
      comment: comment.trim(),
    );

    if (!review.isValid) {
      throw StateError(
        'Invalid review information.',
      );
    }

    _ensureSameUser(user.uid);

    // The service transaction prevents duplicate reviews
    await _reviewService.createReview(review);
  }

  // Retrieve all reviews for a restaurant
  Future<List<ReviewModel>> getReviews(
      String restaurantId,
      ) async {
    final user = _requireVerifiedUser();

    _validateRestaurantId(restaurantId);

    final reviews =
    await _reviewService.getReviews(
      restaurantId,
    );

    _ensureSameUser(user.uid);

    return reviews;
  }

  // Listen for real-time restaurant review updates
  Stream<List<ReviewModel>> watchReviews(
      String restaurantId,
      ) {
    final user = _requireVerifiedUser();

    _validateRestaurantId(restaurantId);

    return _reviewService
        .watchReviews(restaurantId)
        .map((reviews) {
      _ensureSameUser(user.uid);

      return reviews;
    });
  }

  // Retrieve the current customer's review
  Future<ReviewModel?> getMyReview(
      String restaurantId,
      ) async {
    final user = _requireVerifiedUser();

    _validateRestaurantId(restaurantId);

    final review =
    await _reviewService.getUserReview(
      restaurantId: restaurantId,
      userId: user.uid,
    );

    _ensureSameUser(user.uid);

    return review;
  }

  // Listen for changes to the current customer's review
  Stream<ReviewModel?> watchMyReview(
      String restaurantId,
      ) {
    final user = _requireVerifiedUser();

    _validateRestaurantId(restaurantId);

    return _reviewService
        .watchUserReview(
      restaurantId: restaurantId,
      userId: user.uid,
    )
        .map((review) {
      _ensureSameUser(user.uid);

      return review;
    });
  }

  // Check whether the customer has already submitted
  // a review for the selected restaurant
  Future<bool> hasMyReview(
      String restaurantId,
      ) async {
    final user = _requireVerifiedUser();

    _validateRestaurantId(restaurantId);

    final exists =
    await _reviewService.hasUserReview(
      restaurantId: restaurantId,
      userId: user.uid,
    );

    _ensureSameUser(user.uid);

    return exists;
  }

  // Update the current customer's existing review
  Future<void> updateReview({
    required String restaurantId,
    required int rating,
    required String comment,
  }) async {
    final user = _requireVerifiedUser();

    _validateRestaurantId(restaurantId);

    _validateReview(
      rating: rating,
      comment: comment,
    );

    final existingReview =
    await _reviewService.getUserReview(
      restaurantId: restaurantId,
      userId: user.uid,
    );

    _ensureSameUser(user.uid);

    if (existingReview == null) {
      throw StateError(
        'Your review was not found.',
      );
    }

    if (!existingReview.isOwnedBy(user.uid) ||
        existingReview.restaurantId !=
            restaurantId) {
      throw StateError(
        'You can only update your own reviews.',
      );
    }

    // Preserve the original review ownership
    // and creation information
    final updatedReview = existingReview.copyWith(
      rating: rating,
      comment: comment.trim(),
    );

    if (!updatedReview.isValid) {
      throw StateError(
        'Invalid review information.',
      );
    }

    _ensureSameUser(user.uid);

    await _reviewService.updateReview(
      updatedReview,
    );
  }

  // Delete the current customer's review
  Future<void> deleteReview(
      String restaurantId,
      ) async {
    final user = _requireVerifiedUser();

    _validateRestaurantId(restaurantId);

    final existingReview =
    await _reviewService.getUserReview(
      restaurantId: restaurantId,
      userId: user.uid,
    );

    _ensureSameUser(user.uid);

    if (existingReview == null) {
      throw StateError(
        'Your review was not found.',
      );
    }

    if (!existingReview.isOwnedBy(user.uid) ||
        existingReview.restaurantId !=
            restaurantId) {
      throw StateError(
        'You can only delete your own reviews.',
      );
    }

    _ensureSameUser(user.uid);

    await _reviewService.deleteReview(
      restaurantId: restaurantId,
      userId: user.uid,
    );
  }

  // Check whether a review belongs to
  // the currently authenticated customer
  bool isMyReview(ReviewModel review) {
    final user = currentUser;

    if (user == null || !user.emailVerified) {
      return false;
    }

    return review.isOwnedBy(user.uid);
  }
}