import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/favorite_model.dart';

class FavoriteService {
  final FirebaseFirestore _firestore;

  FavoriteService({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  // Validate the user document ID.
  void _validateUserId(String userId) {
    if (userId.trim().isEmpty ||
        userId != userId.trim() ||
        userId.contains('/') ||
        userId == '.' ||
        userId == '..') {
      throw ArgumentError('Invalid user ID.');
    }
  }

  // Validate the restaurant document ID.
  void _validateRestaurantId(String restaurantId) {
    if (!FavoriteModel.isValidRestaurantId(restaurantId)) {
      throw ArgumentError('Invalid restaurant ID.');
    }
  }

  // Return the favorites collection of a customer.
  CollectionReference<Map<String, dynamic>> _favorites(
      String userId,
      ) {
    _validateUserId(userId);

    return _firestore
        .collection('users')
        .doc(userId)
        .collection('favorites');
  }

  // Return a specific favorite document.
  DocumentReference<Map<String, dynamic>> _favoriteDocument(
      String userId,
      String restaurantId,
      ) {
    _validateRestaurantId(restaurantId);

    return _favorites(userId).doc(restaurantId);
  }

  // Add a restaurant to favorites.
  Future<void> addFavorite({
    required String userId,
    required String restaurantId,
  }) async {
    final document = _favoriteDocument(
      userId,
      restaurantId,
    );

    final favorite = FavoriteModel(
      id: restaurantId,
      restaurantId: restaurantId,
    );

    await _firestore.runTransaction<void>(
          (transaction) async {
        final snapshot = await transaction.get(document);

        // Prevent duplicate favorite documents.
        if (snapshot.exists) {
          return;
        }

        transaction.set(
          document,
          favorite.toCreateMap(),
        );
      },
    );
  }

  // Remove a restaurant from favorites.
  Future<void> removeFavorite({
    required String userId,
    required String restaurantId,
  }) async {
    final document = _favoriteDocument(
      userId,
      restaurantId,
    );

    await _firestore.runTransaction<void>(
          (transaction) async {
        final snapshot = await transaction.get(document);

        if (!snapshot.exists) {
          return;
        }

        transaction.delete(document);
      },
    );
  }

  // Retrieve all saved favorites.
  Future<List<FavoriteModel>> getFavorites(
      String userId,
      ) async {
    final snapshot = await _favorites(userId)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs
        .map(
          (document) =>
          FavoriteModel.fromFirestore(document),
    )
        .toList(growable: false);
  }

  // Listen to real-time favorite changes.
  Stream<List<FavoriteModel>> watchFavorites(
      String userId,
      ) {
    return _favorites(userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
          .map(
            (document) =>
            FavoriteModel.fromFirestore(document),
      )
          .toList(growable: false),
    );
  }

  // Check whether a restaurant is already saved.
  Future<bool> isFavorite({
    required String userId,
    required String restaurantId,
  }) async {
    final snapshot = await _favoriteDocument(
      userId,
      restaurantId,
    ).get();

    return snapshot.exists;
  }

  // Listen to the favorite status of a restaurant.
  Stream<bool> watchIsFavorite({
    required String userId,
    required String restaurantId,
  }) {
    return _favoriteDocument(
      userId,
      restaurantId,
    ).snapshots().map(
          (snapshot) => snapshot.exists,
    );
  }
}