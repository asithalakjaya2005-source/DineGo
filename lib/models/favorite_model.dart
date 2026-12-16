import 'package:cloud_firestore/cloud_firestore.dart';

class FavoriteModel {
  final String id;
  final String restaurantId;
  final DateTime? createdAt;

  const FavoriteModel({
    required this.id,
    required this.restaurantId,
    this.createdAt,
  });

  // Convert a Firestore document into a favorite object.
  factory FavoriteModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    if (data == null) {
      throw const FormatException('Favorite data not found.');
    }

    return FavoriteModel.fromMap(document.id, data);
  }

  // Convert map data into a favorite object.
  factory FavoriteModel.fromMap(
      String id,
      Map<String, dynamic> data,
      ) {
    final restaurantId = data['restaurantId'];
    final timestamp = data['createdAt'];

    if (restaurantId is! String ||
        !isValidRestaurantId(restaurantId) ||
        id != restaurantId) {
      throw const FormatException('Invalid favorite data.');
    }

    DateTime? createdAt;

    if (timestamp is Timestamp) {
      createdAt = timestamp.toDate();
    } else if (timestamp is DateTime) {
      createdAt = timestamp;
    } else if (timestamp != null) {
      throw const FormatException('Invalid favorite timestamp.');
    }

    return FavoriteModel(
      id: id,
      restaurantId: restaurantId,
      createdAt: createdAt,
    );
  }

  // Convert favorite data into a Firestore document.
  Map<String, dynamic> toCreateMap() {
    if (!isValid) {
      throw const FormatException('Invalid favorite data.');
    }

    return {
      'restaurantId': restaurantId,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  // Validate the restaurant document ID.
  static bool isValidRestaurantId(String value) {
    return value.trim().isNotEmpty &&
        value == value.trim() &&
        !value.contains('/') &&
        value != '.' &&
        value != '..';
  }

  // Check whether the favorite object contains valid data.
  bool get isValid {
    return isValidRestaurantId(restaurantId) &&
        id == restaurantId;
  }

  // Check whether this favorite belongs to a restaurant.
  bool matchesRestaurant(String restaurantId) {
    return this.restaurantId == restaurantId;
  }
}