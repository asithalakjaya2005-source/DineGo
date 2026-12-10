import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_constants.dart';
import '../models/restaurant_model.dart';

class RestaurantService {
  final FirebaseFirestore _firestore;

  RestaurantService({
    FirebaseFirestore? firestore,
  }) : _firestore =
      firestore ?? FirebaseFirestore.instance;

  // Get the restaurants collection
  CollectionReference<Map<String, dynamic>>
  get _restaurantsCollection =>
      _firestore.collection(
        AppConstants.restaurantsCollection,
      );

  // Query active restaurants
  Query<Map<String, dynamic>> get _activeRestaurants =>
      _restaurantsCollection.where(
        'isActive',
        isEqualTo: true,
      );

  // Retrieve all active restaurants
  Future<List<RestaurantModel>>
  getRestaurants() async {
    final snapshot = await _activeRestaurants.get();

    return snapshot.docs
        .map(
          (document) =>
          RestaurantModel.fromFirestore(document),
    )
        .toList();
  }

  // Monitor restaurant data in real time
  Stream<List<RestaurantModel>> watchRestaurants() {
    return _activeRestaurants.snapshots().map(
          (snapshot) {
        return snapshot.docs
            .map(
              (document) =>
              RestaurantModel.fromFirestore(document),
        )
            .toList();
      },
    );
  }

  // Retrieve a restaurant using its document ID
  Future<RestaurantModel?> getRestaurantById(
      String restaurantId,
      ) async {
    final id = restaurantId.trim();

    if (id.isEmpty) {
      throw ArgumentError(
        'Restaurant ID is required.',
      );
    }

    final document =
    await _restaurantsCollection.doc(id).get();

    if (!document.exists) {
      return null;
    }

    final restaurant =
    RestaurantModel.fromFirestore(document);

    return restaurant.isActive ? restaurant : null;
  }

  // Monitor an individual restaurant
  Stream<RestaurantModel?> watchRestaurantById(
      String restaurantId,
      ) {
    final id = restaurantId.trim();

    if (id.isEmpty) {
      throw ArgumentError(
        'Restaurant ID is required.',
      );
    }

    return _restaurantsCollection
        .doc(id)
        .snapshots()
        .map((document) {
      if (!document.exists) {
        return null;
      }

      final restaurant =
      RestaurantModel.fromFirestore(document);

      return restaurant.isActive ? restaurant : null;
    });
  }
}