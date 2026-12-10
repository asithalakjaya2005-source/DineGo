import 'package:cloud_firestore/cloud_firestore.dart';

class RestaurantModel {
  final String id;
  final String name;
  final String description;
  final String category;
  final String address;
  final double latitude;
  final double longitude;
  final double rating;
  final int reviewCount;
  final String imageUrl;
  final bool isActive;

  const RestaurantModel({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.rating,
    required this.reviewCount,
    required this.imageUrl,
    required this.isActive,
  });

  // Convert a Firestore document into a restaurant object
  factory RestaurantModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    if (data == null) {
      throw StateError(
        'Restaurant document does not exist.',
      );
    }

    return RestaurantModel.fromMap(
      document.id,
      data,
    );
  }

  // Convert restaurant data into a model
  factory RestaurantModel.fromMap(
      String id,
      Map<String, dynamic> data,
      ) {
    return RestaurantModel(
      id: id,
      name: data['name'] as String,
      description: data['description'] as String,
      category: data['category'] as String,
      address: data['address'] as String,
      latitude: (data['latitude'] as num).toDouble(),
      longitude: (data['longitude'] as num).toDouble(),
      rating: (data['rating'] as num).toDouble(),
      reviewCount: data['reviewCount'] as int,
      imageUrl: data['imageUrl'] as String,
      isActive: data['isActive'] as bool,
    );
  }

  // Check restaurant image availability
  bool get hasImage => imageUrl.trim().isNotEmpty;

  // Check restaurant review availability
  bool get hasReviews => reviewCount > 0;

  // Format restaurant rating
  String get formattedRating =>
      hasReviews ? rating.toStringAsFixed(1) : 'New';
}