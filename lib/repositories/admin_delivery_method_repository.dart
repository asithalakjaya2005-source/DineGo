import '../models/delivery_method_model.dart';
import '../services/admin_delivery_method_service.dart';

class AdminDeliveryMethodRepository {
  final AdminDeliveryMethodService _service;

  AdminDeliveryMethodRepository({AdminDeliveryMethodService? service})
    : _service = service ?? AdminDeliveryMethodService();

  // Validate and normalize a Firestore document ID.
  String _validateDocumentId(String value, String fieldName) {
    final id = value.trim();

    if (id.isEmpty || id.contains('/') || id == '.' || id == '..') {
      throw ArgumentError('A valid $fieldName is required.');
    }

    return id;
  }

  // Validate the delivery fee and decimal precision.
  void _validateDeliveryFee(double deliveryFee) {
    if (!deliveryFee.isFinite || deliveryFee < 0 || deliveryFee > 100000) {
      throw ArgumentError(
        'Delivery fee must be between LKR 0 and LKR 100,000.',
      );
    }

    final scaledFee = deliveryFee * 100;

    if ((scaledFee - scaledFee.round()).abs() > 0.000001) {
      throw ArgumentError(
        'Delivery fee must contain a maximum of two decimal places.',
      );
    }
  }

  // Validate all delivery method details.
  void _validateDeliveryMethod(DeliveryMethodModel deliveryMethod) {
    if (!deliveryMethod.hasValidName) {
      throw ArgumentError(
        'Delivery method name must contain between 2 and 100 characters.',
      );
    }

    if (!deliveryMethod.hasValidDescription) {
      throw ArgumentError(
        'Description is required and must not exceed 500 characters.',
      );
    }

    _validateDeliveryFee(deliveryMethod.deliveryFee);

    if (!deliveryMethod.hasValidEstimatedTime) {
      throw ArgumentError(
        'Estimated delivery time must not exceed 100 characters.',
      );
    }

    if (!deliveryMethod.hasValidContactNumber) {
      throw ArgumentError('Please enter a valid contact number.');
    }

    if (!deliveryMethod.hasValidOrderUrl) {
      throw ArgumentError('Please enter a valid HTTP or HTTPS ordering URL.');
    }
  }

  // Normalize delivery method data before saving.
  DeliveryMethodModel _normalizeDeliveryMethod(
    DeliveryMethodModel deliveryMethod, {
    required String restaurantId,
    required String deliveryMethodId,
  }) {
    return DeliveryMethodModel(
      id: deliveryMethodId,
      restaurantId: restaurantId,
      name: deliveryMethod.name.trim(),
      description: deliveryMethod.description.trim(),
      deliveryFee: deliveryMethod.deliveryFee,
      estimatedTime: deliveryMethod.estimatedTime.trim(),
      contactNumber: deliveryMethod.contactNumber.trim(),
      orderUrl: deliveryMethod.orderUrl.trim(),
      isAvailable: deliveryMethod.isAvailable,
    );
  }

  // Observe real-time delivery methods for a selected restaurant.
  Stream<List<DeliveryMethodModel>> watchDeliveryMethods(String restaurantId) {
    final id = _validateDocumentId(restaurantId, 'restaurant ID');

    return _service.watchDeliveryMethods(id);
  }

  // Retrieve a specific delivery method.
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

    return _service.getDeliveryMethodById(
      restaurantId: validRestaurantId,
      deliveryMethodId: validDeliveryMethodId,
    );
  }

  // Create a new delivery method after validating its details.
  Future<String> createDeliveryMethod(
    DeliveryMethodModel deliveryMethod,
  ) async {
    final restaurantId = _validateDocumentId(
      deliveryMethod.restaurantId,
      'restaurant ID',
    );

    _validateDeliveryMethod(deliveryMethod);

    final normalizedMethod = _normalizeDeliveryMethod(
      deliveryMethod,
      restaurantId: restaurantId,
      deliveryMethodId: '',
    );

    return _service.createDeliveryMethod(normalizedMethod);
  }

  // Update an existing delivery method.
  Future<void> updateDeliveryMethod(DeliveryMethodModel deliveryMethod) async {
    final restaurantId = _validateDocumentId(
      deliveryMethod.restaurantId,
      'restaurant ID',
    );

    final deliveryMethodId = _validateDocumentId(
      deliveryMethod.id,
      'delivery method ID',
    );

    _validateDeliveryMethod(deliveryMethod);

    final normalizedMethod = _normalizeDeliveryMethod(
      deliveryMethod,
      restaurantId: restaurantId,
      deliveryMethodId: deliveryMethodId,
    );

    await _service.updateDeliveryMethod(normalizedMethod);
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

    _validateDeliveryFee(deliveryFee);

    await _service.updateDeliveryFee(
      restaurantId: validRestaurantId,
      deliveryMethodId: validDeliveryMethodId,
      deliveryFee: deliveryFee,
    );
  }

  // Change delivery method availability.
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

    await _service.setDeliveryMethodAvailability(
      restaurantId: validRestaurantId,
      deliveryMethodId: validDeliveryMethodId,
      isAvailable: isAvailable,
    );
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
