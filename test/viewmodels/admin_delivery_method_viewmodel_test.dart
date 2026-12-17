import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/delivery_method_model.dart';
import 'package:dine_go/repositories/admin_delivery_method_repository.dart';
import 'package:dine_go/viewmodels/admin_delivery_method_viewmodel.dart';

// Fake repository for isolated ViewModel testing.
class FakeAdminDeliveryMethodRepository
    implements AdminDeliveryMethodRepository {
  final StreamController<List<DeliveryMethodModel>> controller =
      StreamController<List<DeliveryMethodModel>>.broadcast();

  int watchCalls = 0;
  int getCalls = 0;
  int createCalls = 0;
  int updateCalls = 0;
  int feeUpdateCalls = 0;
  int availabilityCalls = 0;

  String? lastRestaurantId;
  String? lastDeliveryMethodId;

  double? lastDeliveryFee;
  bool? lastAvailability;

  DeliveryMethodModel? returnedMethod;
  DeliveryMethodModel? lastCreatedMethod;
  DeliveryMethodModel? lastUpdatedMethod;

  Object? operationError;

  Completer<void>? pendingOperation;

  void emitMethods(List<DeliveryMethodModel> methods) {
    controller.add(methods);
  }

  void emitError(Object error) {
    controller.addError(error);
  }

  Future<void> _completeOperation() async {
    final pending = pendingOperation;

    if (pending != null) {
      await pending.future;
    }

    final error = operationError;

    if (error != null) {
      throw error;
    }
  }

  @override
  Stream<List<DeliveryMethodModel>> watchDeliveryMethods(String restaurantId) {
    watchCalls++;
    lastRestaurantId = restaurantId;

    return controller.stream;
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

    await _completeOperation();

    return 'generated_delivery_001';
  }

  @override
  Future<void> updateDeliveryMethod(DeliveryMethodModel deliveryMethod) async {
    updateCalls++;

    lastUpdatedMethod = deliveryMethod;

    await _completeOperation();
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

    await _completeOperation();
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

    await _completeOperation();
  }

  @override
  Future<void> enableDeliveryMethod({
    required String restaurantId,
    required String deliveryMethodId,
  }) {
    return setDeliveryMethodAvailability(
      restaurantId: restaurantId,
      deliveryMethodId: deliveryMethodId,
      isAvailable: true,
    );
  }

  @override
  Future<void> disableDeliveryMethod({
    required String restaurantId,
    required String deliveryMethodId,
  }) {
    return setDeliveryMethodAvailability(
      restaurantId: restaurantId,
      deliveryMethodId: deliveryMethodId,
      isAvailable: false,
    );
  }

  Future<void> dispose() async {
    await controller.close();
  }
}

// Create reusable delivery method test data.
DeliveryMethodModel createAdminViewModelDeliveryMethod({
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
Future<void> flushDeliveryMethodEvents() async {
  await Future<void>.delayed(Duration.zero);
}

void main() {
  late FakeAdminDeliveryMethodRepository repository;

  late AdminDeliveryMethodViewModel viewModel;

  late DeliveryMethodModel standardDelivery;

  late DeliveryMethodModel takeaway;

  late DeliveryMethodModel expressDelivery;

  bool viewModelDisposed = false;

  Future<void> loadTestMethods() async {
    repository.emitMethods([takeaway, standardDelivery, expressDelivery]);

    await flushDeliveryMethodEvents();
  }

  setUp(() {
    repository = FakeAdminDeliveryMethodRepository();

    viewModelDisposed = false;

    standardDelivery = createAdminViewModelDeliveryMethod();

    takeaway = createAdminViewModelDeliveryMethod(
      id: 'delivery_002',
      name: 'Takeaway',
      description: 'Collect food directly from the restaurant.',
      deliveryFee: 0,
      estimatedTime: '15-20 minutes',
      contactNumber: '',
      orderUrl: '',
    );

    expressDelivery = createAdminViewModelDeliveryMethod(
      id: 'delivery_003',
      name: 'Express Delivery',
      description: 'Fast express delivery service.',
      deliveryFee: 500,
      estimatedTime: '10-20 minutes',
      isAvailable: false,
    );

    viewModel = AdminDeliveryMethodViewModel(
      restaurantId: 'restaurant_001',
      repository: repository,
    );
  });

  tearDown(() async {
    final pending = repository.pendingOperation;

    if (pending != null && !pending.isCompleted) {
      pending.complete();
      await flushDeliveryMethodEvents();
    }

    if (!viewModelDisposed) {
      viewModel.dispose();
    }

    await repository.dispose();
  });

  group('AdminDeliveryMethodViewModel - Loading and State', () {
    test('initializes with the correct loading state', () {
      expect(viewModel.isLoading, isTrue);
      expect(viewModel.isBusy, isFalse);
      expect(viewModel.deliveryMethods, isEmpty);
      expect(viewModel.loadError, isNull);
      expect(viewModel.totalDeliveryMethods, 0);
      expect(repository.watchCalls, 1);
      expect(repository.lastRestaurantId, 'restaurant_001');
    });

    test('loads delivery methods successfully', () async {
      await loadTestMethods();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.loadError, isNull);
      expect(viewModel.hasDeliveryMethods, isTrue);
      expect(viewModel.canManageDeliveryMethods, isTrue);
      expect(viewModel.deliveryMethods.length, 3);
    });

    test('calculates delivery method statistics correctly', () async {
      await loadTestMethods();

      expect(viewModel.totalDeliveryMethods, 3);
      expect(viewModel.availableDeliveryMethods, 2);
      expect(viewModel.unavailableDeliveryMethods, 1);
      expect(viewModel.freeDeliveryMethods, 1);
    });

    test('handles an empty delivery method list', () async {
      repository.emitMethods([]);

      await flushDeliveryMethodEvents();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.hasDeliveryMethods, isFalse);
      expect(viewModel.totalDeliveryMethods, 0);
      expect(viewModel.availableDeliveryMethods, 0);
      expect(viewModel.unavailableDeliveryMethods, 0);
      expect(viewModel.freeDeliveryMethods, 0);
      expect(viewModel.canManageDeliveryMethods, isTrue);
    });

    test('sorts delivery methods alphabetically', () async {
      await loadTestMethods();

      expect(viewModel.deliveryMethods.map((method) => method.name).toList(), [
        'Express Delivery',
        'Standard Home Delivery',
        'Takeaway',
      ]);
    });

    test('excludes delivery methods from other restaurants', () async {
      repository.emitMethods([
        standardDelivery,
        takeaway,
        createAdminViewModelDeliveryMethod(
          id: 'delivery_004',
          restaurantId: 'restaurant_002',
          name: 'Other Restaurant Delivery',
        ),
      ]);

      await flushDeliveryMethodEvents();

      expect(viewModel.totalDeliveryMethods, 2);

      expect(
        viewModel.deliveryMethods.every(
          (method) => method.restaurantId == 'restaurant_001',
        ),
        isTrue,
      );
    });

    test('updates statistics after real-time stream changes', () async {
      await loadTestMethods();

      repository.emitMethods([
        standardDelivery.copyWith(isAvailable: false),
        takeaway,
        expressDelivery,
      ]);

      await flushDeliveryMethodEvents();

      expect(viewModel.totalDeliveryMethods, 3);
      expect(viewModel.availableDeliveryMethods, 1);
      expect(viewModel.unavailableDeliveryMethods, 2);
      expect(viewModel.freeDeliveryMethods, 1);
    });

    test('excludes unavailable free methods from free count', () async {
      repository.emitMethods([
        standardDelivery,
        takeaway.copyWith(isAvailable: false),
      ]);

      await flushDeliveryMethodEvents();

      expect(viewModel.totalDeliveryMethods, 2);
      expect(viewModel.availableDeliveryMethods, 1);
      expect(viewModel.unavailableDeliveryMethods, 1);
      expect(viewModel.freeDeliveryMethods, 0);
    });
  });

  group('AdminDeliveryMethodViewModel - Search and Filters', () {
    test('searches delivery methods by name', () async {
      await loadTestMethods();

      viewModel.setSearchQuery('Standard');

      expect(viewModel.filteredDeliveryMethods.length, 1);

      expect(viewModel.filteredDeliveryMethods.single.id, standardDelivery.id);
    });

    test('performs case-insensitive search', () async {
      await loadTestMethods();

      viewModel.setSearchQuery('TAKEAWAY');

      expect(viewModel.filteredDeliveryMethods.length, 1);

      expect(viewModel.filteredDeliveryMethods.single.id, takeaway.id);
    });

    test('searches delivery methods using estimated time', () async {
      await loadTestMethods();

      viewModel.setSearchQuery('25-35');

      expect(viewModel.filteredDeliveryMethods.length, 1);

      expect(viewModel.filteredDeliveryMethods.single.id, standardDelivery.id);
    });

    test('returns an empty list for unmatched searches', () async {
      await loadTestMethods();

      viewModel.setSearchQuery('XYZ123');

      expect(viewModel.filteredDeliveryMethods, isEmpty);

      expect(viewModel.totalDeliveryMethods, 3);
    });

    test('clears the search query successfully', () async {
      await loadTestMethods();

      viewModel.setSearchQuery('Takeaway');

      expect(viewModel.filteredDeliveryMethods.length, 1);

      viewModel.clearSearch();

      expect(viewModel.searchQuery, isEmpty);
      expect(viewModel.filteredDeliveryMethods.length, 3);
    });

    test('filters available delivery methods', () async {
      await loadTestMethods();

      viewModel.setFilter(AdminDeliveryMethodFilter.available);

      expect(viewModel.filteredDeliveryMethods.length, 2);

      expect(
        viewModel.filteredDeliveryMethods.every((method) => method.isAvailable),
        isTrue,
      );
    });

    test('filters unavailable delivery methods', () async {
      await loadTestMethods();

      viewModel.setFilter(AdminDeliveryMethodFilter.unavailable);

      expect(viewModel.filteredDeliveryMethods.length, 1);

      expect(viewModel.filteredDeliveryMethods.single.id, expressDelivery.id);
    });

    test('supports combined search and availability filtering', () async {
      await loadTestMethods();

      viewModel.setFilter(AdminDeliveryMethodFilter.available);

      viewModel.setSearchQuery('Express');

      expect(viewModel.filteredDeliveryMethods, isEmpty);

      viewModel.setSearchQuery('Takeaway');

      expect(viewModel.filteredDeliveryMethods.length, 1);

      expect(viewModel.filteredDeliveryMethods.single.id, takeaway.id);
    });

    test('resets search and filters to their default values', () async {
      await loadTestMethods();

      viewModel.setSearchQuery('Express');

      viewModel.setFilter(AdminDeliveryMethodFilter.unavailable);

      viewModel.resetFilters();

      expect(viewModel.searchQuery, isEmpty);

      expect(viewModel.selectedFilter, AdminDeliveryMethodFilter.all);

      expect(viewModel.filteredDeliveryMethods.length, 3);
    });
  });

  group('AdminDeliveryMethodViewModel - Management Operations', () {
    test('creates a new delivery method successfully', () async {
      await loadTestMethods();

      final method = createAdminViewModelDeliveryMethod(
        id: '',
        name: 'Premium Delivery',
        deliveryFee: 600,
      );

      final result = await viewModel.createDeliveryMethod(method);

      expect(result, isTrue);
      expect(repository.createCalls, 1);

      expect(repository.lastCreatedMethod!.name, 'Premium Delivery');

      expect(viewModel.successMessage, 'Delivery method added successfully.');

      expect(viewModel.isBusy, isFalse);
      expect(viewModel.errorMessage, isNull);
    });

    test('updates an existing delivery method successfully', () async {
      await loadTestMethods();

      final updated = standardDelivery.copyWith(
        name: 'Premium Home Delivery',
        estimatedTime: '20-30 minutes',
      );

      final result = await viewModel.updateDeliveryMethod(updated);

      expect(result, isTrue);
      expect(repository.updateCalls, 1);

      expect(repository.lastUpdatedMethod!.id, standardDelivery.id);

      expect(repository.lastUpdatedMethod!.name, 'Premium Home Delivery');

      expect(viewModel.successMessage, 'Delivery method updated successfully.');

      expect(viewModel.isBusy, isFalse);
    });

    test('updates a delivery fee successfully', () async {
      await loadTestMethods();

      final result = await viewModel.updateDeliveryFee(
        deliveryMethodId: standardDelivery.id,
        deliveryFee: 400.50,
      );

      expect(result, isTrue);
      expect(repository.feeUpdateCalls, 1);
      expect(repository.lastDeliveryFee, 400.50);
      expect(repository.lastRestaurantId, 'restaurant_001');

      expect(repository.lastDeliveryMethodId, standardDelivery.id);

      expect(viewModel.successMessage, 'Delivery fee updated successfully.');

      expect(repository.updateCalls, 0);
      expect(viewModel.isBusy, isFalse);
    });

    test('disables an available delivery method', () async {
      await loadTestMethods();

      final result = await viewModel.disableDeliveryMethod(standardDelivery.id);

      expect(result, isTrue);
      expect(repository.availabilityCalls, 1);
      expect(repository.lastAvailability, isFalse);

      expect(repository.lastDeliveryMethodId, standardDelivery.id);

      expect(
        viewModel.successMessage,
        'Delivery method disabled successfully.',
      );
    });

    test('enables an unavailable delivery method', () async {
      await loadTestMethods();

      final result = await viewModel.enableDeliveryMethod(expressDelivery.id);

      expect(result, isTrue);
      expect(repository.availabilityCalls, 1);
      expect(repository.lastAvailability, isTrue);

      expect(repository.lastDeliveryMethodId, expressDelivery.id);

      expect(viewModel.successMessage, 'Delivery method enabled successfully.');
    });

    test('updates availability using the general status method', () async {
      await loadTestMethods();

      final result = await viewModel.setDeliveryMethodAvailability(
        deliveryMethodId: standardDelivery.id,
        isAvailable: false,
      );

      expect(result, isTrue);
      expect(repository.availabilityCalls, 1);
      expect(repository.lastAvailability, isFalse);
      expect(repository.updateCalls, 0);
      expect(repository.feeUpdateCalls, 0);
    });

    test('rejects creation for another restaurant', () async {
      await loadTestMethods();

      final method = createAdminViewModelDeliveryMethod(
        id: '',
        restaurantId: 'restaurant_002',
      );

      final result = await viewModel.createDeliveryMethod(method);

      expect(result, isFalse);
      expect(repository.createCalls, 0);
    });

    test('rejects updates for an unknown delivery method', () async {
      await loadTestMethods();

      final method = createAdminViewModelDeliveryMethod(id: 'unknown_delivery');

      final result = await viewModel.updateDeliveryMethod(method);

      expect(result, isFalse);
      expect(repository.updateCalls, 0);
    });

    test('rejects fee updates for an unknown delivery method', () async {
      await loadTestMethods();

      final result = await viewModel.updateDeliveryFee(
        deliveryMethodId: 'unknown_delivery',
        deliveryFee: 300,
      );

      expect(result, isFalse);
      expect(repository.feeUpdateCalls, 0);
    });

    test('rejects availability updates for an unknown method', () async {
      await loadTestMethods();

      final result = await viewModel.setDeliveryMethodAvailability(
        deliveryMethodId: 'unknown_delivery',
        isAvailable: false,
      );

      expect(result, isFalse);
      expect(repository.availabilityCalls, 0);
    });
  });

  group('AdminDeliveryMethodViewModel - Error Handling', () {
    test('handles repository stream errors', () async {
      await loadTestMethods();

      repository.emitError(
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'Permission denied.',
        ),
      );

      await flushDeliveryMethodEvents();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.loadError, isNotNull);
      expect(viewModel.deliveryMethods, isEmpty);
      expect(viewModel.canManageDeliveryMethods, isFalse);
    });

    test('handles failed delivery method creation', () async {
      await loadTestMethods();

      repository.operationError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unavailable',
        message: 'Database unavailable.',
      );

      final result = await viewModel.createDeliveryMethod(
        createAdminViewModelDeliveryMethod(id: '', name: 'New Delivery'),
      );

      expect(result, isFalse);
      expect(repository.createCalls, 1);
      expect(viewModel.errorMessage, isNotNull);
      expect(viewModel.successMessage, isNull);
      expect(viewModel.isBusy, isFalse);
    });

    test('handles permission errors during fee updates', () async {
      await loadTestMethods();

      repository.operationError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
        message: 'Permission denied.',
      );

      final result = await viewModel.updateDeliveryFee(
        deliveryMethodId: standardDelivery.id,
        deliveryFee: 400,
      );

      expect(result, isFalse);
      expect(repository.feeUpdateCalls, 1);
      expect(viewModel.errorMessage, isNotNull);
      expect(viewModel.successMessage, isNull);
      expect(viewModel.isBusy, isFalse);
    });

    test('clears operation feedback messages', () async {
      await loadTestMethods();

      await viewModel.updateDeliveryFee(
        deliveryMethodId: standardDelivery.id,
        deliveryFee: 400,
      );

      expect(viewModel.successMessage, isNotNull);

      viewModel.clearMessages();

      expect(viewModel.successMessage, isNull);
      expect(viewModel.errorMessage, isNull);

      repository.operationError = StateError('Operation failed.');

      await viewModel.updateDeliveryFee(
        deliveryMethodId: standardDelivery.id,
        deliveryFee: 500,
      );

      expect(viewModel.errorMessage, isNotNull);

      viewModel.clearMessages();

      expect(viewModel.successMessage, isNull);
      expect(viewModel.errorMessage, isNull);
    });

    test('prevents management operations after a loading error', () async {
      repository.emitError(StateError('Unable to load delivery methods.'));

      await flushDeliveryMethodEvents();

      final result = await viewModel.createDeliveryMethod(
        createAdminViewModelDeliveryMethod(id: ''),
      );

      expect(result, isFalse);
      expect(repository.createCalls, 0);
      expect(viewModel.canManageDeliveryMethods, isFalse);
    });
  });

  group('AdminDeliveryMethodViewModel - Refresh and Lifecycle', () {
    test('refreshes the delivery method subscription', () async {
      await loadTestMethods();

      expect(repository.watchCalls, 1);

      viewModel.refresh();

      await flushDeliveryMethodEvents();

      expect(repository.watchCalls, 2);
      expect(viewModel.isLoading, isTrue);

      repository.emitMethods([standardDelivery, takeaway]);

      await flushDeliveryMethodEvents();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.loadError, isNull);
      expect(viewModel.totalDeliveryMethods, 2);
    });

    test('recovers from stream errors after refresh', () async {
      repository.emitError(StateError('Connection failed.'));

      await flushDeliveryMethodEvents();

      expect(viewModel.loadError, isNotNull);

      viewModel.refresh();

      await flushDeliveryMethodEvents();

      repository.emitMethods([standardDelivery]);

      await flushDeliveryMethodEvents();

      expect(viewModel.loadError, isNull);
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.totalDeliveryMethods, 1);
      expect(viewModel.canManageDeliveryMethods, isTrue);
    });

    test('notifies listeners when stream data changes', () async {
      int notificationCount = 0;

      viewModel.addListener(() {
        notificationCount++;
      });

      await loadTestMethods();

      expect(notificationCount, greaterThan(0));
    });

    test('prevents simultaneous management operations', () async {
      await loadTestMethods();

      final completer = Completer<void>();

      repository.pendingOperation = completer;

      final firstOperation = viewModel.updateDeliveryFee(
        deliveryMethodId: standardDelivery.id,
        deliveryFee: 400,
      );

      expect(viewModel.isBusy, isTrue);
      expect(viewModel.canManageDeliveryMethods, isFalse);

      final secondResult = await viewModel.updateDeliveryFee(
        deliveryMethodId: standardDelivery.id,
        deliveryFee: 500,
      );

      expect(secondResult, isFalse);
      expect(repository.feeUpdateCalls, 1);

      completer.complete();

      final firstResult = await firstOperation;

      expect(firstResult, isTrue);
      expect(viewModel.isBusy, isFalse);
      expect(repository.feeUpdateCalls, 1);
    });

    test('stops receiving updates after disposal', () async {
      await loadTestMethods();

      int notificationCount = 0;

      viewModel.addListener(() {
        notificationCount++;
      });

      viewModel.dispose();

      viewModelDisposed = true;

      repository.emitMethods([standardDelivery]);

      await flushDeliveryMethodEvents();

      expect(notificationCount, 0);
    });

    test('handles disposal during a pending operation', () async {
      await loadTestMethods();

      final completer = Completer<void>();

      repository.pendingOperation = completer;

      final operation = viewModel.updateDeliveryFee(
        deliveryMethodId: standardDelivery.id,
        deliveryFee: 400,
      );

      expect(viewModel.isBusy, isTrue);

      viewModel.dispose();

      viewModelDisposed = true;

      completer.complete();

      await expectLater(operation, completes);

      expect(repository.feeUpdateCalls, 1);
    });
  });
}
