import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/restaurant_model.dart';
import 'package:dine_go/repositories/admin_restaurant_repository.dart';
import 'package:dine_go/viewmodels/admin_restaurant_viewmodel.dart';

// Fake repository for testing without Firebase.
class FakeAdminRestaurantRepository implements AdminRestaurantRepository {
  final StreamController<List<RestaurantModel>> restaurantController =
      StreamController<List<RestaurantModel>>.broadcast();

  final List<RestaurantModel> createdRestaurants = [];
  final List<RestaurantModel> updatedRestaurants = [];

  int watchCount = 0;
  int createCallCount = 0;
  int statusUpdateCount = 0;

  String? statusRestaurantId;
  bool? updatedActiveStatus;

  Object? operationError;

  Completer<String>? pendingCreate;

  @override
  Stream<List<RestaurantModel>> watchRestaurants() {
    watchCount++;

    return restaurantController.stream;
  }

  @override
  Future<RestaurantModel?> getRestaurantById(String restaurantId) async {
    return null;
  }

  // Simulate a restaurant creation operation.
  @override
  Future<String> createRestaurant(RestaurantModel restaurant) async {
    createCallCount++;

    final error = operationError;

    if (error != null) {
      throw error;
    }

    createdRestaurants.add(restaurant);

    final pending = pendingCreate;

    if (pending != null) {
      return pending.future;
    }

    return 'generated_restaurant_id';
  }

  // Simulate a restaurant update operation.
  @override
  Future<void> updateRestaurant(RestaurantModel restaurant) async {
    final error = operationError;

    if (error != null) {
      throw error;
    }

    updatedRestaurants.add(restaurant);
  }

  // Simulate activation and deactivation.
  @override
  Future<void> setRestaurantActive({
    required String restaurantId,
    required bool isActive,
  }) async {
    final error = operationError;

    if (error != null) {
      throw error;
    }

    statusRestaurantId = restaurantId;
    updatedActiveStatus = isActive;

    statusUpdateCount++;
  }

  @override
  Future<void> deactivateRestaurant(String restaurantId) async {
    await setRestaurantActive(restaurantId: restaurantId, isActive: false);
  }

  @override
  Future<void> reactivateRestaurant(String restaurantId) async {
    await setRestaurantActive(restaurantId: restaurantId, isActive: true);
  }

  // Release the stream controller.
  Future<void> dispose() async {
    await restaurantController.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }
}

// Create reusable restaurant test data.
RestaurantModel createTestRestaurant({
  String id = 'restaurant_001',
  String name = 'DineGo Restaurant',
  String category = 'Sri Lankan',
  String address = 'Colombo, Sri Lanka',
  bool isActive = true,
}) {
  return RestaurantModel(
    id: id,
    name: name,
    description: 'A sample restaurant for testing.',
    category: category,
    address: address,
    latitude: 6.9271,
    longitude: 79.8612,
    rating: 0.0,
    reviewCount: 0,
    imageUrl: '',
    isActive: isActive,
  );
}

void main() {
  late FakeAdminRestaurantRepository fakeRepository;

  late AdminRestaurantViewModel viewModel;

  late RestaurantModel restaurantOne;
  late RestaurantModel restaurantTwo;
  late RestaurantModel restaurantThree;

  late bool viewModelDisposed;

  // Send simulated real-time data to the ViewModel.
  Future<void> emitRestaurants(List<RestaurantModel> restaurants) async {
    fakeRepository.restaurantController.add(restaurants);

    await Future<void>.delayed(Duration.zero);
  }

  Future<void> emitSampleRestaurants() async {
    await emitRestaurants([restaurantOne, restaurantTwo, restaurantThree]);
  }

  setUp(() {
    fakeRepository = FakeAdminRestaurantRepository();

    viewModel = AdminRestaurantViewModel(repository: fakeRepository);

    viewModelDisposed = false;

    restaurantOne = createTestRestaurant(
      id: 'restaurant_001',
      name: 'Colombo Kitchen',
      category: 'Sri Lankan',
      address: 'Colombo, Sri Lanka',
    );

    restaurantTwo = createTestRestaurant(
      id: 'restaurant_002',
      name: 'Spice Garden',
      category: 'Indian',
      address: 'Kandy, Sri Lanka',
    );

    restaurantThree = createTestRestaurant(
      id: 'restaurant_003',
      name: 'Jaffna Food House',
      category: 'Sri Lankan',
      address: 'Jaffna, Sri Lanka',
      isActive: false,
    );
  });

  tearDown(() async {
    if (!viewModelDisposed) {
      viewModel.dispose();
    }

    await fakeRepository.dispose();
  });

  group('AdminRestaurantViewModel - Loading State', () {
    // TC01
    test('Initial state is loading', () {
      expect(viewModel.isLoading, isTrue);
      expect(viewModel.isBusy, isFalse);
      expect(viewModel.restaurants, isEmpty);
      expect(viewModel.loadError, isNull);
      expect(viewModel.errorMessage, isNull);
      expect(viewModel.successMessage, isNull);
      expect(fakeRepository.watchCount, 1);
    });

    // TC02
    test('Loads restaurants and calculates statistics', () async {
      await emitSampleRestaurants();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.hasRestaurants, isTrue);

      expect(viewModel.totalRestaurants, 3);
      expect(viewModel.activeRestaurants, 2);
      expect(viewModel.inactiveRestaurants, 1);
      expect(viewModel.loadError, isNull);
    });

    // TC03
    test('Handles an empty restaurant list', () async {
      await emitRestaurants([]);

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.hasRestaurants, isFalse);

      expect(viewModel.totalRestaurants, 0);
      expect(viewModel.activeRestaurants, 0);
      expect(viewModel.inactiveRestaurants, 0);
      expect(viewModel.filteredRestaurants, isEmpty);
    });

    // TC04
    test('Processes real-time restaurant updates', () async {
      await emitRestaurants([restaurantOne]);

      expect(viewModel.totalRestaurants, 1);

      await emitSampleRestaurants();

      expect(viewModel.totalRestaurants, 3);
      expect(viewModel.activeRestaurants, 2);
      expect(viewModel.inactiveRestaurants, 1);
    });

    // TC05
    test('Displays a friendly database loading error', () async {
      fakeRepository.restaurantController.addError(
        FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
      );

      await Future<void>.delayed(Duration.zero);

      expect(viewModel.isLoading, isFalse);

      expect(
        viewModel.loadError,
        'The database is currently unavailable. '
        'Please try again.',
      );
    });

    // TC06
    test('Refreshes restaurant data after a loading error', () async {
      fakeRepository.restaurantController.addError(
        StateError('Loading failed'),
      );

      await Future<void>.delayed(Duration.zero);

      expect(viewModel.loadError, isNotNull);

      viewModel.refreshRestaurants();

      expect(viewModel.isLoading, isTrue);
      expect(viewModel.loadError, isNull);
      expect(fakeRepository.watchCount, 2);

      await emitSampleRestaurants();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.totalRestaurants, 3);
      expect(viewModel.loadError, isNull);
    });

    // TC07
    test('Restaurant list cannot be modified externally', () async {
      await emitSampleRestaurants();

      expect(() => viewModel.restaurants.clear(), throwsUnsupportedError);

      expect(viewModel.totalRestaurants, 3);
    });
  });

  group('AdminRestaurantViewModel - Search Operations', () {
    setUp(() async {
      await emitSampleRestaurants();
    });

    // TC08
    test('Searches restaurants by name', () {
      viewModel.setSearchQuery('Spice Garden');

      expect(viewModel.filteredRestaurants.length, 1);

      expect(viewModel.filteredRestaurants.first.id, 'restaurant_002');
    });

    // TC09
    test('Searches restaurants by category', () {
      viewModel.setSearchQuery('Indian');

      expect(viewModel.filteredRestaurants.length, 1);

      expect(viewModel.filteredRestaurants.first.category, 'Indian');
    });

    // TC10
    test('Searches restaurants by address', () {
      viewModel.setSearchQuery('Kandy');

      expect(viewModel.filteredRestaurants.length, 1);

      expect(viewModel.filteredRestaurants.first.id, 'restaurant_002');
    });

    // TC11
    test('Search ignores case and surrounding whitespace', () {
      viewModel.setSearchQuery('  SPICE GARDEN  ');

      expect(viewModel.filteredRestaurants.length, 1);

      expect(viewModel.filteredRestaurants.first.name, 'Spice Garden');
    });

    // TC12
    test('Returns an empty list when no restaurant matches', () {
      viewModel.setSearchQuery('Nonexistent Restaurant');

      expect(viewModel.filteredRestaurants, isEmpty);

      expect(viewModel.hasRestaurants, isTrue);

      expect(viewModel.totalRestaurants, 3);
    });
  });

  group('AdminRestaurantViewModel - Filter Operations', () {
    setUp(() async {
      await emitSampleRestaurants();
    });

    // TC13
    test('Filters active restaurants', () {
      viewModel.setFilter(AdminRestaurantFilter.active);

      final result = viewModel.filteredRestaurants;

      expect(result.length, 2);

      expect(result.every((restaurant) => restaurant.isActive), isTrue);
    });

    // TC14
    test('Filters inactive restaurants', () {
      viewModel.setFilter(AdminRestaurantFilter.inactive);

      final result = viewModel.filteredRestaurants;

      expect(result.length, 1);
      expect(result.first.isActive, isFalse);

      expect(result.first.id, 'restaurant_003');
    });

    // TC15
    test('All filter displays all restaurants', () {
      viewModel.setFilter(AdminRestaurantFilter.active);

      viewModel.setFilter(AdminRestaurantFilter.all);

      expect(viewModel.filteredRestaurants.length, 3);
    });

    // TC16
    test('Combines restaurant search and status filter', () {
      viewModel.setSearchQuery('Sri Lankan');

      viewModel.setFilter(AdminRestaurantFilter.inactive);

      final result = viewModel.filteredRestaurants;

      expect(result.length, 1);

      expect(result.first.name, 'Jaffna Food House');

      expect(result.first.isActive, isFalse);
    });

    // TC17
    test('Clears search while preserving the status filter', () {
      viewModel.setSearchQuery('Nonexistent');

      viewModel.setFilter(AdminRestaurantFilter.active);

      expect(viewModel.filteredRestaurants, isEmpty);

      viewModel.clearSearch();

      expect(viewModel.searchQuery, isEmpty);

      expect(viewModel.selectedFilter, AdminRestaurantFilter.active);

      expect(viewModel.filteredRestaurants.length, 2);
    });

    // TC18
    test('Resets both restaurant search and status filter', () {
      viewModel.setSearchQuery('Indian');

      viewModel.setFilter(AdminRestaurantFilter.inactive);

      viewModel.resetFilters();

      expect(viewModel.searchQuery, isEmpty);

      expect(viewModel.selectedFilter, AdminRestaurantFilter.all);

      expect(viewModel.filteredRestaurants.length, 3);
    });
  });

  group('AdminRestaurantViewModel - Management Operations', () {
    // TC19
    test('Creates a restaurant successfully', () async {
      final restaurant = createTestRestaurant(id: '');

      final success = await viewModel.createRestaurant(restaurant);

      expect(success, isTrue);
      expect(viewModel.isBusy, isFalse);
      expect(viewModel.errorMessage, isNull);

      expect(viewModel.successMessage, 'Restaurant added successfully.');

      expect(fakeRepository.createdRestaurants.length, 1);

      expect(fakeRepository.createdRestaurants.first, same(restaurant));
    });

    // TC20
    test('Updates a restaurant successfully', () async {
      final restaurant = createTestRestaurant(name: 'Updated Restaurant');

      final success = await viewModel.updateRestaurant(restaurant);

      expect(success, isTrue);
      expect(viewModel.isBusy, isFalse);

      expect(viewModel.successMessage, 'Restaurant updated successfully.');

      expect(fakeRepository.updatedRestaurants.length, 1);

      expect(
        fakeRepository.updatedRestaurants.first.name,
        'Updated Restaurant',
      );
    });

    // TC21
    test('Deactivates a restaurant successfully', () async {
      final success = await viewModel.deactivateRestaurant('restaurant_001');

      expect(success, isTrue);

      expect(fakeRepository.statusRestaurantId, 'restaurant_001');

      expect(fakeRepository.updatedActiveStatus, isFalse);

      expect(viewModel.successMessage, 'Restaurant deactivated successfully.');
    });

    // TC22
    test('Reactivates a restaurant successfully', () async {
      final success = await viewModel.reactivateRestaurant('restaurant_003');

      expect(success, isTrue);

      expect(fakeRepository.statusRestaurantId, 'restaurant_003');

      expect(fakeRepository.updatedActiveStatus, isTrue);

      expect(viewModel.successMessage, 'Restaurant reactivated successfully.');
    });

    // TC23
    test('Updates the restaurant activation status', () async {
      final success = await viewModel.setRestaurantActive(
        restaurantId: 'restaurant_001',
        isActive: false,
      );

      expect(success, isTrue);
      expect(fakeRepository.statusUpdateCount, 1);
      expect(fakeRepository.updatedActiveStatus, isFalse);
      expect(viewModel.isBusy, isFalse);
    });
  });

  group('AdminRestaurantViewModel - Error Handling', () {
    // TC24
    test('Displays repository validation errors', () async {
      fakeRepository.operationError = ArgumentError(
        'Restaurant name is required.',
      );

      final success = await viewModel.createRestaurant(
        createTestRestaurant(name: ''),
      );

      expect(success, isFalse);

      expect(viewModel.errorMessage, 'Restaurant name is required.');

      expect(viewModel.successMessage, isNull);
      expect(viewModel.isBusy, isFalse);
      expect(fakeRepository.createdRestaurants, isEmpty);
    });

    // TC25
    test('Handles Firebase permission denied errors', () async {
      fakeRepository.operationError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );

      final success = await viewModel.createRestaurant(createTestRestaurant());

      expect(success, isFalse);

      expect(
        viewModel.errorMessage,
        'You do not have permission to '
        'perform this operation.',
      );

      expect(viewModel.successMessage, isNull);
      expect(viewModel.isBusy, isFalse);
    });

    // TC26
    test('Handles unexpected operation errors', () async {
      fakeRepository.operationError = StateError('Unexpected database failure');

      final success = await viewModel.updateRestaurant(restaurantOne);

      expect(success, isFalse);

      expect(viewModel.errorMessage, 'Something went wrong. Please try again.');

      expect(viewModel.successMessage, isNull);
      expect(viewModel.isBusy, isFalse);
      expect(fakeRepository.updatedRestaurants, isEmpty);
    });

    // TC27
    test('Clears both success and error messages', () async {
      await viewModel.createRestaurant(createTestRestaurant());

      expect(viewModel.successMessage, isNotNull);

      viewModel.clearMessages();

      expect(viewModel.successMessage, isNull);
      expect(viewModel.errorMessage, isNull);

      fakeRepository.operationError = ArgumentError('Invalid restaurant data.');

      await viewModel.createRestaurant(createTestRestaurant());

      expect(viewModel.errorMessage, isNotNull);

      viewModel.clearMessages();

      expect(viewModel.errorMessage, isNull);
      expect(viewModel.successMessage, isNull);
    });
  });

  group('AdminRestaurantViewModel - State Management', () {
    // TC28
    test('Prevents duplicate operations while busy', () async {
      final completer = Completer<String>();

      fakeRepository.pendingCreate = completer;

      final firstOperation = viewModel.createRestaurant(createTestRestaurant());

      expect(viewModel.isBusy, isTrue);

      final duplicateResult = await viewModel.createRestaurant(
        createTestRestaurant(),
      );

      expect(duplicateResult, isFalse);

      expect(fakeRepository.createCallCount, 1);

      completer.complete('generated_restaurant_id');

      expect(await firstOperation, isTrue);
      expect(viewModel.isBusy, isFalse);
    });

    // TC29
    test('Notifies listeners when operation state changes', () async {
      final busyStates = <bool>[];

      viewModel.addListener(() {
        busyStates.add(viewModel.isBusy);
      });

      final completer = Completer<String>();

      fakeRepository.pendingCreate = completer;

      final operation = viewModel.createRestaurant(createTestRestaurant());

      expect(viewModel.isBusy, isTrue);
      expect(busyStates, contains(true));

      completer.complete('generated_restaurant_id');

      expect(await operation, isTrue);

      expect(viewModel.isBusy, isFalse);
      expect(busyStates.last, isFalse);
    });

    // TC30
    test('Handles disposal during an asynchronous operation', () async {
      final completer = Completer<String>();

      fakeRepository.pendingCreate = completer;

      int notificationCount = 0;

      viewModel.addListener(() {
        notificationCount++;
      });

      final operation = viewModel.createRestaurant(createTestRestaurant());

      expect(viewModel.isBusy, isTrue);

      final notificationsBeforeDispose = notificationCount;

      viewModel.dispose();
      viewModelDisposed = true;

      completer.complete('generated_restaurant_id');

      final result = await operation;

      expect(result, isFalse);

      expect(notificationCount, notificationsBeforeDispose);
    });
  });
}
