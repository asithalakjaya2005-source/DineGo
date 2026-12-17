import '../models/delivery_method_model.dart';
import '../services/delivery_method_service.dart';

class DeliveryMethodRepository {
  final DeliveryMethodService _service;

  DeliveryMethodRepository({DeliveryMethodService? service})
    : _service = service ?? DeliveryMethodService();

  // Validate and normalize the selected restaurant ID.
  String _validateRestaurantId(String restaurantId) {
    final id = restaurantId.trim();

    if (id.isEmpty || id.contains('/') || id == '.' || id == '..') {
      throw ArgumentError('A valid restaurant ID is required.');
    }

    return id;
  }

  // Observe available delivery methods for a restaurant.
  Stream<List<DeliveryMethodModel>> watchAvailableDeliveryMethods(
    String restaurantId,
  ) {
    final id = _validateRestaurantId(restaurantId);

    return _service.watchAvailableDeliveryMethods(id).map((methods) {
      // Keep only valid and available delivery methods
      // belonging to the selected restaurant.
      final availableMethods = methods
          .where(
            (method) =>
                method.restaurantId == id &&
                method.isAvailable &&
                method.hasValidDetails,
          )
          .toList();

      // Sort delivery methods alphabetically.
      availableMethods.sort((first, second) {
        final comparison = first.name.toLowerCase().compareTo(
          second.name.toLowerCase(),
        );

        if (comparison != 0) {
          return comparison;
        }

        return first.id.compareTo(second.id);
      });

      // Prevent modification of the returned collection.
      return List<DeliveryMethodModel>.unmodifiable(availableMethods);
    });
  }
}
