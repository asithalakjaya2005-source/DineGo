import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/restaurant_model.dart';

class AdminRestaurantService {
  final FirebaseFirestore _firestore;

  AdminRestaurantService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  // Reference to the restaurants collection
  CollectionReference<Map<String, dynamic>> get _restaurants =>
      _firestore.collection('restaurants');

  // Validate the restaurant document ID
  String _validateRestaurantId(String restaurantId) {
    final id = restaurantId.trim();

    if (id.isEmpty || id.contains('/') || id == '.' || id == '..') {
      throw ArgumentError('A valid restaurant ID is required.');
    }

    return id;
  }

  // Monitor all restaurants, including inactive restaurants
  Stream<List<RestaurantModel>> watchRestaurants() {
    return _restaurants.snapshots().map((snapshot) {
      final restaurants = snapshot.docs
          .map(RestaurantModel.fromFirestore)
          .toList();

      // Sort restaurants alphabetically
      restaurants.sort((first, second) {
        final result = first.name.toLowerCase().compareTo(
          second.name.toLowerCase(),
        );

        if (result == 0) {
          return first.id.compareTo(second.id);
        }

        return result;
      });

      return restaurants;
    });
  }

  // Retrieve a restaurant using its document ID
  Future<RestaurantModel?> getRestaurantById(String restaurantId) async {
    final id = _validateRestaurantId(restaurantId);

    final document = await _restaurants.doc(id).get();

    if (!document.exists) {
      return null;
    }

    return RestaurantModel.fromFirestore(document);
  }

  // Create a new restaurant with an automatic document ID
  Future<String> createRestaurant(RestaurantModel restaurant) async {
    final document = await _restaurants.add(restaurant.toCreateMap());

    return document.id;
  }

  // Update editable restaurant information
  Future<void> updateRestaurant(RestaurantModel restaurant) async {
    final id = _validateRestaurantId(restaurant.id);

    await _restaurants.doc(id).update(restaurant.toUpdateMap());
  }

  // Update restaurant activation status
  Future<void> setRestaurantActive({
    required String restaurantId,
    required bool isActive,
  }) async {
    final id = _validateRestaurantId(restaurantId);

    await _restaurants.doc(id).update({'isActive': isActive});
  }

  // Deactivate a restaurant without deleting its data
  Future<void> deactivateRestaurant(String restaurantId) async {
    await setRestaurantActive(restaurantId: restaurantId, isActive: false);
  }

  // Reactivate an existing restaurant
  Future<void> reactivateRestaurant(String restaurantId) async {
    await setRestaurantActive(restaurantId: restaurantId, isActive: true);
  }

  // Update the opening and closing times of a restaurant
  Future<void> updateOpeningHours({
    required String restaurantId,
    required String openingTime,
    required String closingTime,
  }) async {
    final id = _validateRestaurantId(restaurantId);

    await _restaurants.doc(id).update({
      'openingTime': openingTime.trim(),
      'closingTime': closingTime.trim(),
    });
  }

  // Clear restaurant opening hours
  Future<void> clearOpeningHours(String restaurantId) async {
    await updateOpeningHours(
      restaurantId: restaurantId,
      openingTime: '',
      closingTime: '',
    );
  }
}
