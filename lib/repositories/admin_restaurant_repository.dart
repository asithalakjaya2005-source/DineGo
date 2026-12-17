import '../models/restaurant_model.dart';
import '../services/admin_restaurant_service.dart';

class AdminRestaurantRepository {
  final AdminRestaurantService _service;

  AdminRestaurantRepository({AdminRestaurantService? service})
    : _service = service ?? AdminRestaurantService();

  // Monitor all active and inactive restaurants
  Stream<List<RestaurantModel>> watchRestaurants() {
    return _service.watchRestaurants();
  }

  // Retrieve a restaurant using its document ID
  Future<RestaurantModel?> getRestaurantById(String restaurantId) {
    return _service.getRestaurantById(restaurantId);
  }

  // Validate the restaurant document ID
  String _validateRestaurantId(String restaurantId) {
    final id = restaurantId.trim();

    if (id.isEmpty) {
      throw ArgumentError('Restaurant ID is required.');
    }

    if (id.contains('/') || id == '.' || id == '..') {
      throw ArgumentError('A valid restaurant ID is required.');
    }

    return id;
  }

  // Validate required and optional restaurant information
  void _validateRestaurant(RestaurantModel restaurant) {
    final name = restaurant.name.trim();
    final description = restaurant.description.trim();
    final category = restaurant.category.trim();
    final address = restaurant.address.trim();

    // Validate restaurant name
    if (name.length < 2 || name.length > 100) {
      throw ArgumentError(
        'Restaurant name must contain '
        'between 2 and 100 characters.',
      );
    }

    // Validate restaurant description
    if (description.isEmpty || description.length > 1000) {
      throw ArgumentError(
        'Description must contain '
        'between 1 and 1000 characters.',
      );
    }

    // Validate restaurant category
    if (category.isEmpty || category.length > 50) {
      throw ArgumentError(
        'Category must contain '
        'between 1 and 50 characters.',
      );
    }

    // Validate restaurant address
    if (address.isEmpty || address.length > 250) {
      throw ArgumentError(
        'Address must contain '
        'between 1 and 250 characters.',
      );
    }

    // Validate geographical coordinates
    if (!restaurant.hasValidLocation) {
      throw ArgumentError(
        'Please enter valid latitude '
        'and longitude values.',
      );
    }

    // Validate the optional restaurant image URL
    if (restaurant.imageUrl.trim().isNotEmpty &&
        !_isValidWebUrl(restaurant.imageUrl)) {
      throw ArgumentError('Please enter a valid image URL.');
    }

    // Validate the optional phone number
    if (restaurant.phoneNumber.trim().isNotEmpty &&
        !restaurant.hasPhoneNumber) {
      throw ArgumentError('Please enter a valid phone number.');
    }

    // Validate the optional WhatsApp number
    if (restaurant.whatsappNumber.trim().isNotEmpty &&
        !restaurant.hasWhatsappNumber) {
      throw ArgumentError('Please enter a valid WhatsApp number.');
    }

    // Validate the optional email address
    if (restaurant.email.trim().isNotEmpty && !restaurant.hasEmail) {
      throw ArgumentError('Please enter a valid email address.');
    }

    // Validate the optional website URL
    if (restaurant.websiteUrl.trim().isNotEmpty && !restaurant.hasWebsite) {
      throw ArgumentError('Please enter a valid website URL.');
    }
  }

  // Validate HTTP and HTTPS URLs
  bool _isValidWebUrl(String value) {
    final uri = Uri.tryParse(value.trim());

    if (uri == null) {
      return false;
    }

    return (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.hasAuthority &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty;
  }

  // Validate opening and closing time values
  void _validateOpeningHourValues({
    required String openingTime,
    required String closingTime,
    bool allowEmpty = false,
  }) {
    final opening = openingTime.trim();
    final closing = closingTime.trim();

    // Allow empty opening hours when creating a restaurant
    if (allowEmpty && opening.isEmpty && closing.isEmpty) {
      return;
    }

    // Validate 24-hour time format
    final timePattern = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$');

    final validOpeningTime = timePattern.hasMatch(opening);

    final validClosingTime = timePattern.hasMatch(closing);

    // Both times must be valid and different
    if (!validOpeningTime || !validClosingTime || opening == closing) {
      throw ArgumentError(
        'Please enter valid and different opening '
        'and closing times in HH:mm format.',
      );
    }
  }

  // Validate optional restaurant opening hours
  void _validateOpeningHours(RestaurantModel restaurant) {
    _validateOpeningHourValues(
      openingTime: restaurant.openingTime,
      closingTime: restaurant.closingTime,
      allowEmpty: true,
    );
  }

  // Create a new restaurant after validation
  Future<String> createRestaurant(RestaurantModel restaurant) async {
    _validateRestaurant(restaurant);

    _validateOpeningHours(restaurant);

    return await _service.createRestaurant(restaurant);
  }

  // Update restaurant details after validation
  Future<void> updateRestaurant(RestaurantModel restaurant) async {
    if (restaurant.id.trim().isEmpty) {
      throw ArgumentError('Restaurant ID is required.');
    }

    _validateRestaurant(restaurant);

    await _service.updateRestaurant(restaurant);
  }

  // Update the restaurant activation status
  Future<void> setRestaurantActive({
    required String restaurantId,
    required bool isActive,
  }) async {
    if (restaurantId.trim().isEmpty) {
      throw ArgumentError('Restaurant ID is required.');
    }

    await _service.setRestaurantActive(
      restaurantId: restaurantId,
      isActive: isActive,
    );
  }

  // Deactivate a restaurant
  Future<void> deactivateRestaurant(String restaurantId) async {
    await setRestaurantActive(restaurantId: restaurantId, isActive: false);
  }

  // Reactivate a restaurant
  Future<void> reactivateRestaurant(String restaurantId) async {
    await setRestaurantActive(restaurantId: restaurantId, isActive: true);
  }

  // Update restaurant opening hours after validation
  Future<void> updateOpeningHours({
    required String restaurantId,
    required String openingTime,
    required String closingTime,
  }) async {
    final id = _validateRestaurantId(restaurantId);

    final opening = openingTime.trim();
    final closing = closingTime.trim();

    _validateOpeningHourValues(openingTime: opening, closingTime: closing);

    await _service.updateOpeningHours(
      restaurantId: id,
      openingTime: opening,
      closingTime: closing,
    );
  }

  // Clear restaurant opening hours
  Future<void> clearOpeningHours(String restaurantId) async {
    final id = _validateRestaurantId(restaurantId);

    await _service.clearOpeningHours(id);
  }
}
