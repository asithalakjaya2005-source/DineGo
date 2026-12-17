import 'package:cloud_firestore/cloud_firestore.dart';

class DeliveryMethodModel {
  final String id;
  final String restaurantId;
  final String name;
  final String description;
  final double deliveryFee;
  final String estimatedTime;
  final String contactNumber;
  final String orderUrl;
  final bool isAvailable;

  const DeliveryMethodModel({
    required this.id,
    required this.restaurantId,
    required this.name,
    required this.description,
    required this.deliveryFee,
    this.estimatedTime = '',
    this.contactNumber = '',
    this.orderUrl = '',
    required this.isAvailable,
  });

  // Convert Firestore document data into a delivery method object.
  factory DeliveryMethodModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
    String restaurantId,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError('Delivery method data is unavailable.');
    }

    return DeliveryMethodModel.fromMap(document.id, restaurantId, data);
  }

  // Convert map data into a delivery method object.
  factory DeliveryMethodModel.fromMap(
    String id,
    String restaurantId,
    Map<String, dynamic> data,
  ) {
    return DeliveryMethodModel(
      id: id,
      restaurantId: restaurantId,
      name: (data['name'] as String).trim(),
      description: (data['description'] as String).trim(),
      deliveryFee: (data['deliveryFee'] as num).toDouble(),
      estimatedTime: (data['estimatedTime'] as String? ?? '').trim(),
      contactNumber: (data['contactNumber'] as String? ?? '').trim(),
      orderUrl: (data['orderUrl'] as String? ?? '').trim(),
      isAvailable: data['isAvailable'] as bool,
    );
  }

  // Convert all fields into Firestore data for creation.
  Map<String, dynamic> toCreateMap() {
    return {...toUpdateMap(), 'isAvailable': isAvailable};
  }

  // Convert editable fields into Firestore update data.
  Map<String, dynamic> toUpdateMap() {
    return {
      'name': name.trim(),
      'description': description.trim(),
      'deliveryFee': deliveryFee,
      'estimatedTime': estimatedTime.trim(),
      'contactNumber': contactNumber.trim(),
      'orderUrl': orderUrl.trim(),
    };
  }

  // Create an updated copy without modifying the original object.
  DeliveryMethodModel copyWith({
    String? name,
    String? description,
    double? deliveryFee,
    String? estimatedTime,
    String? contactNumber,
    String? orderUrl,
    bool? isAvailable,
  }) {
    return DeliveryMethodModel(
      id: id,
      restaurantId: restaurantId,
      name: name ?? this.name,
      description: description ?? this.description,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      estimatedTime: estimatedTime ?? this.estimatedTime,
      contactNumber: contactNumber ?? this.contactNumber,
      orderUrl: orderUrl ?? this.orderUrl,
      isAvailable: isAvailable ?? this.isAvailable,
    );
  }

  // Validate the delivery method name.
  bool get hasValidName {
    final value = name.trim();

    return value.length >= 2 && value.length <= 100;
  }

  // Validate the delivery method description.
  bool get hasValidDescription {
    final value = description.trim();

    return value.isNotEmpty && value.length <= 500;
  }

  // Validate the delivery fee and decimal precision.
  bool get hasValidDeliveryFee {
    if (!deliveryFee.isFinite || deliveryFee < 0 || deliveryFee > 100000) {
      return false;
    }

    final scaledFee = deliveryFee * 100;

    return (scaledFee - scaledFee.round()).abs() <= 0.000001;
  }

  // Check whether an estimated delivery time is available.
  bool get hasEstimatedTime {
    return estimatedTime.trim().isNotEmpty;
  }

  // Validate the optional estimated delivery time.
  bool get hasValidEstimatedTime {
    return estimatedTime.trim().length <= 100;
  }

  // Check whether a contact number is available.
  bool get hasContactNumber {
    return contactNumber.trim().isNotEmpty;
  }

  // Validate the optional contact number.
  bool get hasValidContactNumber {
    final value = contactNumber.trim();

    if (value.isEmpty) {
      return true;
    }

    return RegExp(r'^\+?[0-9]{7,15}$').hasMatch(value);
  }

  // Check whether an external ordering link is available.
  bool get hasOrderUrl {
    return orderUrl.trim().isNotEmpty;
  }

  // Validate the optional external ordering link.
  bool get hasValidOrderUrl {
    final value = orderUrl.trim();

    if (value.isEmpty) {
      return true;
    }

    if (value.length > 2048 || RegExp(r'\s').hasMatch(value)) {
      return false;
    }

    final uri = Uri.tryParse(value);

    if (uri == null) {
      return false;
    }

    return (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.hasAuthority &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty;
  }

  // Check whether all delivery method details are valid.
  bool get hasValidDetails {
    return hasValidName &&
        hasValidDescription &&
        hasValidDeliveryFee &&
        hasValidEstimatedTime &&
        hasValidContactNumber &&
        hasValidOrderUrl;
  }

  // Identify delivery methods without an additional fee.
  bool get isFreeDelivery {
    return hasValidDeliveryFee && deliveryFee == 0;
  }

  // Format the delivery fee for the user interface.
  String get formattedDeliveryFee {
    if (!hasValidDeliveryFee) {
      return 'Fee unavailable';
    }

    if (isFreeDelivery) {
      return 'Free';
    }

    return 'LKR ${deliveryFee.toStringAsFixed(2)}';
  }

  // Display the current availability status.
  String get availabilityText {
    return isAvailable ? 'Available' : 'Unavailable';
  }

  // Display the estimated time or a default message.
  String get formattedEstimatedTime {
    if (!hasEstimatedTime) {
      return 'Not specified';
    }

    return estimatedTime.trim();
  }
}
