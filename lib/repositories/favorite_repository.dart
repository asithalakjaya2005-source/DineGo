import 'package:firebase_auth/firebase_auth.dart';

import '../models/favorite_model.dart';
import '../services/favorite_service.dart';

class FavoriteRepository {
  final FavoriteService _favoriteService;
  final FirebaseAuth _auth;

  FavoriteRepository({
    FavoriteService? favoriteService,
    FirebaseAuth? auth,
  })  : _favoriteService =
      favoriteService ?? FavoriteService(),
        _auth = auth ?? FirebaseAuth.instance;

  // Return the currently signed-in customer.
  User? get currentUser => _auth.currentUser;

  // Return the current customer's UID.
  String? get currentUserId => currentUser?.uid;

  // Check whether the customer can access favorites.
  bool get canAccessFavorites {
    final user = currentUser;

    return user != null && user.emailVerified;
  }

  // Require a signed-in and email-verified customer.
  String _requireVerifiedUser() {
    final user = currentUser;

    if (user == null) {
      throw StateError(
        'Please log in to access your favorites.',
      );
    }

    if (!user.emailVerified) {
      throw StateError(
        'Please verify your email to access favorites.',
      );
    }

    return user.uid;
  }

  // Ensure the customer session has not changed.
  void _ensureSameUser(String userId) {
    final user = currentUser;

    if (user == null ||
        user.uid != userId ||
        !user.emailVerified) {
      throw StateError(
        'Your session has changed. Please try again.',
      );
    }
  }

  // Validate the restaurant document ID.
  void _validateRestaurantId(String restaurantId) {
    if (!FavoriteModel.isValidRestaurantId(
      restaurantId,
    )) {
      throw ArgumentError('Invalid restaurant ID.');
    }
  }

  // Add a restaurant to the current customer's favorites.
  Future<void> addFavorite(
      String restaurantId,
      ) async {
    final userId = _requireVerifiedUser();

    _validateRestaurantId(restaurantId);

    await _favoriteService.addFavorite(
      userId: userId,
      restaurantId: restaurantId,
    );

    _ensureSameUser(userId);
  }

  // Remove a restaurant from the customer's favorites.
  Future<void> removeFavorite(
      String restaurantId,
      ) async {
    final userId = _requireVerifiedUser();

    _validateRestaurantId(restaurantId);

    await _favoriteService.removeFavorite(
      userId: userId,
      restaurantId: restaurantId,
    );

    _ensureSameUser(userId);
  }

  // Retrieve all favorites of the current customer.
  Future<List<FavoriteModel>> getFavorites() async {
    final userId = _requireVerifiedUser();

    final favorites =
    await _favoriteService.getFavorites(userId);

    _ensureSameUser(userId);

    return favorites;
  }

  // Listen to real-time favorite updates.
  Stream<List<FavoriteModel>> watchFavorites() {
    final userId = _requireVerifiedUser();

    return _favoriteService
        .watchFavorites(userId)
        .map((favorites) {
      _ensureSameUser(userId);

      return favorites;
    });
  }

  // Check whether a restaurant is already saved.
  Future<bool> isFavorite(
      String restaurantId,
      ) async {
    final userId = _requireVerifiedUser();

    _validateRestaurantId(restaurantId);

    final result = await _favoriteService.isFavorite(
      userId: userId,
      restaurantId: restaurantId,
    );

    _ensureSameUser(userId);

    return result;
  }

  // Listen to changes in a restaurant's favorite status.
  Stream<bool> watchIsFavorite(
      String restaurantId,
      ) {
    final userId = _requireVerifiedUser();

    _validateRestaurantId(restaurantId);

    return _favoriteService
        .watchIsFavorite(
      userId: userId,
      restaurantId: restaurantId,
    )
        .map((isFavorite) {
      _ensureSameUser(userId);

      return isFavorite;
    });
  }
}