import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/delivery_method_model.dart';

class DeliveryMethodService {
  final FirebaseFirestore _firestore;

  DeliveryMethodService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  // Validate the selected restaurant ID.
  String _validateRestaurantId(String restaurantId) {
    final id = restaurantId.trim();

    if (id.isEmpty || id.contains('/') || id == '.' || id == '..') {
      throw ArgumentError('A valid restaurant ID is required.');
    }

    return id;
  }

  // Get the delivery methods collection of a restaurant.
  CollectionReference<Map<String, dynamic>> _deliveryMethods(
    String restaurantId,
  ) {
    final id = _validateRestaurantId(restaurantId);

    return _firestore
        .collection('restaurants')
        .doc(id)
        .collection('deliveryMethods');
  }

  // Observe available delivery methods in real time.
  Stream<List<DeliveryMethodModel>> watchAvailableDeliveryMethods(
    String restaurantId,
  ) {
    final id = _validateRestaurantId(restaurantId);

    return _deliveryMethods(
      id,
    ).where('isAvailable', isEqualTo: true).snapshots().map((snapshot) {
      final deliveryMethods = snapshot.docs
          .map((document) => DeliveryMethodModel.fromFirestore(document, id))
          .where((method) => method.isAvailable)
          .toList();

      // Sort delivery methods alphabetically.
      deliveryMethods.sort((first, second) {
        final comparison = first.name.toLowerCase().compareTo(
          second.name.toLowerCase(),
        );

        if (comparison != 0) {
          return comparison;
        }

        return first.id.compareTo(second.id);
      });

      return List<DeliveryMethodModel>.unmodifiable(deliveryMethods);
    });
  }
}
