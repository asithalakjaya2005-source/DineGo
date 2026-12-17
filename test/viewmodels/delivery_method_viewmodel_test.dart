import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/delivery_method_model.dart';
import 'package:dine_go/repositories/delivery_method_repository.dart';
import 'package:dine_go/viewmodels/delivery_method_viewmodel.dart';

// Fake repository for isolated customer ViewModel testing.
class FakeCustomerDeliveryMethodRepository implements DeliveryMethodRepository {
  final StreamController<List<DeliveryMethodModel>> controller =
      StreamController<List<DeliveryMethodModel>>.broadcast();

  int watchCalls = 0;

  String? lastRestaurantId;

  void emitMethods(List<DeliveryMethodModel> methods) {
    controller.add(methods);
  }

  void emitError(Object error) {
    controller.addError(error);
  }

  @override
  Stream<List<DeliveryMethodModel>> watchAvailableDeliveryMethods(
    String restaurantId,
  ) {
    watchCalls++;

    lastRestaurantId = restaurantId;

    return controller.stream;
  }

  Future<void> dispose() async {
    if (!controller.isClosed) {
      await controller.close();
    }
  }
}

// Create reusable customer delivery method test data.
DeliveryMethodModel createCustomerViewModelDeliveryMethod({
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

// Allow asynchronous stream events to complete.
Future<void> flushCustomerDeliveryMethodEvents() async {
  await Future<void>.delayed(Duration.zero);
}

void main() {
  late FakeCustomerDeliveryMethodRepository repository;

  late DeliveryMethodViewModel viewModel;

  late DeliveryMethodModel standardDelivery;

  late DeliveryMethodModel takeaway;

  late DeliveryMethodModel expressDelivery;

  bool viewModelDisposed = false;

  Future<void> loadTestMethods() async {
    repository.emitMethods([takeaway, standardDelivery, expressDelivery]);

    await flushCustomerDeliveryMethodEvents();
  }

  setUp(() {
    repository = FakeCustomerDeliveryMethodRepository();

    viewModelDisposed = false;

    standardDelivery = createCustomerViewModelDeliveryMethod();

    takeaway = createCustomerViewModelDeliveryMethod(
      id: 'delivery_002',
      name: 'Takeaway',
      description: 'Collect food directly from the restaurant.',
      deliveryFee: 0,
      estimatedTime: '15-20 minutes',
      contactNumber: '',
      orderUrl: '',
    );

    expressDelivery = createCustomerViewModelDeliveryMethod(
      id: 'delivery_003',
      name: 'Express Delivery',
      description: 'Fast express delivery service.',
      deliveryFee: 500,
      estimatedTime: '10-20 minutes',
      isAvailable: false,
    );

    viewModel = DeliveryMethodViewModel(
      restaurantId: 'restaurant_001',
      repository: repository,
    );
  });

  tearDown(() async {
    if (!viewModelDisposed) {
      viewModel.dispose();
    }

    await repository.dispose();
  });

  group('DeliveryMethodViewModel - Loading and State', () {
    test('initializes with the correct loading state', () {
      expect(viewModel.isLoading, isTrue);
      expect(viewModel.hasError, isFalse);
      expect(viewModel.errorMessage, isNull);
      expect(viewModel.deliveryMethods, isEmpty);
      expect(viewModel.hasDeliveryMethods, isFalse);
      expect(viewModel.totalDeliveryMethods, 0);
      expect(viewModel.freeDeliveryMethods, 0);
      expect(viewModel.hasFreeDelivery, isFalse);
      expect(repository.watchCalls, 1);
      expect(repository.lastRestaurantId, 'restaurant_001');
    });

    test('loads available delivery methods successfully', () async {
      await loadTestMethods();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.hasError, isFalse);
      expect(viewModel.errorMessage, isNull);
      expect(viewModel.hasDeliveryMethods, isTrue);
      expect(viewModel.deliveryMethods.length, 2);

      expect(
        viewModel.deliveryMethods.map((method) => method.id),
        containsAll([standardDelivery.id, takeaway.id]),
      );
    });

    test('handles an empty delivery method list', () async {
      repository.emitMethods([]);

      await flushCustomerDeliveryMethodEvents();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.hasError, isFalse);
      expect(viewModel.hasDeliveryMethods, isFalse);
      expect(viewModel.deliveryMethods, isEmpty);
      expect(viewModel.totalDeliveryMethods, 0);
      expect(viewModel.freeDeliveryMethods, 0);
    });

    test('returns an unmodifiable delivery methods list', () async {
      await loadTestMethods();

      final methods = viewModel.deliveryMethods;

      expect(() => methods.add(expressDelivery), throwsUnsupportedError);

      expect(() => methods.clear(), throwsUnsupportedError);

      expect(viewModel.deliveryMethods.length, 2);
    });

    test('trims restaurant ID before loading methods', () {
      final localRepository = FakeCustomerDeliveryMethodRepository();

      final localViewModel = DeliveryMethodViewModel(
        restaurantId: '  restaurant_001  ',
        repository: localRepository,
      );

      addTearDown(() async {
        localViewModel.dispose();
        await localRepository.dispose();
      });

      expect(localRepository.watchCalls, 1);

      expect(localRepository.lastRestaurantId, 'restaurant_001');
    });

    for (final invalidId in ['', '   ', '.', '..', 'a/b']) {
      test('rejects invalid restaurant ID: "$invalidId"', () {
        final localRepository = FakeCustomerDeliveryMethodRepository();

        final localViewModel = DeliveryMethodViewModel(
          restaurantId: invalidId,
          repository: localRepository,
        );

        addTearDown(() async {
          localViewModel.dispose();
          await localRepository.dispose();
        });

        expect(localViewModel.isLoading, isFalse);
        expect(localViewModel.hasError, isTrue);
        expect(localViewModel.errorMessage, isNotNull);
        expect(localViewModel.deliveryMethods, isEmpty);
        expect(localRepository.watchCalls, 0);
      });
    }
  });

  group('DeliveryMethodViewModel - Filtering and Sorting', () {
    test('excludes unavailable delivery methods', () async {
      await loadTestMethods();

      expect(viewModel.deliveryMethods.length, 2);

      expect(
        viewModel.deliveryMethods.every((method) => method.isAvailable),
        isTrue,
      );

      expect(
        viewModel.deliveryMethods.any(
          (method) => method.id == expressDelivery.id,
        ),
        isFalse,
      );
    });

    test('excludes methods belonging to other restaurants', () async {
      repository.emitMethods([
        standardDelivery,
        takeaway,
        createCustomerViewModelDeliveryMethod(
          id: 'delivery_004',
          restaurantId: 'restaurant_002',
          name: 'Other Restaurant Delivery',
        ),
      ]);

      await flushCustomerDeliveryMethodEvents();

      expect(viewModel.deliveryMethods.length, 2);

      expect(
        viewModel.deliveryMethods.every(
          (method) => method.restaurantId == 'restaurant_001',
        ),
        isTrue,
      );
    });

    test('excludes delivery methods with invalid details', () async {
      repository.emitMethods([
        standardDelivery,
        createCustomerViewModelDeliveryMethod(id: 'delivery_004', name: ''),
        createCustomerViewModelDeliveryMethod(
          id: 'delivery_005',
          deliveryFee: -100,
        ),
        createCustomerViewModelDeliveryMethod(
          id: 'delivery_006',
          contactNumber: '123',
        ),
        createCustomerViewModelDeliveryMethod(
          id: 'delivery_007',
          orderUrl: 'ftp://example.com',
        ),
      ]);

      await flushCustomerDeliveryMethodEvents();

      expect(viewModel.deliveryMethods.length, 1);

      expect(viewModel.deliveryMethods.single.id, standardDelivery.id);
    });

    test('sorts delivery methods alphabetically ignoring case', () async {
      repository.emitMethods([
        takeaway,
        standardDelivery,
        expressDelivery.copyWith(name: 'express delivery', isAvailable: true),
      ]);

      await flushCustomerDeliveryMethodEvents();

      expect(viewModel.deliveryMethods.map((method) => method.name).toList(), [
        'express delivery',
        'Standard Home Delivery',
        'Takeaway',
      ]);
    });

    test('sorts matching delivery method names by ID', () async {
      repository.emitMethods([
        createCustomerViewModelDeliveryMethod(
          id: 'delivery_003',
          name: 'Home Delivery',
        ),
        createCustomerViewModelDeliveryMethod(
          id: 'delivery_001',
          name: 'home delivery',
        ),
        createCustomerViewModelDeliveryMethod(
          id: 'delivery_002',
          name: 'Home Delivery',
        ),
      ]);

      await flushCustomerDeliveryMethodEvents();

      expect(viewModel.deliveryMethods.map((method) => method.id).toList(), [
        'delivery_001',
        'delivery_002',
        'delivery_003',
      ]);
    });

    test('filters mixed valid and invalid delivery methods', () async {
      repository.emitMethods([
        takeaway,
        expressDelivery,
        standardDelivery,
        createCustomerViewModelDeliveryMethod(
          id: 'delivery_004',
          restaurantId: 'restaurant_002',
        ),
        createCustomerViewModelDeliveryMethod(
          id: 'delivery_005',
          deliveryFee: double.nan,
        ),
      ]);

      await flushCustomerDeliveryMethodEvents();

      expect(viewModel.deliveryMethods.length, 2);

      expect(
        viewModel.deliveryMethods.every(
          (method) =>
              method.restaurantId == 'restaurant_001' &&
              method.isAvailable &&
              method.hasValidDetails,
        ),
        isTrue,
      );
    });
  });

  group('DeliveryMethodViewModel - Delivery Statistics', () {
    test('calculates available and free delivery counts', () async {
      await loadTestMethods();

      expect(viewModel.totalDeliveryMethods, 2);
      expect(viewModel.freeDeliveryMethods, 1);
      expect(viewModel.hasFreeDelivery, isTrue);
    });

    test('separates free and paid delivery methods', () async {
      await loadTestMethods();

      expect(viewModel.freeMethods.length, 1);
      expect(viewModel.paidMethods.length, 1);

      expect(viewModel.freeMethods.single.id, takeaway.id);

      expect(viewModel.paidMethods.single.id, standardDelivery.id);
    });

    test('handles delivery methods without free options', () async {
      repository.emitMethods([
        standardDelivery,
        expressDelivery.copyWith(isAvailable: true),
      ]);

      await flushCustomerDeliveryMethodEvents();

      expect(viewModel.totalDeliveryMethods, 2);
      expect(viewModel.freeDeliveryMethods, 0);
      expect(viewModel.hasFreeDelivery, isFalse);
      expect(viewModel.freeMethods, isEmpty);
      expect(viewModel.paidMethods.length, 2);
    });

    test('excludes unavailable free methods from statistics', () async {
      repository.emitMethods([
        standardDelivery,
        takeaway.copyWith(isAvailable: false),
      ]);

      await flushCustomerDeliveryMethodEvents();

      expect(viewModel.totalDeliveryMethods, 1);
      expect(viewModel.freeDeliveryMethods, 0);
      expect(viewModel.hasFreeDelivery, isFalse);
      expect(viewModel.freeMethods, isEmpty);
    });
  });

  group('DeliveryMethodViewModel - Real-Time Updates', () {
    test('updates delivery fee and estimated time from stream', () async {
      await loadTestMethods();

      final updatedMethod = standardDelivery.copyWith(
        deliveryFee: 400,
        estimatedTime: '20-30 minutes',
      );

      repository.emitMethods([updatedMethod, takeaway]);

      await flushCustomerDeliveryMethodEvents();

      final updated = viewModel.deliveryMethods.firstWhere(
        (method) => method.id == standardDelivery.id,
      );

      expect(updated.deliveryFee, 400);
      expect(updated.formattedDeliveryFee, 'LKR 400.00');
      expect(updated.estimatedTime, '20-30 minutes');
      expect(viewModel.totalDeliveryMethods, 2);
      expect(repository.watchCalls, 1);
    });

    test('handles real-time disable and enable updates', () async {
      await loadTestMethods();

      repository.emitMethods([
        standardDelivery.copyWith(isAvailable: false),
        takeaway,
      ]);

      await flushCustomerDeliveryMethodEvents();

      expect(viewModel.totalDeliveryMethods, 1);

      expect(viewModel.deliveryMethods.single.id, takeaway.id);

      expect(viewModel.freeDeliveryMethods, 1);

      repository.emitMethods([
        standardDelivery.copyWith(isAvailable: true),
        takeaway,
      ]);

      await flushCustomerDeliveryMethodEvents();

      expect(viewModel.totalDeliveryMethods, 2);
      expect(viewModel.freeDeliveryMethods, 1);

      expect(
        viewModel.deliveryMethods.any(
          (method) => method.id == standardDelivery.id,
        ),
        isTrue,
      );

      expect(repository.watchCalls, 1);
    });

    test('updates state when all delivery methods are removed', () async {
      await loadTestMethods();

      expect(viewModel.hasDeliveryMethods, isTrue);

      repository.emitMethods([]);

      await flushCustomerDeliveryMethodEvents();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.hasDeliveryMethods, isFalse);
      expect(viewModel.totalDeliveryMethods, 0);
      expect(viewModel.freeDeliveryMethods, 0);
      expect(viewModel.hasFreeDelivery, isFalse);
      expect(viewModel.hasError, isFalse);
    });
  });

  group('DeliveryMethodViewModel - Error Handling', () {
    test('handles Firestore permission-denied errors', () async {
      await loadTestMethods();

      repository.emitError(
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'Permission denied.',
        ),
      );

      await flushCustomerDeliveryMethodEvents();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.hasError, isTrue);
      expect(viewModel.deliveryMethods, isEmpty);

      expect(
        viewModel.errorMessage,
        'Delivery methods are currently unavailable for this restaurant.',
      );
    });

    test('handles Firestore unavailable errors', () async {
      repository.emitError(
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'unavailable',
          message: 'Database unavailable.',
        ),
      );

      await flushCustomerDeliveryMethodEvents();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.hasError, isTrue);

      expect(
        viewModel.errorMessage,
        'Unable to connect to the database. Please try again.',
      );

      expect(viewModel.deliveryMethods, isEmpty);
    });

    test('handles unauthenticated session errors', () async {
      repository.emitError(
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'unauthenticated',
          message: 'Authentication required.',
        ),
      );

      await flushCustomerDeliveryMethodEvents();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.hasError, isTrue);

      expect(
        viewModel.errorMessage,
        'Your session has expired. Please sign in again.',
      );

      expect(viewModel.deliveryMethods, isEmpty);
    });

    test('handles unexpected repository errors', () async {
      await loadTestMethods();

      repository.emitError(StateError('Unexpected database error.'));

      await flushCustomerDeliveryMethodEvents();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.hasError, isTrue);
      expect(viewModel.errorMessage, isNotNull);
      expect(viewModel.deliveryMethods, isEmpty);
      expect(viewModel.totalDeliveryMethods, 0);
      expect(viewModel.freeDeliveryMethods, 0);
    });

    test('handles unexpected stream closure', () async {
      await loadTestMethods();

      await repository.controller.close();

      await flushCustomerDeliveryMethodEvents();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.hasError, isTrue);
      expect(viewModel.errorMessage, isNotNull);
      expect(viewModel.deliveryMethods, isEmpty);
    });
  });

  group('DeliveryMethodViewModel - Refresh and Lifecycle', () {
    test('refreshes the delivery method subscription', () async {
      await loadTestMethods();

      expect(repository.watchCalls, 1);

      viewModel.refresh();

      await flushCustomerDeliveryMethodEvents();

      expect(repository.watchCalls, 2);
      expect(viewModel.isLoading, isTrue);
      expect(viewModel.deliveryMethods, isEmpty);

      repository.emitMethods([standardDelivery, takeaway]);

      await flushCustomerDeliveryMethodEvents();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.hasError, isFalse);
      expect(viewModel.totalDeliveryMethods, 2);
      expect(viewModel.freeDeliveryMethods, 1);
    });

    test('recovers from repository errors using retry', () async {
      repository.emitError(
        FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
      );

      await flushCustomerDeliveryMethodEvents();

      expect(viewModel.hasError, isTrue);

      viewModel.retry();

      await flushCustomerDeliveryMethodEvents();

      expect(repository.watchCalls, 2);
      expect(viewModel.isLoading, isTrue);
      expect(viewModel.errorMessage, isNull);

      repository.emitMethods([standardDelivery, takeaway]);

      await flushCustomerDeliveryMethodEvents();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.hasError, isFalse);
      expect(viewModel.hasDeliveryMethods, isTrue);
      expect(viewModel.totalDeliveryMethods, 2);
    });

    test('notifies listeners when delivery data changes', () async {
      int notificationCount = 0;

      viewModel.addListener(() {
        notificationCount++;
      });

      await loadTestMethods();

      expect(notificationCount, greaterThan(0));
    });

    test('stops receiving stream updates after disposal', () async {
      await loadTestMethods();

      int notificationCount = 0;

      viewModel.addListener(() {
        notificationCount++;
      });

      viewModel.dispose();

      viewModelDisposed = true;

      repository.emitMethods([takeaway]);

      await flushCustomerDeliveryMethodEvents();

      expect(notificationCount, 0);
      expect(repository.controller.hasListener, isFalse);
    });
  });
}
