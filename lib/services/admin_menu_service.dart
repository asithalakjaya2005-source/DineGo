import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/menu_item_model.dart';

class AdminMenuService {
  final FirebaseFirestore _firestore;

  AdminMenuService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  // Validate Firebase document IDs.
  String _validateDocumentId(String value, String fieldName) {
    final id = value.trim();

    if (id.isEmpty || id.contains('/') || id == '.' || id == '..') {
      throw ArgumentError('A valid $fieldName is required.');
    }

    return id;
  }

  // Access the menu collection of a selected restaurant.
  CollectionReference<Map<String, dynamic>> _menuItems(String restaurantId) {
    final id = _validateDocumentId(restaurantId, 'restaurant ID');

    return _firestore.collection('restaurants').doc(id).collection('menuItems');
  }

  // Monitor all available and unavailable food items.
  Stream<List<MenuItemModel>> watchMenuItems(String restaurantId) {
    final id = _validateDocumentId(restaurantId, 'restaurant ID');

    return _menuItems(id).snapshots().map((snapshot) {
      final menuItems = snapshot.docs.map((document) {
        return MenuItemModel.fromFirestore(document, id);
      }).toList();

      // Sort food items alphabetically by name.
      menuItems.sort((first, second) {
        final result = first.name.toLowerCase().compareTo(
          second.name.toLowerCase(),
        );

        if (result == 0) {
          return first.id.compareTo(second.id);
        }

        return result;
      });

      return menuItems;
    });
  }

  // Retrieve a food item using its document ID.
  Future<MenuItemModel?> getMenuItemById({
    required String restaurantId,
    required String menuItemId,
  }) async {
    final id = _validateDocumentId(restaurantId, 'restaurant ID');

    final itemId = _validateDocumentId(menuItemId, 'menu item ID');

    final document = await _menuItems(id).doc(itemId).get();

    if (!document.exists) {
      return null;
    }

    return MenuItemModel.fromFirestore(document, id);
  }

  // Prepare food item information for Firebase.
  Map<String, dynamic> _buildMenuItemData(MenuItemModel menuItem) {
    return {
      'name': menuItem.name.trim(),
      'description': menuItem.description.trim(),
      'category': menuItem.category.trim(),
      'price': menuItem.price,
      'imageUrl': menuItem.imageUrl.trim(),
      'isAvailable': menuItem.isAvailable,
    };
  }

  // Create a new food item with an automatic document ID.
  Future<String> createMenuItem(MenuItemModel menuItem) async {
    final document = await _menuItems(menuItem.restaurantId)
        .add(_buildMenuItemData(menuItem));

    return document.id;
  }

  // Update existing food item information.
  Future<void> updateMenuItem(MenuItemModel menuItem) async {
    final itemId = _validateDocumentId(menuItem.id, 'menu item ID');

    final data = _buildMenuItemData(menuItem);

    // Availability is managed separately.
    data.remove('isAvailable');

    await _menuItems(menuItem.restaurantId).doc(itemId).update(data);
  }

  // Update only the price of a food item.
  Future<void> updateMenuItemPrice({
    required String restaurantId,
    required String menuItemId,
    required double price,
  }) async {
    final itemId = _validateDocumentId(menuItemId, 'menu item ID');

    await _menuItems(restaurantId).doc(itemId).update({'price': price});
  }

  // Update only the availability of a food item.
  Future<void> setMenuItemAvailability({
    required String restaurantId,
    required String menuItemId,
    required bool isAvailable,
  }) async {
    final itemId = _validateDocumentId(menuItemId, 'menu item ID');

    await _menuItems(restaurantId)
        .doc(itemId)
        .update({'isAvailable': isAvailable});
  }

  // Mark a food item as unavailable.
  Future<void> markAsUnavailable({
    required String restaurantId,
    required String menuItemId,
  }) async {
    await setMenuItemAvailability(
      restaurantId: restaurantId,
      menuItemId: menuItemId,
      isAvailable: false,
    );
  }

  // Mark a food item as available.
  Future<void> markAsAvailable({
    required String restaurantId,
    required String menuItemId,
  }) async {
    await setMenuItemAvailability(
      restaurantId: restaurantId,
      menuItemId: menuItemId,
      isAvailable: true,
    );
  }
}
