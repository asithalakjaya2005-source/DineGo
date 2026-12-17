import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/delivery_method_model.dart';

// Create a reusable delivery method for unit testing.
DeliveryMethodModel createDeliveryMethod({
  String id = 'delivery_001',
  String restaurantId = 'restaurant_001',
  String name = 'Standard Home Delivery',
  String description = 'Fast and reliable food delivery.',
  double deliveryFee = 350.50,
  bool isAvailable = true,
  String estimatedTime = '25-35 minutes',
  String contactNumber = '0712345678',
  String orderUrl = 'https://example.com/delivery',
}) {
  return DeliveryMethodModel(
    id: id,
    restaurantId: restaurantId,
    name: name,
    description: description,
    deliveryFee: deliveryFee,
    isAvailable: isAvailable,
    estimatedTime: estimatedTime,
    contactNumber: contactNumber,
    orderUrl: orderUrl,
  );
}

void main() {
  group('DeliveryMethodModel - Object Creation', () {
    test('creates a delivery method with correct values', () {
      final method = createDeliveryMethod();

      expect(method.id, 'delivery_001');
      expect(method.restaurantId, 'restaurant_001');
      expect(method.name, 'Standard Home Delivery');
      expect(method.description, 'Fast and reliable food delivery.');
      expect(method.deliveryFee, 350.50);
      expect(method.isAvailable, isTrue);
      expect(method.estimatedTime, '25-35 minutes');
      expect(method.contactNumber, '0712345678');
      expect(method.orderUrl, 'https://example.com/delivery');
    });

    test('optional fields default to empty strings', () {
      final method = DeliveryMethodModel(
        id: 'delivery_002',
        restaurantId: 'restaurant_001',
        name: 'Takeaway',
        description: 'Collect orders from the restaurant.',
        deliveryFee: 0,
        isAvailable: true,
      );

      expect(method.estimatedTime, isEmpty);
      expect(method.contactNumber, isEmpty);
      expect(method.orderUrl, isEmpty);
    });

    test('creates an unavailable delivery method', () {
      final method = createDeliveryMethod(isAvailable: false);

      expect(method.isAvailable, isFalse);
      expect(method.availabilityText, 'Unavailable');
    });

    test('returns correct available status text', () {
      final method = createDeliveryMethod();

      expect(method.availabilityText, 'Available');
    });
  });

  group('DeliveryMethodModel - Map Conversion', () {
    test('creates model from map with integer fee', () {
      final method = DeliveryMethodModel.fromMap(
        'delivery_001',
        'restaurant_001',
        {
          'name': 'Home Delivery',
          'description': 'Delivery to your doorstep.',
          'deliveryFee': 250,
          'estimatedTime': '30-45 minutes',
          'contactNumber': '0771234567',
          'orderUrl': 'https://example.com/order',
          'isAvailable': true,
        },
      );

      expect(method.id, 'delivery_001');
      expect(method.restaurantId, 'restaurant_001');
      expect(method.name, 'Home Delivery');
      expect(method.deliveryFee, 250.0);
      expect(method.deliveryFee, isA<double>());
      expect(method.isAvailable, isTrue);
    });

    test('creates model from map with decimal fee', () {
      final method = DeliveryMethodModel.fromMap(
        'delivery_001',
        'restaurant_001',
        {
          'name': 'Home Delivery',
          'description': 'Delivery to your doorstep.',
          'deliveryFee': 350.50,
          'estimatedTime': '25-35 minutes',
          'contactNumber': '',
          'orderUrl': '',
          'isAvailable': true,
        },
      );

      expect(method.deliveryFee, 350.50);
      expect(method.deliveryFee, isA<double>());
    });

    test('handles missing optional map fields', () {
      final method = DeliveryMethodModel.fromMap(
        'delivery_002',
        'restaurant_001',
        {
          'name': 'Takeaway',
          'description': 'Collect your order.',
          'deliveryFee': 0,
          'isAvailable': true,
        },
      );

      expect(method.estimatedTime, isEmpty);
      expect(method.contactNumber, isEmpty);
      expect(method.orderUrl, isEmpty);
    });

    test('trims string values during map conversion', () {
      final method = DeliveryMethodModel.fromMap(
        'delivery_001',
        'restaurant_001',
        {
          'name': '  Home Delivery  ',
          'description': '  Fast delivery service.  ',
          'deliveryFee': 250,
          'estimatedTime': '  30 minutes  ',
          'contactNumber': '  0771234567  ',
          'orderUrl': '  https://example.com/order  ',
          'isAvailable': true,
        },
      );

      expect(method.name, 'Home Delivery');
      expect(method.description, 'Fast delivery service.');
      expect(method.estimatedTime, '30 minutes');
      expect(method.contactNumber, '0771234567');
      expect(method.orderUrl, 'https://example.com/order');
    });

    test('toCreateMap returns correct Firestore fields', () {
      final method = createDeliveryMethod();

      expect(method.toCreateMap(), {
        'name': 'Standard Home Delivery',
        'description': 'Fast and reliable food delivery.',
        'deliveryFee': 350.50,
        'estimatedTime': '25-35 minutes',
        'contactNumber': '0712345678',
        'orderUrl': 'https://example.com/delivery',
        'isAvailable': true,
      });
    });

    test('toCreateMap excludes document identifiers', () {
      final method = createDeliveryMethod();
      final data = method.toCreateMap();

      expect(data.containsKey('id'), isFalse);
      expect(data.containsKey('restaurantId'), isFalse);
      expect(data.length, 7);
    });

    test('toUpdateMap contains only editable fields', () {
      final method = createDeliveryMethod();

      expect(method.toUpdateMap(), {
        'name': 'Standard Home Delivery',
        'description': 'Fast and reliable food delivery.',
        'deliveryFee': 350.50,
        'estimatedTime': '25-35 minutes',
        'contactNumber': '0712345678',
        'orderUrl': 'https://example.com/delivery',
      });
    });

    test('toUpdateMap excludes availability and identifiers', () {
      final method = createDeliveryMethod();
      final data = method.toUpdateMap();

      expect(data.containsKey('id'), isFalse);
      expect(data.containsKey('restaurantId'), isFalse);
      expect(data.containsKey('isAvailable'), isFalse);
      expect(data.length, 6);
    });

    test('preserves values after map round trip', () {
      final original = createDeliveryMethod();

      final restored = DeliveryMethodModel.fromMap(
        original.id,
        original.restaurantId,
        original.toCreateMap(),
      );

      expect(restored.id, original.id);
      expect(restored.restaurantId, original.restaurantId);
      expect(restored.toCreateMap(), original.toCreateMap());
    });
  });

  group('DeliveryMethodModel - Name Validation', () {
    test('accepts a valid delivery method name', () {
      final method = createDeliveryMethod(name: 'Home Delivery');

      expect(method.hasValidName, isTrue);
    });

    test('rejects an empty delivery method name', () {
      final method = createDeliveryMethod(name: '');

      expect(method.hasValidName, isFalse);
    });

    test('rejects a whitespace-only name', () {
      final method = createDeliveryMethod(name: '   ');

      expect(method.hasValidName, isFalse);
    });

    test('rejects names shorter than two characters', () {
      final method = createDeliveryMethod(name: 'A');

      expect(method.hasValidName, isFalse);
    });

    test('accepts the minimum name length', () {
      final method = createDeliveryMethod(name: 'AB');

      expect(method.hasValidName, isTrue);
    });

    test('accepts the maximum name length', () {
      final method = createDeliveryMethod(name: List.filled(100, 'A').join());

      expect(method.hasValidName, isTrue);
    });

    test('rejects names exceeding 100 characters', () {
      final method = createDeliveryMethod(name: List.filled(101, 'A').join());

      expect(method.hasValidName, isFalse);
    });
  });

  group('DeliveryMethodModel - Description Validation', () {
    test('accepts a valid description', () {
      final method = createDeliveryMethod();

      expect(method.hasValidDescription, isTrue);
    });

    test('rejects an empty description', () {
      final method = createDeliveryMethod(description: '');

      expect(method.hasValidDescription, isFalse);
    });

    test('rejects a whitespace-only description', () {
      final method = createDeliveryMethod(description: '   ');

      expect(method.hasValidDescription, isFalse);
    });

    test('accepts a 500-character description', () {
      final method = createDeliveryMethod(
        description: List.filled(500, 'A').join(),
      );

      expect(method.hasValidDescription, isTrue);
    });

    test('rejects descriptions exceeding 500 characters', () {
      final method = createDeliveryMethod(
        description: List.filled(501, 'A').join(),
      );

      expect(method.hasValidDescription, isFalse);
    });
  });

  group('DeliveryMethodModel - Delivery Fee Validation', () {
    test('accepts a valid positive delivery fee', () {
      final method = createDeliveryMethod(deliveryFee: 350);

      expect(method.hasValidDeliveryFee, isTrue);
    });

    test('accepts zero as a valid delivery fee', () {
      final method = createDeliveryMethod(deliveryFee: 0);

      expect(method.hasValidDeliveryFee, isTrue);
      expect(method.isFreeDelivery, isTrue);
    });

    test('accepts two decimal places', () {
      final method = createDeliveryMethod(deliveryFee: 350.50);

      expect(method.hasValidDeliveryFee, isTrue);
    });

    test('accepts the maximum permitted delivery fee', () {
      final method = createDeliveryMethod(deliveryFee: 100000);

      expect(method.hasValidDeliveryFee, isTrue);
    });

    test('rejects a negative delivery fee', () {
      final method = createDeliveryMethod(deliveryFee: -100);

      expect(method.hasValidDeliveryFee, isFalse);
    });

    test('rejects fees exceeding the maximum limit', () {
      final method = createDeliveryMethod(deliveryFee: 100001);

      expect(method.hasValidDeliveryFee, isFalse);
    });

    test('rejects fees with more than two decimal places', () {
      final method = createDeliveryMethod(deliveryFee: 250.555);

      expect(method.hasValidDeliveryFee, isFalse);
    });

    test('rejects NaN delivery fees', () {
      final method = createDeliveryMethod(deliveryFee: double.nan);

      expect(method.hasValidDeliveryFee, isFalse);
    });

    test('rejects positive infinity', () {
      final method = createDeliveryMethod(deliveryFee: double.infinity);

      expect(method.hasValidDeliveryFee, isFalse);
    });

    test('rejects negative infinity', () {
      final method = createDeliveryMethod(deliveryFee: double.negativeInfinity);

      expect(method.hasValidDeliveryFee, isFalse);
    });

    test('paid delivery is not identified as free', () {
      final method = createDeliveryMethod(deliveryFee: 350.50);

      expect(method.isFreeDelivery, isFalse);
    });

    test('invalid delivery fee is not identified as free', () {
      final method = createDeliveryMethod(deliveryFee: -100);

      expect(method.isFreeDelivery, isFalse);
    });
  });

  group('DeliveryMethodModel - Fee Formatting', () {
    test('formats paid delivery fee in LKR', () {
      final method = createDeliveryMethod(deliveryFee: 350.50);

      expect(method.formattedDeliveryFee, 'LKR 350.50');
    });

    test('formats whole-number fee with two decimal places', () {
      final method = createDeliveryMethod(deliveryFee: 250);

      expect(method.formattedDeliveryFee, 'LKR 250.00');
    });

    test('formats zero delivery fee as Free', () {
      final method = createDeliveryMethod(deliveryFee: 0);

      expect(method.formattedDeliveryFee, 'Free');
    });

    test('displays fallback for an invalid fee', () {
      final method = createDeliveryMethod(deliveryFee: -50);

      expect(method.formattedDeliveryFee, 'Fee unavailable');
    });
  });

  group('DeliveryMethodModel - Estimated Time Validation', () {
    test('accepts a valid estimated time', () {
      final method = createDeliveryMethod(estimatedTime: '25-35 minutes');

      expect(method.hasEstimatedTime, isTrue);
      expect(method.hasValidEstimatedTime, isTrue);
      expect(method.formattedEstimatedTime, '25-35 minutes');
    });

    test('allows an empty optional estimated time', () {
      final method = createDeliveryMethod(estimatedTime: '');

      expect(method.hasEstimatedTime, isFalse);
      expect(method.hasValidEstimatedTime, isTrue);
      expect(method.formattedEstimatedTime, 'Not specified');
    });

    test('accepts the maximum estimated time length', () {
      final method = createDeliveryMethod(
        estimatedTime: List.filled(100, 'A').join(),
      );

      expect(method.hasValidEstimatedTime, isTrue);
    });

    test('rejects estimated time exceeding 100 characters', () {
      final method = createDeliveryMethod(
        estimatedTime: List.filled(101, 'A').join(),
      );

      expect(method.hasValidEstimatedTime, isFalse);
    });
  });

  group('DeliveryMethodModel - Contact Number Validation', () {
    test('accepts a valid local contact number', () {
      final method = createDeliveryMethod(contactNumber: '0771234567');

      expect(method.hasContactNumber, isTrue);
      expect(method.hasValidContactNumber, isTrue);
    });

    test('accepts a valid international contact number', () {
      final method = createDeliveryMethod(contactNumber: '+94771234567');

      expect(method.hasValidContactNumber, isTrue);
    });

    test('allows an empty optional contact number', () {
      final method = createDeliveryMethod(contactNumber: '');

      expect(method.hasContactNumber, isFalse);
      expect(method.hasValidContactNumber, isTrue);
    });

    test('rejects short contact numbers', () {
      final method = createDeliveryMethod(contactNumber: '123');

      expect(method.hasValidContactNumber, isFalse);
    });

    test('rejects contact numbers containing letters', () {
      final method = createDeliveryMethod(contactNumber: '077ABC4567');

      expect(method.hasValidContactNumber, isFalse);
    });

    test('rejects contact numbers exceeding 15 digits', () {
      final method = createDeliveryMethod(contactNumber: '1234567890123456');

      expect(method.hasValidContactNumber, isFalse);
    });

    test('rejects invalid contact number characters', () {
      final method = createDeliveryMethod(contactNumber: '077@1234567');

      expect(method.hasValidContactNumber, isFalse);
    });
  });

  group('DeliveryMethodModel - Order URL Validation', () {
    test('accepts a valid HTTPS ordering URL', () {
      final method = createDeliveryMethod(
        orderUrl: 'https://example.com/order',
      );

      expect(method.hasOrderUrl, isTrue);
      expect(method.hasValidOrderUrl, isTrue);
    });

    test('accepts a valid HTTP ordering URL', () {
      final method = createDeliveryMethod(orderUrl: 'http://example.com/order');

      expect(method.hasValidOrderUrl, isTrue);
    });

    test('allows an empty optional ordering URL', () {
      final method = createDeliveryMethod(orderUrl: '');

      expect(method.hasOrderUrl, isFalse);
      expect(method.hasValidOrderUrl, isTrue);
    });

    test('rejects URL without an HTTP protocol', () {
      final method = createDeliveryMethod(orderUrl: 'example.com');

      expect(method.hasValidOrderUrl, isFalse);
    });

    test('rejects FTP URLs', () {
      final method = createDeliveryMethod(orderUrl: 'ftp://example.com');

      expect(method.hasValidOrderUrl, isFalse);
    });

    test('rejects URL without a hostname', () {
      final method = createDeliveryMethod(orderUrl: 'https://');

      expect(method.hasValidOrderUrl, isFalse);
    });

    test('rejects URLs containing whitespace', () {
      final method = createDeliveryMethod(orderUrl: 'https://example .com');

      expect(method.hasValidOrderUrl, isFalse);
    });

    test('rejects URLs containing user information', () {
      final method = createDeliveryMethod(orderUrl: 'https://user@example.com');

      expect(method.hasValidOrderUrl, isFalse);
    });

    test('rejects JavaScript URLs', () {
      final method = createDeliveryMethod(orderUrl: 'javascript:alert(1)');

      expect(method.hasValidOrderUrl, isFalse);
    });

    test('rejects URLs exceeding 2048 characters', () {
      final method = createDeliveryMethod(
        orderUrl: 'https://example.com/${List.filled(2048, 'a').join()}',
      );

      expect(method.hasValidOrderUrl, isFalse);
    });
  });

  group('DeliveryMethodModel - Complete Details Validation', () {
    test('accepts a fully valid delivery method', () {
      final method = createDeliveryMethod();

      expect(method.hasValidDetails, isTrue);
    });

    test('accepts valid details without optional fields', () {
      final method = createDeliveryMethod(
        name: 'Takeaway',
        deliveryFee: 0,
        estimatedTime: '',
        contactNumber: '',
        orderUrl: '',
      );

      expect(method.hasValidDetails, isTrue);
    });

    test('rejects details containing an invalid name', () {
      final method = createDeliveryMethod(name: '');

      expect(method.hasValidDetails, isFalse);
    });

    test('rejects details containing an invalid description', () {
      final method = createDeliveryMethod(description: '');

      expect(method.hasValidDetails, isFalse);
    });

    test('rejects details containing an invalid fee', () {
      final method = createDeliveryMethod(deliveryFee: -100);

      expect(method.hasValidDetails, isFalse);
    });

    test('rejects details containing an invalid estimated time', () {
      final method = createDeliveryMethod(
        estimatedTime: List.filled(101, 'A').join(),
      );

      expect(method.hasValidDetails, isFalse);
    });

    test('rejects details containing an invalid contact number', () {
      final method = createDeliveryMethod(contactNumber: '123');

      expect(method.hasValidDetails, isFalse);
    });

    test('rejects details containing an invalid ordering URL', () {
      final method = createDeliveryMethod(orderUrl: 'ftp://example.com');

      expect(method.hasValidDetails, isFalse);
    });

    test('unavailable methods can retain valid details', () {
      final method = createDeliveryMethod(isAvailable: false);

      expect(method.hasValidDetails, isTrue);
      expect(method.isAvailable, isFalse);
    });
  });

  group('DeliveryMethodModel - CopyWith Functionality', () {
    test('copyWith updates delivery method information', () {
      final original = createDeliveryMethod();

      final updated = original.copyWith(
        name: 'Express Delivery',
        description: 'Fast express delivery service.',
        deliveryFee: 500,
        estimatedTime: '10-20 minutes',
        contactNumber: '+94771234567',
        orderUrl: 'https://example.com/express',
      );

      expect(updated.name, 'Express Delivery');
      expect(updated.description, 'Fast express delivery service.');
      expect(updated.deliveryFee, 500);
      expect(updated.estimatedTime, '10-20 minutes');
      expect(updated.contactNumber, '+94771234567');
      expect(updated.orderUrl, 'https://example.com/express');
    });

    test('copyWith preserves original identifiers', () {
      final original = createDeliveryMethod();

      final updated = original.copyWith(deliveryFee: 400);

      expect(updated.id, original.id);
      expect(updated.restaurantId, original.restaurantId);
    });

    test('copyWith changes only the delivery fee', () {
      final original = createDeliveryMethod();

      final updated = original.copyWith(deliveryFee: 400);

      expect(updated.deliveryFee, 400);
      expect(updated.name, original.name);
      expect(updated.description, original.description);
      expect(updated.estimatedTime, original.estimatedTime);
      expect(updated.contactNumber, original.contactNumber);
      expect(updated.orderUrl, original.orderUrl);
      expect(updated.isAvailable, original.isAvailable);
    });

    test('copyWith changes availability independently', () {
      final original = createDeliveryMethod();

      final updated = original.copyWith(isAvailable: false);

      expect(updated.isAvailable, isFalse);
      expect(updated.deliveryFee, original.deliveryFee);
      expect(updated.name, original.name);
    });

    test('copyWith supports clearing optional fields', () {
      final original = createDeliveryMethod();

      final updated = original.copyWith(
        estimatedTime: '',
        contactNumber: '',
        orderUrl: '',
      );

      expect(updated.estimatedTime, isEmpty);
      expect(updated.contactNumber, isEmpty);
      expect(updated.orderUrl, isEmpty);
    });

    test('copyWith does not modify the original object', () {
      final original = createDeliveryMethod();

      final updated = original.copyWith(
        name: 'Express Delivery',
        deliveryFee: 500,
        isAvailable: false,
      );

      expect(original.name, 'Standard Home Delivery');
      expect(original.deliveryFee, 350.50);
      expect(original.isAvailable, isTrue);

      expect(updated.name, 'Express Delivery');
      expect(updated.deliveryFee, 500);
      expect(updated.isAvailable, isFalse);
    });

    test('copyWith without changes preserves all values', () {
      final original = createDeliveryMethod();

      final copied = original.copyWith();

      expect(copied.id, original.id);
      expect(copied.restaurantId, original.restaurantId);
      expect(copied.toCreateMap(), original.toCreateMap());
    });
  });
}
