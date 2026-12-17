import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/delivery_method_model.dart';
import 'package:dine_go/repositories/delivery_method_repository.dart';
import 'package:dine_go/services/delivery_method_service.dart';

// Fake service for isolated customer repository testing.
class FakeDeliveryMethodService implements DeliveryMethodService {
  List<DeliveryMethodModel> methods = [];

  Stream<List<DeliveryMethodModel>>? customStream;

  String? lastRestaurantId;

  int watchCalls = 0;

  @override
  Stream<List<DeliveryMethodModel>> watchAvailableDeliveryMethods(
    String restaurantId,
  ) {
    watchCalls++;

    lastRestaurantId = restaurantId;

    return customStream ?? Stream.value(methods);
  }
}

// Create reusable delivery method test data.
DeliveryMethodModel createCustomerDeliveryMethod({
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
  late FakeDeliveryMethodService service;

  late DeliveryMethodRepository repository;

  setUp(() {
    service = FakeDeliveryMethodService();

    repository = DeliveryMethodRepository(service: service);
  });

  group('DeliveryMethodRepository - Restaurant ID Validation', () {
    test('loads methods using a valid restaurant ID', () async {
      service.methods = [createCustomerDeliveryMethod()];

      final result = await repository
          .watchAvailableDeliveryMethods('restaurant_001')
          .first;

      expect(result.length, 1);
      expect(service.watchCalls, 1);
      expect(service.lastRestaurantId, 'restaurant_001');
    });

    test('trims restaurant ID before calling the service', () async {
      service.methods = [createCustomerDeliveryMethod()];

      final result = await repository
          .watchAvailableDeliveryMethods('  restaurant_001  ')
          .first;

      expect(result.length, 1);
      expect(service.watchCalls, 1);
      expect(service.lastRestaurantId, 'restaurant_001');
    });

    for (final invalidId in ['', '   ', '.', '..', 'a/b']) {
      test('rejects invalid restaurant ID: "$invalidId"', () async {
        await expectLater(
          Future.sync(
            () => repository.watchAvailableDeliveryMethods(invalidId).first,
          ),
          throwsArgumentError,
        );

        expect(service.watchCalls, 0);
        expect(service.lastRestaurantId, isNull);
      });
    }
  });

  group('DeliveryMethodRepository - Delivery Method Filtering', () {
    test('returns all valid and available delivery methods', () async {
      service.methods = [
        createCustomerDeliveryMethod(),
        createCustomerDeliveryMethod(
          id: 'delivery_002',
          name: 'Takeaway',
          deliveryFee: 0,
        ),
      ];

      final result = await repository
          .watchAvailableDeliveryMethods('restaurant_001')
          .first;

      expect(result.length, 2);

      expect(result.every((method) => method.isAvailable), isTrue);

      expect(result.every((method) => method.hasValidDetails), isTrue);
    });

    test('filters out unavailable delivery methods', () async {
      service.methods = [
        createCustomerDeliveryMethod(),
        createCustomerDeliveryMethod(
          id: 'delivery_002',
          name: 'Express Delivery',
          isAvailable: false,
        ),
      ];

      final result = await repository
          .watchAvailableDeliveryMethods('restaurant_001')
          .first;

      expect(result.length, 1);
      expect(result.single.id, 'delivery_001');
      expect(result.single.isAvailable, isTrue);
    });

    test('filters out methods belonging to other restaurants', () async {
      service.methods = [
        createCustomerDeliveryMethod(),
        createCustomerDeliveryMethod(
          id: 'delivery_002',
          restaurantId: 'restaurant_002',
          name: 'Express Delivery',
        ),
      ];

      final result = await repository
          .watchAvailableDeliveryMethods('restaurant_001')
          .first;

      expect(result.length, 1);
      expect(result.single.restaurantId, 'restaurant_001');
      expect(result.single.id, 'delivery_001');
    });

    test('filters out methods with invalid names', () async {
      service.methods = [
        createCustomerDeliveryMethod(),
        createCustomerDeliveryMethod(id: 'delivery_002', name: ''),
      ];

      final result = await repository
          .watchAvailableDeliveryMethods('restaurant_001')
          .first;

      expect(result.length, 1);
      expect(result.single.id, 'delivery_001');
    });

    test('filters out methods with invalid descriptions', () async {
      service.methods = [
        createCustomerDeliveryMethod(),
        createCustomerDeliveryMethod(id: 'delivery_002', description: ''),
      ];

      final result = await repository
          .watchAvailableDeliveryMethods('restaurant_001')
          .first;

      expect(result.length, 1);
      expect(result.single.id, 'delivery_001');
    });

    test('filters out methods with invalid delivery fees', () async {
      service.methods = [
        createCustomerDeliveryMethod(),
        createCustomerDeliveryMethod(id: 'delivery_002', deliveryFee: -100),
        createCustomerDeliveryMethod(id: 'delivery_003', deliveryFee: 250.555),
        createCustomerDeliveryMethod(
          id: 'delivery_004',
          deliveryFee: double.nan,
        ),
        createCustomerDeliveryMethod(
          id: 'delivery_005',
          deliveryFee: double.infinity,
        ),
      ];

      final result = await repository
          .watchAvailableDeliveryMethods('restaurant_001')
          .first;

      expect(result.length, 1);
      expect(result.single.id, 'delivery_001');
    });

    test('filters out methods with invalid optional fields', () async {
      service.methods = [
        createCustomerDeliveryMethod(),
        createCustomerDeliveryMethod(id: 'delivery_002', contactNumber: '123'),
        createCustomerDeliveryMethod(
          id: 'delivery_003',
          orderUrl: 'ftp://example.com',
        ),
        createCustomerDeliveryMethod(
          id: 'delivery_004',
          estimatedTime: List.filled(101, 'A').join(),
        ),
      ];

      final result = await repository
          .watchAvailableDeliveryMethods('restaurant_001')
          .first;

      expect(result.length, 1);
      expect(result.single.id, 'delivery_001');
    });

    test('filters mixed valid and invalid delivery methods', () async {
      service.methods = [
        createCustomerDeliveryMethod(),
        createCustomerDeliveryMethod(
          id: 'delivery_002',
          name: 'Takeaway',
          deliveryFee: 0,
        ),
        createCustomerDeliveryMethod(
          id: 'delivery_003',
          name: 'Disabled Delivery',
          isAvailable: false,
        ),
        createCustomerDeliveryMethod(
          id: 'delivery_004',
          restaurantId: 'restaurant_002',
          name: 'Express Delivery',
        ),
        createCustomerDeliveryMethod(id: 'delivery_005', deliveryFee: -50),
      ];

      final result = await repository
          .watchAvailableDeliveryMethods('restaurant_001')
          .first;

      expect(result.length, 2);

      expect(
        result.map((method) => method.id),
        containsAll(['delivery_001', 'delivery_002']),
      );

      expect(
        result.every(
          (method) =>
              method.restaurantId == 'restaurant_001' &&
              method.isAvailable &&
              method.hasValidDetails,
        ),
        isTrue,
      );
    });

    test('returns an empty list when all methods are filtered out', () async {
      service.methods = [
        createCustomerDeliveryMethod(isAvailable: false),
        createCustomerDeliveryMethod(
          id: 'delivery_002',
          restaurantId: 'restaurant_002',
        ),
        createCustomerDeliveryMethod(id: 'delivery_003', deliveryFee: -100),
      ];

      final result = await repository
          .watchAvailableDeliveryMethods('restaurant_001')
          .first;

      expect(result, isEmpty);
    });

    test('returns an empty list when no methods exist', () async {
      service.methods = [];

      final result = await repository
          .watchAvailableDeliveryMethods('restaurant_001')
          .first;

      expect(result, isEmpty);
      expect(service.watchCalls, 1);
    });

    test('accepts a free method without optional fields', () async {
      service.methods = [
        createCustomerDeliveryMethod(
          id: 'delivery_002',
          name: 'Takeaway',
          deliveryFee: 0,
          estimatedTime: '',
          contactNumber: '',
          orderUrl: '',
        ),
      ];

      final result = await repository
          .watchAvailableDeliveryMethods('restaurant_001')
          .first;

      expect(result.length, 1);
      expect(result.single.name, 'Takeaway');
      expect(result.single.isFreeDelivery, isTrue);
      expect(result.single.hasValidDetails, isTrue);
      expect(result.single.estimatedTime, isEmpty);
      expect(result.single.contactNumber, isEmpty);
      expect(result.single.orderUrl, isEmpty);
    });
  });

  group('DeliveryMethodRepository - Sorting and Data Protection', () {
    test('sorts delivery methods alphabetically ignoring case', () async {
      service.methods = [
        createCustomerDeliveryMethod(id: 'delivery_003', name: 'Takeaway'),
        createCustomerDeliveryMethod(
          id: 'delivery_001',
          name: 'express delivery',
        ),
        createCustomerDeliveryMethod(
          id: 'delivery_002',
          name: 'Standard Home Delivery',
        ),
      ];

      final result = await repository
          .watchAvailableDeliveryMethods('restaurant_001')
          .first;

      expect(result.map((method) => method.name).toList(), [
        'express delivery',
        'Standard Home Delivery',
        'Takeaway',
      ]);
    });

    test('sorts matching method names by document ID', () async {
      service.methods = [
        createCustomerDeliveryMethod(id: 'delivery_003', name: 'Home Delivery'),
        createCustomerDeliveryMethod(id: 'delivery_001', name: 'home delivery'),
        createCustomerDeliveryMethod(id: 'delivery_002', name: 'Home Delivery'),
      ];

      final result = await repository
          .watchAvailableDeliveryMethods('restaurant_001')
          .first;

      expect(result.map((method) => method.id).toList(), [
        'delivery_001',
        'delivery_002',
        'delivery_003',
      ]);
    });

    test('does not modify the original service list', () async {
      service.methods = [
        createCustomerDeliveryMethod(id: 'delivery_002', name: 'Takeaway'),
        createCustomerDeliveryMethod(
          id: 'delivery_001',
          name: 'Express Delivery',
        ),
        createCustomerDeliveryMethod(id: 'delivery_003', isAvailable: false),
      ];

      final originalIds = service.methods.map((method) => method.id).toList();

      final result = await repository
          .watchAvailableDeliveryMethods('restaurant_001')
          .first;

      expect(result.length, 2);

      expect(service.methods.map((method) => method.id).toList(), originalIds);

      expect(service.methods.length, 3);
    });

    test('returns an unmodifiable delivery methods list', () async {
      service.methods = [createCustomerDeliveryMethod()];

      final result = await repository
          .watchAvailableDeliveryMethods('restaurant_001')
          .first;

      expect(
        () => result.add(createCustomerDeliveryMethod(id: 'delivery_002')),
        throwsUnsupportedError,
      );

      expect(() => result.clear(), throwsUnsupportedError);

      expect(result.length, 1);
    });
  });

  group('DeliveryMethodRepository - Stream Updates', () {
    test('filters and processes successive real-time updates', () async {
      final controller = StreamController<List<DeliveryMethodModel>>();

      service.customStream = controller.stream;

      addTearDown(() async {
        if (!controller.isClosed) {
          await controller.close();
        }
      });

      final standardDelivery = createCustomerDeliveryMethod();

      final takeaway = createCustomerDeliveryMethod(
        id: 'delivery_002',
        name: 'Takeaway',
        deliveryFee: 0,
      );

      final otherRestaurantMethod = createCustomerDeliveryMethod(
        id: 'delivery_003',
        restaurantId: 'restaurant_002',
        name: 'Express Delivery',
      );

      final stream = repository
          .watchAvailableDeliveryMethods('restaurant_001')
          .map((methods) => methods.map((method) => method.id).toList());

      final expectation = expectLater(
        stream,
        emitsInOrder([
          ['delivery_001', 'delivery_002'],
          ['delivery_002'],
          ['delivery_001', 'delivery_002'],
          emitsDone,
        ]),
      );

      // Initial delivery methods.
      controller.add([standardDelivery, takeaway, otherRestaurantMethod]);

      // Administrator disables Standard Home Delivery.
      controller.add([
        standardDelivery.copyWith(isAvailable: false),
        takeaway,
        otherRestaurantMethod,
      ]);

      // Administrator enables Standard Home Delivery again.
      controller.add([
        standardDelivery.copyWith(isAvailable: true),
        takeaway,
        otherRestaurantMethod,
      ]);

      await controller.close();

      await expectation;

      expect(service.watchCalls, 1);
      expect(service.lastRestaurantId, 'restaurant_001');
    });

    test('propagates service stream errors', () async {
      final error = StateError('Unable to load delivery methods.');

      service.customStream = Stream<List<DeliveryMethodModel>>.error(error);

      await expectLater(
        repository.watchAvailableDeliveryMethods('restaurant_001'),
        emitsInOrder([emitsError(same(error)), emitsDone]),
      );

      expect(service.watchCalls, 1);
    });
  });
}
