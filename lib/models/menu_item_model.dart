import 'package:cloud_firestore/cloud_firestore.dart';

class MenuItemModel {
  final String id;
  final String restaurantId;
  final String name;
  final String description;
  final String category;
  final double price;
  final String imageUrl;
  final bool isAvailable;

  const MenuItemModel({
    required this.id,
    required this.restaurantId,
    required this.name,
    required this.description,
    required this.category,
    required this.price,
    required this.imageUrl,
    required this.isAvailable,
  });

  // Read menu item data from Firestore
  factory MenuItemModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
    String restaurantId,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError('Menu item does not exist.');
    }

    return MenuItemModel.fromMap(document.id, restaurantId, data);
  }

  factory MenuItemModel.fromMap(
    String id,
    String restaurantId,
    Map<String, dynamic> data,
  ) {
    return MenuItemModel(
      id: id,
      restaurantId: restaurantId,
      name: _readString(data['name']),
      description: _readString(data['description']),
      category: _readString(data['category']),
      price: data['price'] is num ? (data['price'] as num).toDouble() : -1,
      imageUrl: _readString(data['imageUrl']),
      isAvailable: data['isAvailable'] == true,
    );
  }

  static String _readString(dynamic value) {
    return value is String ? value.trim() : '';
  }

  // Convert menu item into Firestore data
  Map<String, dynamic> toMap() {
    return {
      'name': name.trim(),
      'description': description.trim(),
      'category': category.trim(),
      'price': price,
      'imageUrl': imageUrl.trim(),
      'isAvailable': isAvailable,
    };
  }

  bool get hasImage {
    final uri = Uri.tryParse(imageUrl.trim());

    return uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty;
  }

  bool get hasValidPrice => price.isFinite && price >= 0;

  bool get isValid =>
      id.trim().isNotEmpty &&
      restaurantId.trim().isNotEmpty &&
      name.trim().isNotEmpty &&
      category.trim().isNotEmpty &&
      hasValidPrice;

  String get formattedPrice {
    if (!hasValidPrice) {
      return 'Price unavailable';
    }

    return 'LKR ${price.toStringAsFixed(2)}';
  }

  String get availabilityText => isAvailable ? 'Available' : 'Unavailable';

  // Search food items by name, category or description
  bool matchesSearch(String query) {
    final keyword = query.trim().toLowerCase();

    if (keyword.isEmpty) {
      return true;
    }

    return name.toLowerCase().contains(keyword) ||
        category.toLowerCase().contains(keyword) ||
        description.toLowerCase().contains(keyword);
  }
}
