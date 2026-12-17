import '../models/menu_item_model.dart';
import '../services/admin_menu_service.dart';

class AdminMenuRepository {
  final AdminMenuService _service;

  AdminMenuRepository({AdminMenuService? service})
    : _service = service ?? AdminMenuService();

  // Validate restaurant and menu item document IDs.
  void _validateId(String value, String fieldName) {
    final id = value.trim();

    if (id.isEmpty || id.contains('/') || id == '.' || id == '..') {
      throw ArgumentError('A valid $fieldName is required.');
    }
  }

  // Validate the food item name.
  void _validateName(String value) {
    final name = value.trim();

    if (name.length < 2 || name.length > 100) {
      throw ArgumentError(
        'Food item name must contain '
        'between 2 and 100 characters.',
      );
    }
  }

  // Validate the food item description.
  void _validateDescription(String value) {
    final description = value.trim();

    if (description.isEmpty || description.length > 500) {
      throw ArgumentError(
        'Description must contain '
        'between 1 and 500 characters.',
      );
    }
  }

  // Validate the food item category.
  void _validateCategory(String value) {
    final category = value.trim();

    if (category.isEmpty || category.length > 50) {
      throw ArgumentError(
        'Category must contain '
        'between 1 and 50 characters.',
      );
    }
  }

  // Validate food item prices in LKR.
  void _validatePrice(double price) {
    if (!price.isFinite || price <= 0 || price > 1000000) {
      throw ArgumentError(
        'Price must be greater than zero '
        'and must not exceed LKR 1,000,000.',
      );
    }

    // Prices must contain a maximum of two decimal places.
    final scaledPrice = price * 100;

    if ((scaledPrice - scaledPrice.round()).abs() > 0.000001) {
      throw ArgumentError(
        'Price must contain a maximum '
        'of two decimal places.',
      );
    }

    if (scaledPrice.round() == 0) {
      throw ArgumentError('Price must be at least LKR 0.01.');
    }
  }

  // Validate the optional image URL.
  void _validateImageUrl(String value) {
    final imageUrl = value.trim();

    // An image is optional.
    if (imageUrl.isEmpty) {
      return;
    }

    if (imageUrl.length > 2048) {
      throw ArgumentError(
        'Image URL must not exceed '
        '2048 characters.',
      );
    }

    final uri = Uri.tryParse(imageUrl);

    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        RegExp(r'\s').hasMatch(imageUrl)) {
      throw ArgumentError('Please enter a valid image URL.');
    }
  }

  // Validate all editable food item information.
  void _validateMenuItem(MenuItemModel menuItem) {
    _validateId(menuItem.restaurantId, 'restaurant ID');

    _validateName(menuItem.name);

    _validateDescription(menuItem.description);

    _validateCategory(menuItem.category);

    _validatePrice(menuItem.price);

    _validateImageUrl(menuItem.imageUrl);
  }

  // Monitor all food items of the selected restaurant.
  Stream<List<MenuItemModel>> watchMenuItems(String restaurantId) {
    _validateId(restaurantId, 'restaurant ID');

    return _service.watchMenuItems(restaurantId);
  }

  // Retrieve a specific food item.
  Future<MenuItemModel?> getMenuItemById({
    required String restaurantId,
    required String menuItemId,
  }) async {
    _validateId(restaurantId, 'restaurant ID');

    _validateId(menuItemId, 'menu item ID');

    return _service.getMenuItemById(
      restaurantId: restaurantId,
      menuItemId: menuItemId,
    );
  }

  // Create a food item after validation.
  Future<String> createMenuItem(MenuItemModel menuItem) async {
    _validateMenuItem(menuItem);

    return _service.createMenuItem(menuItem);
  }

  // Update an existing food item.
  Future<void> updateMenuItem(MenuItemModel menuItem) async {
    _validateId(menuItem.id, 'menu item ID');

    _validateMenuItem(menuItem);

    await _service.updateMenuItem(menuItem);
  }

  // Update only the food item price.
  Future<void> updateMenuItemPrice({
    required String restaurantId,
    required String menuItemId,
    required double price,
  }) async {
    _validateId(restaurantId, 'restaurant ID');

    _validateId(menuItemId, 'menu item ID');

    _validatePrice(price);

    await _service.updateMenuItemPrice(
      restaurantId: restaurantId,
      menuItemId: menuItemId,
      price: price,
    );
  }

  // Update food item availability.
  Future<void> setMenuItemAvailability({
    required String restaurantId,
    required String menuItemId,
    required bool isAvailable,
  }) async {
    _validateId(restaurantId, 'restaurant ID');

    _validateId(menuItemId, 'menu item ID');

    await _service.setMenuItemAvailability(
      restaurantId: restaurantId,
      menuItemId: menuItemId,
      isAvailable: isAvailable,
    );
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
