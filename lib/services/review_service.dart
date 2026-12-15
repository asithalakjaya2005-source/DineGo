import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/review_model.dart';

class ReviewService {
  final FirebaseFirestore _firestore;

  ReviewService({
    FirebaseFirestore? firestore,
  }) : _firestore =
      firestore ?? FirebaseFirestore.instance;

  // Firestore collection names
  static const String _restaurantsCollection =
      'restaurants';

  static const String _reviewsCollection =
      'reviews';

  // Validate Firestore document IDs
  void _validateDocumentId(
      String id,
      String fieldName,
      ) {
    if (id.trim().isEmpty ||
        id != id.trim() ||
        id.contains('/') ||
        id == '.' ||
        id == '..') {
      throw ArgumentError(
        'Invalid $fieldName.',
      );
    }
  }

  // Get the review collection of a restaurant
  CollectionReference<Map<String, dynamic>>
  _reviews(String restaurantId) {
    _validateDocumentId(
      restaurantId,
      'restaurant ID',
    );

    return _firestore
        .collection(_restaurantsCollection)
        .doc(restaurantId)
        .collection(_reviewsCollection);
  }

  // Get a specific review document
  DocumentReference<Map<String, dynamic>>
  _reviewDocument({
    required String restaurantId,
    required String userId,
  }) {
    _validateDocumentId(
      userId,
      'user ID',
    );

    return _reviews(restaurantId).doc(userId);
  }

  // Create a new restaurant review
  Future<void> createReview(
      ReviewModel review,
      ) async {
    if (!review.isValid) {
      throw ArgumentError(
        'Invalid review information.',
      );
    }

    final document = _reviewDocument(
      restaurantId: review.restaurantId,
      userId: review.userId,
    );

    // Use a transaction to prevent duplicate reviews
    await _firestore.runTransaction<void>(
          (transaction) async {
        final snapshot =
        await transaction.get(document);

        if (snapshot.exists) {
          throw StateError(
            'You have already reviewed this restaurant.',
          );
        }

        transaction.set(
          document,
          review.toCreateMap(),
        );
      },
    );
  }

  // Retrieve all reviews for a restaurant
  Future<List<ReviewModel>> getReviews(
      String restaurantId,
      ) async {
    final snapshot = await _reviews(restaurantId)
        .orderBy(
      'createdAt',
      descending: true,
    )
        .get();

    return snapshot.docs
        .map(
          (document) =>
          ReviewModel.fromFirestore(document),
    )
        .toList(growable: false);
  }

  // Listen for real-time restaurant review updates
  Stream<List<ReviewModel>> watchReviews(
      String restaurantId,
      ) {
    return _reviews(restaurantId)
        .orderBy(
      'createdAt',
      descending: true,
    )
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
          .map(
            (document) =>
            ReviewModel.fromFirestore(document),
      )
          .toList(growable: false),
    );
  }

  // Retrieve a customer's existing review
  Future<ReviewModel?> getUserReview({
    required String restaurantId,
    required String userId,
  }) async {
    final document = _reviewDocument(
      restaurantId: restaurantId,
      userId: userId,
    );

    final snapshot = await document.get();

    if (!snapshot.exists) {
      return null;
    }

    return ReviewModel.fromFirestore(snapshot);
  }

  // Listen for changes to a customer's review
  Stream<ReviewModel?> watchUserReview({
    required String restaurantId,
    required String userId,
  }) {
    final document = _reviewDocument(
      restaurantId: restaurantId,
      userId: userId,
    );

    return document.snapshots().map(
          (snapshot) {
        if (!snapshot.exists) {
          return null;
        }

        return ReviewModel.fromFirestore(snapshot);
      },
    );
  }

  // Update an existing restaurant review
  Future<void> updateReview(
      ReviewModel review,
      ) async {
    if (!review.isValid) {
      throw ArgumentError(
        'Invalid review information.',
      );
    }

    final document = _reviewDocument(
      restaurantId: review.restaurantId,
      userId: review.userId,
    );

    await _firestore.runTransaction<void>(
          (transaction) async {
        final snapshot =
        await transaction.get(document);

        if (!snapshot.exists) {
          throw StateError(
            'The review does not exist.',
          );
        }

        final existingReview =
        ReviewModel.fromFirestore(snapshot);

        if (!existingReview.isOwnedBy(
          review.userId,
        ) ||
            existingReview.restaurantId !=
                review.restaurantId) {
          throw StateError(
            'Invalid review ownership.',
          );
        }

        // Update only rating, comment and updatedAt
        transaction.update(
          document,
          review.toUpdateMap(),
        );
      },
    );
  }

  // Delete an existing restaurant review
  Future<void> deleteReview({
    required String restaurantId,
    required String userId,
  }) async {
    final document = _reviewDocument(
      restaurantId: restaurantId,
      userId: userId,
    );

    await _firestore.runTransaction<void>(
          (transaction) async {
        final snapshot =
        await transaction.get(document);

        if (!snapshot.exists) {
          throw StateError(
            'The review does not exist.',
          );
        }

        final existingReview =
        ReviewModel.fromFirestore(snapshot);

        if (!existingReview.isOwnedBy(userId) ||
            existingReview.restaurantId !=
                restaurantId) {
          throw StateError(
            'Invalid review ownership.',
          );
        }

        transaction.delete(document);
      },
    );
  }

  // Check whether a customer has already reviewed
  // the selected restaurant
  Future<bool> hasUserReview({
    required String restaurantId,
    required String userId,
  }) async {
    final document = _reviewDocument(
      restaurantId: restaurantId,
      userId: userId,
    );

    final snapshot = await document.get();

    return snapshot.exists;
  }
}