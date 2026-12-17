import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/delivery_method_model.dart';
import 'package:dine_go/repositories/admin_delivery_method_repository.dart';
import 'package:dine_go/services/admin_delivery_method_service.dart';

// Fake database service for isolated repository testing.
class FakeAdminDeliveryMethodService implements AdminDeliveryMethodService {
  List<DeliveryMethodModel> methods = [];

  DeliveryMethodModel? returnedMethod;
  DeliveryMethodModel? lastCreatedMethod;
  DeliveryMethodModel? lastUpdatedMethod;

  String? lastRestaurantId;
  String? lastDeliveryMethodId;

  double? lastDeliveryFee;
  bool? lastAvailability;

  int watchCalls = 0;
  int getCalls = 0;
  int createCalls = 0;
  int updateCalls = 0;
  int feeUpdateCalls = 0;
  int availabilityCalls = 0;

  @override
  Stream<List<DeliveryMethodModel>> watchDeliveryMethods(String restaurantId) {
    watchCalls++;
    lastRestaurantId = restaurantId;

    return Stream.value(methods);
  }

  @override
  Future<DeliveryMethodModel?> getDeliveryMethodById({
    required String restaurantId,
    required String deliveryMethodId,
  }) async {
    getCalls++;

    lastRestaurantId = restaurantId;
    lastDeliveryMethodId = deliveryMethodId;

    return returnedMethod;
  }

  @override
  Future<String> createDeliveryMethod(
    DeliveryMethodModel deliveryMethod,
  ) async {
    createCalls++;
    lastCreatedMethod = deliveryMethod;

    return 'generated_delivery_001';
  }

  @override
  Future<void> updateDeliveryMethod(DeliveryMethodModel deliveryMethod) async {
    updateCalls++;
    lastUpdatedMethod = deliveryMethod;
  }

  @override
  Future<void> updateDeliveryFee({
    required String restaurantId,
    required String deliveryMethodId,
    required double deliveryFee,
  }) async {
    feeUpdateCalls++;

    lastRestaurantId = restaurantId;
    lastDeliveryMethodId = deliveryMethodId;
    lastDeliveryFee = deliveryFee;
  }

  @override
  Future<void> setDeliveryMethodAvailability({
    required String restaurantId,
    required String deliveryMethodId,
    required bool isAvailable,
  }) async {
    availabilityCalls++;

    lastRestaurantId = restaurantId;
    lastDeliveryMethodId = deliveryMethodId;
    lastAvailability = isAvailable;
  }

  @override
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

  @override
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

// Create reusable delivery method test data.
DeliveryMethodModel createTestDeliveryMethod({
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
  late FakeAdminDeliveryMethodService service;

  late AdminDeliveryMethodRepository repository;

  setUp(() {
    service = FakeAdminDeliveryMethodService();

    repository = AdminDeliveryMethodRepository(service: service);
  });

  group('AdminDeliveryMethodRepository - Watch Methods', () {
    test('loads methods for the selected restaurant', () async {
      service.methods = [
        createTestDeliveryMethod(),
        createTestDeliveryMethod(
          id: 'delivery_002',
          name: 'Takeaway',
          deliveryFee: 0,
        ),
      ];

      final result = await repository
          .watchDeliveryMethods('  restaurant_001  ')
          .first;

      expect(result.length, 2);
      expect(service.watchCalls, 1);
      expect(service.lastRestaurantId, 'restaurant_001');
    });

    for (final invalidId in ['', '   ', '.', '..', 'a/b']) {
      test('rejects invalid restaurant ID: "$invalidId"', () async {
        await expectLater(
          Future.sync(() => repository.watchDeliveryMethods(invalidId).first),
          throwsArgumentError,
        );

        expect(service.watchCalls, 0);
      });
    }
  });

  group('AdminDeliveryMethodRepository - Get Method', () {
    test('retrieves an existing delivery method', () async {
      service.returnedMethod = createTestDeliveryMethod();

      final result = await repository.getDeliveryMethodById(
        restaurantId: '  restaurant_001  ',
        deliveryMethodId: '  delivery_001  ',
      );

      expect(result, isNotNull);
      expect(result!.id, 'delivery_001');
      expect(service.getCalls, 1);
      expect(service.lastRestaurantId, 'restaurant_001');
      expect(service.lastDeliveryMethodId, 'delivery_001');
    });

    test('returns null when delivery method does not exist', () async {
      service.returnedMethod = null;

      final result = await repository.getDeliveryMethodById(
        restaurantId: 'restaurant_001',
        deliveryMethodId: 'missing_delivery',
      );

      expect(result, isNull);
      expect(service.getCalls, 1);
    });

    test('rejects invalid restaurant ID when retrieving', () async {
      await expectLater(
        Future.sync(
          () => repository.getDeliveryMethodById(
            restaurantId: '',
            deliveryMethodId: 'delivery_001',
          ),
        ),
        throwsArgumentError,
      );

      expect(service.getCalls, 0);
    });

    test('rejects invalid delivery method ID when retrieving', () async {
      await expectLater(
        Future.sync(
          () => repository.getDeliveryMethodById(
            restaurantId: 'restaurant_001',
            deliveryMethodId: 'invalid/id',
          ),
        ),
        throwsArgumentError,
      );

      expect(service.getCalls, 0);
    });
  });

  group('AdminDeliveryMethodRepository - Create Method', () {
    test('creates a valid delivery method', () async {
      final method = createTestDeliveryMethod(id: '');

      final result = await repository.createDeliveryMethod(method);

      expect(result, 'generated_delivery_001');
      expect(service.createCalls, 1);
      expect(service.lastCreatedMethod!.name, 'Standard Home Delivery');
      expect(service.lastCreatedMethod!.deliveryFee, 350.50);
      expect(service.lastCreatedMethod!.isAvailable, isTrue);
    });

    test('normalizes data before creating a method', () async {
      final method = createTestDeliveryMethod(
        id: 'existing_id',
        restaurantId: '  restaurant_001  ',
        name: '  Home Delivery  ',
        description: '  Fast delivery service.  ',
        estimatedTime: '  30 minutes  ',
        contactNumber: '  0771234567  ',
        orderUrl: '  https://example.com/order  ',
      );

      await repository.createDeliveryMethod(method);

      final saved = service.lastCreatedMethod!;

      expect(saved.id, isEmpty);
      expect(saved.restaurantId, 'restaurant_001');
      expect(saved.name, 'Home Delivery');
      expect(saved.description, 'Fast delivery service.');
      expect(saved.estimatedTime, '30 minutes');
      expect(saved.contactNumber, '0771234567');
      expect(saved.orderUrl, 'https://example.com/order');
    });

    test('creates a free method without optional fields', () async {
      final method = createTestDeliveryMethod(
        id: '',
        name: 'Takeaway',
        deliveryFee: 0,
        estimatedTime: '',
        contactNumber: '',
        orderUrl: '',
      );

      await repository.createDeliveryMethod(method);

      final saved = service.lastCreatedMethod!;

      expect(saved.deliveryFee, 0);
      expect(saved.isFreeDelivery, isTrue);
      expect(saved.estimatedTime, isEmpty);
      expect(saved.contactNumber, isEmpty);
      expect(saved.orderUrl, isEmpty);
      expect(service.createCalls, 1);
    });

    test('rejects invalid restaurant ID during creation', () async {
      final method = createTestDeliveryMethod(restaurantId: '');

      await expectLater(
        Future.sync(() => repository.createDeliveryMethod(method)),
        throwsArgumentError,
      );

      expect(service.createCalls, 0);
    });

    final invalidMethods = <String, DeliveryMethodModel>{
      'invalid name': createTestDeliveryMethod(name: ''),
      'invalid description': createTestDeliveryMethod(description: ''),
      'invalid delivery fee': createTestDeliveryMethod(deliveryFee: -100),
      'invalid estimated time': createTestDeliveryMethod(
        estimatedTime: List.filled(101, 'A').join(),
      ),
      'invalid contact number': createTestDeliveryMethod(contactNumber: '123'),
      'invalid order URL': createTestDeliveryMethod(
        orderUrl: 'ftp://example.com',
      ),
    };

    for (final entry in invalidMethods.entries) {
      test('rejects creation with ${entry.key}', () async {
        await expectLater(
          Future.sync(() => repository.createDeliveryMethod(entry.value)),
          throwsArgumentError,
        );

        expect(service.createCalls, 0);
        expect(service.lastCreatedMethod, isNull);
      });
    }
  });

  group('AdminDeliveryMethodRepository - Update Method', () {
    test('updates an existing delivery method', () async {
      final method = createTestDeliveryMethod(
        name: 'Express Delivery',
        deliveryFee: 500,
        estimatedTime: '10-20 minutes',
      );

      await repository.updateDeliveryMethod(method);

      expect(service.updateCalls, 1);

      final updated = service.lastUpdatedMethod!;

      expect(updated.id, 'delivery_001');
      expect(updated.restaurantId, 'restaurant_001');
      expect(updated.name, 'Express Delivery');
      expect(updated.deliveryFee, 500);
      expect(updated.estimatedTime, '10-20 minutes');
    });

    test('normalizes data during an update', () async {
      final method = createTestDeliveryMethod(
        id: '  delivery_001  ',
        restaurantId: '  restaurant_001  ',
        name: '  Express Delivery  ',
        description: '  Fast delivery service.  ',
      );

      await repository.updateDeliveryMethod(method);

      final updated = service.lastUpdatedMethod!;

      expect(updated.id, 'delivery_001');
      expect(updated.restaurantId, 'restaurant_001');
      expect(updated.name, 'Express Delivery');
      expect(updated.description, 'Fast delivery service.');
    });

    test('rejects an empty delivery method ID', () async {
      final method = createTestDeliveryMethod(id: '');

      await expectLater(
        Future.sync(() => repository.updateDeliveryMethod(method)),
        throwsArgumentError,
      );

      expect(service.updateCalls, 0);
    });

    test('rejects invalid restaurant ID during update', () async {
      final method = createTestDeliveryMethod(
        restaurantId: 'invalid/restaurant',
      );

      await expectLater(
        Future.sync(() => repository.updateDeliveryMethod(method)),
        throwsArgumentError,
      );

      expect(service.updateCalls, 0);
    });

    test('rejects invalid delivery method information', () async {
      final method = createTestDeliveryMethod(deliveryFee: -100);

      await expectLater(
        Future.sync(() => repository.updateDeliveryMethod(method)),
        throwsArgumentError,
      );

      expect(service.updateCalls, 0);
    });
  });

  group('AdminDeliveryMethodRepository - Update Fee', () {
    test('updates a valid decimal delivery fee', () async {
      await repository.updateDeliveryFee(
        restaurantId: '  restaurant_001  ',
        deliveryMethodId: '  delivery_001  ',
        deliveryFee: 350.50,
      );

      expect(service.feeUpdateCalls, 1);
      expect(service.lastRestaurantId, 'restaurant_001');
      expect(service.lastDeliveryMethodId, 'delivery_001');
      expect(service.lastDeliveryFee, 350.50);
      expect(service.updateCalls, 0);
    });

    test('accepts zero as a valid delivery fee', () async {
      await repository.updateDeliveryFee(
        restaurantId: 'restaurant_001',
        deliveryMethodId: 'delivery_001',
        deliveryFee: 0,
      );

      expect(service.feeUpdateCalls, 1);
      expect(service.lastDeliveryFee, 0);
    });

    test('accepts maximum permitted delivery fee', () async {
      await repository.updateDeliveryFee(
        restaurantId: 'restaurant_001',
        deliveryMethodId: 'delivery_001',
        deliveryFee: 100000,
      );

      expect(service.feeUpdateCalls, 1);
      expect(service.lastDeliveryFee, 100000);
    });

    final invalidFees = <String, double>{
      'negative fee': -100,
      'fee above maximum': 100001,
      'more than two decimal places': 250.555,
      'NaN': double.nan,
      'positive infinity': double.infinity,
      'negative infinity': double.negativeInfinity,
    };

    for (final entry in invalidFees.entries) {
      test('rejects ${entry.key}', () async {
        await expectLater(
          Future.sync(
            () => repository.updateDeliveryFee(
              restaurantId: 'restaurant_001',
              deliveryMethodId: 'delivery_001',
              deliveryFee: entry.value,
            ),
          ),
          throwsArgumentError,
        );

        expect(service.feeUpdateCalls, 0);
      });
    }

    test('rejects invalid restaurant ID during fee update', () async {
      await expectLater(
        Future.sync(
          () => repository.updateDeliveryFee(
            restaurantId: '',
            deliveryMethodId: 'delivery_001',
            deliveryFee: 250,
          ),
        ),
        throwsArgumentError,
      );

      expect(service.feeUpdateCalls, 0);
    });

    test('rejects invalid method ID during fee update', () async {
      await expectLater(
        Future.sync(
          () => repository.updateDeliveryFee(
            restaurantId: 'restaurant_001',
            deliveryMethodId: '..',
            deliveryFee: 250,
          ),
        ),
        throwsArgumentError,
      );

      expect(service.feeUpdateCalls, 0);
    });
  });

  group('AdminDeliveryMethodRepository - Availability', () {
    test('updates availability to true', () async {
      await repository.setDeliveryMethodAvailability(
        restaurantId: 'restaurant_001',
        deliveryMethodId: 'delivery_001',
        isAvailable: true,
      );

      expect(service.availabilityCalls, 1);
      expect(service.lastAvailability, isTrue);
    });

    test('updates availability to false', () async {
      await repository.setDeliveryMethodAvailability(
        restaurantId: 'restaurant_001',
        deliveryMethodId: 'delivery_001',
        isAvailable: false,
      );

      expect(service.availabilityCalls, 1);
      expect(service.lastAvailability, isFalse);
      expect(service.updateCalls, 0);
      expect(service.feeUpdateCalls, 0);
    });

    test('normalizes IDs during availability updates', () async {
      await repository.setDeliveryMethodAvailability(
        restaurantId: '  restaurant_001  ',
        deliveryMethodId: '  delivery_001  ',
        isAvailable: false,
      );

      expect(service.lastRestaurantId, 'restaurant_001');
      expect(service.lastDeliveryMethodId, 'delivery_001');
    });

    test('rejects invalid restaurant ID', () async {
      await expectLater(
        Future.sync(
          () => repository.setDeliveryMethodAvailability(
            restaurantId: '',
            deliveryMethodId: 'delivery_001',
            isAvailable: true,
          ),
        ),
        throwsArgumentError,
      );

      expect(service.availabilityCalls, 0);
    });

    test('rejects invalid delivery method ID', () async {
      await expectLater(
        Future.sync(
          () => repository.setDeliveryMethodAvailability(
            restaurantId: 'restaurant_001',
            deliveryMethodId: 'invalid/id',
            isAvailable: false,
          ),
        ),
        throwsArgumentError,
      );

      expect(service.availabilityCalls, 0);
    });
  });

  group('AdminDeliveryMethodRepository - Enable and Disable', () {
    test('enables a delivery method', () async {
      await repository.enableDeliveryMethod(
        restaurantId: 'restaurant_001',
        deliveryMethodId: 'delivery_001',
      );

      expect(service.availabilityCalls, 1);
      expect(service.lastAvailability, isTrue);
      expect(service.lastRestaurantId, 'restaurant_001');
      expect(service.lastDeliveryMethodId, 'delivery_001');
    });

    test('disables a delivery method', () async {
      await repository.disableDeliveryMethod(
        restaurantId: 'restaurant_001',
        deliveryMethodId: 'delivery_001',
      );

      expect(service.availabilityCalls, 1);
      expect(service.lastAvailability, isFalse);
    });

    test('rejects invalid ID when enabling a method', () async {
      await expectLater(
        Future.sync(
          () => repository.enableDeliveryMethod(
            restaurantId: 'restaurant_001',
            deliveryMethodId: '',
          ),
        ),
        throwsArgumentError,
      );

      expect(service.availabilityCalls, 0);
    });

    test('rejects invalid ID when disabling a method', () async {
      await expectLater(
        Future.sync(
          () => repository.disableDeliveryMethod(
            restaurantId: 'invalid/restaurant',
            deliveryMethodId: 'delivery_001',
          ),
        ),
        throwsArgumentError,
      );

      expect(service.availabilityCalls, 0);
    });
  });
}
