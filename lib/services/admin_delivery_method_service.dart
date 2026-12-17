import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/delivery_method_model.dart';

class AdminDeliveryMethodService {
  final FirebaseFirestore _firestore;

  AdminDeliveryMethodService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  // Validate a Firestore document ID.
  String _validateDocumentId(String value, String fieldName) {
    final id = value.trim();

    if (id.isEmpty || id.contains('/') || id == '.' || id == '..') {
      throw ArgumentError('A valid $fieldName is required.');
    }

    return id;
  }

  // Get the delivery methods collection of a selected restaurant.
  CollectionReference<Map<String, dynamic>> _deliveryMethods(
    String restaurantId,
  ) {
    final id = _validateDocumentId(restaurantId, 'restaurant ID');

    return _firestore
        .collection('restaurants')
        .doc(id)
        .collection('deliveryMethods');
  }

  // Get real-time delivery method updates for a restaurant.
  Stream<List<DeliveryMethodModel>> watchDeliveryMethods(String restaurantId) {
    final id = _validateDocumentId(restaurantId, 'restaurant ID');

    return _deliveryMethods(id).snapshots().map((snapshot) {
      final deliveryMethods = snapshot.docs.map((document) {
        return DeliveryMethodModel.fromFirestore(document, id);
      }).toList();

      // Sort delivery methods alphabetically.
      deliveryMethods.sort((first, second) {
        final nameComparison = first.name.toLowerCase().compareTo(
          second.name.toLowerCase(),
        );

        if (nameComparison != 0) {
          return nameComparison;
        }

        return first.id.compareTo(second.id);
      });

      return deliveryMethods;
    });
  }

  // Get a specific delivery method using its document ID.
  Future<DeliveryMethodModel?> getDeliveryMethodById({
    required String restaurantId,
    required String deliveryMethodId,
  }) async {
    final validRestaurantId = _validateDocumentId(
      restaurantId,
      'restaurant ID',
    );

    final validDeliveryMethodId = _validateDocumentId(
      deliveryMethodId,
      'delivery method ID',
    );

    final document = await _deliveryMethods(validRestaurantId)
        .doc(validDeliveryMethodId)
        .get();

    if (!document.exists) {
      return null;
    }

    return DeliveryMethodModel.fromFirestore(document, validRestaurantId);
  }

  // Create a new delivery method.
  Future<String> createDeliveryMethod(
    DeliveryMethodModel deliveryMethod,
  ) async {
    final restaurantId = _validateDocumentId(
      deliveryMethod.restaurantId,
      'restaurant ID',
    );

    final document = await _deliveryMethods(restaurantId)
        .add(deliveryMethod.toCreateMap());

    return document.id;
  }

  // Update existing delivery method details.
  Future<void> updateDeliveryMethod(DeliveryMethodModel deliveryMethod) async {
    final restaurantId = _validateDocumentId(
      deliveryMethod.restaurantId,
      'restaurant ID',
    );

    final deliveryMethodId = _validateDocumentId(
      deliveryMethod.id,
      'delivery method ID',
    );

    await _deliveryMethods(restaurantId)
        .doc(deliveryMethodId)
        .update(deliveryMethod.toUpdateMap());
  }

  // Update only the delivery fee.
  Future<void> updateDeliveryFee({
    required String restaurantId,
    required String deliveryMethodId,
    required double deliveryFee,
  }) async {
    final validRestaurantId = _validateDocumentId(
      restaurantId,
      'restaurant ID',
    );

    final validDeliveryMethodId = _validateDocumentId(
      deliveryMethodId,
      'delivery method ID',
    );

    await _deliveryMethods(validRestaurantId)
        .doc(validDeliveryMethodId)
        .update({'deliveryFee': deliveryFee});
  }

  // Update only the delivery method availability.
  Future<void> setDeliveryMethodAvailability({
    required String restaurantId,
    required String deliveryMethodId,
    required bool isAvailable,
  }) async {
    final validRestaurantId = _validateDocumentId(
      restaurantId,
      'restaurant ID',
    );

    final validDeliveryMethodId = _validateDocumentId(
      deliveryMethodId,
      'delivery method ID',
    );

    await _deliveryMethods(validRestaurantId)
        .doc(validDeliveryMethodId)
        .update({'isAvailable': isAvailable});
  }

  // Enable a delivery method.
  Future<void> enableDeliveryMethod({
    required String restaurantId,
    required String deliveryMethodId,
  }) async {
    await setDeliveryMethodAvailability(
      restaurantId: restaurantId,
      deliveryMethodId: deliveryMethodId,
      isAvailable: true,
    );
  }

  // Disable a delivery method without deleting its data.
  Future<void> disableDeliveryMethod({
    required String restaurantId,
    required String deliveryMethodId,
  }) async {
    await setDeliveryMethodAvailability(
      restaurantId: restaurantId,
      deliveryMethodId: deliveryMethodId,
      isAvailable: false,
    );
  }
}
