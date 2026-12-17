import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/menu_item_model.dart';

class MenuService {
  final FirebaseFirestore _firestore;

  MenuService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  // Get the menu collection of a restaurant
  CollectionReference<Map<String, dynamic>> _menuCollection(
    String restaurantId,
  ) {
    final id = restaurantId.trim();

    if (id.isEmpty || id.contains('/') || id == '.' || id == '..') {
      throw ArgumentError('Invalid restaurant ID.');
    }

    return _firestore.collection('restaurants').doc(id).collection('menuItems');
  }

  // Listen to real-time menu updates
  Stream<List<MenuItemModel>> watchMenuItems(String restaurantId) {
    return _menuCollection(restaurantId).snapshots().map((snapshot) {
      final items = snapshot.docs
          .map(
            (document) =>
                MenuItemModel.fromFirestore(document, restaurantId.trim()),
          )
          .where((item) => item.isValid)
          .toList();

      items.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );

      return items;
    });
  }
}
