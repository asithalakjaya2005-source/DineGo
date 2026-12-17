import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/restaurant_model.dart';
import 'package:dine_go/repositories/admin_restaurant_repository.dart';
import 'package:dine_go/viewmodels/admin_opening_hours_viewmodel.dart';

// Fake repository for testing without connecting to Firebase.
class FakeAdminOpeningHoursRepository implements AdminRestaurantRepository {
  final StreamController<List<RestaurantModel>> restaurantController =
      StreamController<List<RestaurantModel>>.broadcast();

  int watchCount = 0;
  int updateCount = 0;
  int clearCount = 0;

  String? updatedRestaurantId;
  String? clearedRestaurantId;

  String? updatedOpeningTime;
  String? updatedClosingTime;

  Object? watchError;
  Object? updateError;
  Object? clearError;

  Completer<void>? pendingUpdate;

  @override
  Stream<List<RestaurantModel>> watchRestaurants() {
    watchCount++;

    final error = watchError;

    if (error != null) {
      throw error;
    }

    return restaurantController.stream;
  }

  @override
  Future<void> updateOpeningHours({
    required String restaurantId,
    required String openingTime,
    required String closingTime,
  }) async {
    updateCount++;

    updatedRestaurantId = restaurantId;
    updatedOpeningTime = openingTime;
    updatedClosingTime = closingTime;

    final pending = pendingUpdate;

    if (pending != null) {
      await pending.future;
    }

    final error = updateError;

    if (error != null) {
      throw error;
    }
  }

  @override
  Future<void> clearOpeningHours(String restaurantId) async {
    clearCount++;

    clearedRestaurantId = restaurantId;

    final error = clearError;

    if (error != null) {
      throw error;
    }
  }

  void emitRestaurants(List<RestaurantModel> restaurants) {
    restaurantController.add(restaurants);
  }

  void emitError(Object error) {
    restaurantController.addError(error);
  }

  Future<void> dispose() async {
    await restaurantController.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }
}

// Create reusable restaurant test data.
RestaurantModel createOpeningHoursRestaurant({
  String id = 'restaurant_001',
  String name = 'DineGo Test Restaurant',
  String openingTime = '08:00',
  String closingTime = '22:00',
  bool isActive = true,
}) {
  return RestaurantModel(
    id: id,
    name: name,
    description: 'A sample restaurant for testing.',
    category: 'Sri Lankan',
    address: 'Colombo, Sri Lanka',
    latitude: 6.9271,
    longitude: 79.8612,
    rating: 4.5,
    reviewCount: 10,
    imageUrl: '',
    isActive: isActive,
    openingTime: openingTime,
    closingTime: closingTime,
    phoneNumber: '',
    whatsappNumber: '',
    email: '',
    websiteUrl: '',
  );
}

// Allow asynchronous stream events to complete.
Future<void> waitForStream() async {
  await Future<void>.delayed(Duration.zero);
}

void main() {
  late FakeAdminOpeningHoursRepository fakeRepository;

  late AdminOpeningHoursViewModel viewModel;

  late bool viewModelDisposed;

  setUp(() {
    fakeRepository = FakeAdminOpeningHoursRepository();

    viewModelDisposed = false;

    viewModel = AdminOpeningHoursViewModel(
      restaurantId: 'restaurant_001',
      repository: fakeRepository,
    );
  });

  tearDown(() async {
    if (!viewModelDisposed) {
      viewModel.dispose();
    }

    await fakeRepository.dispose();
  });

  Future<void> loadRestaurant({RestaurantModel? restaurant}) async {
    fakeRepository.emitRestaurants([
      restaurant ?? createOpeningHoursRestaurant(),
    ]);

    await waitForStream();
  }

  group('AdminOpeningHoursViewModel - Loading Operations', () {
    // TC-AOH-VM01: Initial loading state.
    test('Displays the correct initial loading state', () {
      expect(viewModel.isLoading, isTrue);
      expect(viewModel.isBusy, isFalse);

      expect(viewModel.restaurant, isNull);
      expect(viewModel.hasRestaurant, isFalse);

      expect(viewModel.loadError, isNull);
      expect(viewModel.errorMessage, isNull);
      expect(viewModel.successMessage, isNull);

      expect(viewModel.canManageOpeningHours, isFalse);

      expect(fakeRepository.watchCount, 1);
    });

    // TC-AOH-VM02: Select the correct restaurant.
    test('Loads the selected restaurant using its ID', () async {
      final selectedRestaurant = createOpeningHoursRestaurant();

      final otherRestaurant = createOpeningHoursRestaurant(
        id: 'restaurant_002',
        name: 'Another Restaurant',
      );

      fakeRepository.emitRestaurants([otherRestaurant, selectedRestaurant]);

      await waitForStream();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.hasRestaurant, isTrue);

      expect(viewModel.restaurant?.id, 'restaurant_001');

      expect(viewModel.restaurant?.name, 'DineGo Test Restaurant');

      expect(viewModel.loadError, isNull);

      expect(viewModel.canManageOpeningHours, isTrue);
    });

    // TC-AOH-VM03: Missing restaurant.
    test('Handles a missing restaurant correctly', () async {
      fakeRepository.emitRestaurants([
        createOpeningHoursRestaurant(id: 'restaurant_002'),
      ]);

      await waitForStream();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.hasRestaurant, isFalse);
      expect(viewModel.restaurant, isNull);

      expect(viewModel.loadError, 'The selected restaurant no longer exists.');

      expect(viewModel.canManageOpeningHours, isFalse);
    });

    // TC-AOH-VM04: Recovery after missing restaurant.
    test('Recovers when the selected restaurant becomes available', () async {
      fakeRepository.emitRestaurants([]);

      await waitForStream();

      expect(viewModel.hasRestaurant, isFalse);
      expect(viewModel.loadError, isNotNull);

      await loadRestaurant();

      expect(viewModel.hasRestaurant, isTrue);
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.loadError, isNull);

      expect(viewModel.canManageOpeningHours, isTrue);
    });

    // TC-AOH-VM05: Stream error handling.
    test('Handles errors from the restaurant stream', () async {
      await loadRestaurant();

      fakeRepository.emitError(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      );

      await waitForStream();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.hasRestaurant, isFalse);

      expect(
        viewModel.loadError,
        'You do not have permission to perform this operation.',
      );

      expect(viewModel.canManageOpeningHours, isFalse);
    });

    // TC-AOH-VM06: Synchronous repository error.
    test('Handles errors when starting the restaurant stream', () async {
      fakeRepository.watchError = StateError('Unable to load restaurants');

      viewModel.loadRestaurant();

      await waitForStream();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.hasRestaurant, isFalse);

      expect(viewModel.loadError, 'Something went wrong. Please try again.');

      expect(viewModel.canManageOpeningHours, isFalse);
    });

    // TC-AOH-VM07: Invalid restaurant ID.
    test('Rejects invalid restaurant IDs', () async {
      for (final invalidId in ['', '   ', '.', '..', 'restaurant/001']) {
        final watchCountBefore = fakeRepository.watchCount;

        final invalidViewModel = AdminOpeningHoursViewModel(
          restaurantId: invalidId,
          repository: fakeRepository,
        );

        try {
          await waitForStream();

          expect(invalidViewModel.isLoading, isFalse);

          expect(invalidViewModel.hasRestaurant, isFalse);

          expect(
            invalidViewModel.loadError,
            'A valid restaurant ID is required.',
          );

          expect(invalidViewModel.canManageOpeningHours, isFalse);

          expect(fakeRepository.watchCount, watchCountBefore);
        } finally {
          invalidViewModel.dispose();
        }
      }
    });

    // TC-AOH-VM08: Restaurant ID normalization.
    test('Trims whitespace from the selected restaurant ID', () async {
      final trimmedViewModel = AdminOpeningHoursViewModel(
        restaurantId: '  restaurant_001  ',
        repository: fakeRepository,
      );

      try {
        fakeRepository.emitRestaurants([createOpeningHoursRestaurant()]);

        await waitForStream();

        expect(trimmedViewModel.hasRestaurant, isTrue);

        expect(trimmedViewModel.restaurant?.id, 'restaurant_001');

        expect(trimmedViewModel.canManageOpeningHours, isTrue);
      } finally {
        trimmedViewModel.dispose();
      }
    });
  });

  group('AdminOpeningHoursViewModel - Opening Hours State', () {
    // TC-AOH-VM09: Valid opening hours.
    test('Exposes valid opening hours correctly', () async {
      await loadRestaurant();

      expect(viewModel.openingTime, '08:00');
      expect(viewModel.closingTime, '22:00');

      expect(viewModel.hasOpeningHours, isTrue);
      expect(viewModel.hasStoredOpeningHours, isTrue);

      expect(viewModel.formattedOpeningHours, '08:00 AM - 10:00 PM');

      expect(viewModel.openingStatus, isNot(RestaurantOpeningStatus.unknown));
    });

    // TC-AOH-VM10: Cleared opening hours.
    test('Handles cleared opening hours correctly', () async {
      await loadRestaurant(
        restaurant: createOpeningHoursRestaurant(
          openingTime: '',
          closingTime: '',
        ),
      );

      expect(viewModel.openingTime, isEmpty);
      expect(viewModel.closingTime, isEmpty);

      expect(viewModel.hasOpeningHours, isFalse);
      expect(viewModel.hasStoredOpeningHours, isFalse);

      expect(viewModel.formattedOpeningHours, 'Opening hours not available');

      expect(viewModel.openingStatus, RestaurantOpeningStatus.unknown);

      expect(viewModel.openingStatusText, 'Hours Unavailable');

      expect(viewModel.isOpenNow, isFalse);
      expect(viewModel.canManageOpeningHours, isTrue);
    });

    // TC-AOH-VM11: Incomplete stored opening hours.
    test('Identifies incomplete stored opening hours', () async {
      await loadRestaurant(
        restaurant: createOpeningHoursRestaurant(
          openingTime: '08:00',
          closingTime: '',
        ),
      );

      expect(viewModel.hasOpeningHours, isFalse);

      expect(viewModel.hasStoredOpeningHours, isTrue);

      expect(viewModel.openingStatus, RestaurantOpeningStatus.unknown);
    });

    // TC-AOH-VM12: Inactive restaurant status.
    test('An inactive restaurant remains closed', () async {
      await loadRestaurant(
        restaurant: createOpeningHoursRestaurant(
          openingTime: '00:00',
          closingTime: '23:59',
          isActive: false,
        ),
      );

      expect(viewModel.restaurant?.isActive, isFalse);
      expect(viewModel.hasOpeningHours, isTrue);

      expect(viewModel.openingStatus, RestaurantOpeningStatus.closed);

      expect(viewModel.openingStatusText, 'Closed');
      expect(viewModel.isOpenNow, isFalse);

      expect(viewModel.canManageOpeningHours, isTrue);
    });

    // TC-AOH-VM13: Real-time restaurant updates.
    test('Updates opening hours when restaurant data changes', () async {
      await loadRestaurant();

      int notificationCount = 0;

      viewModel.addListener(() {
        notificationCount++;
      });

      fakeRepository.emitRestaurants([
        createOpeningHoursRestaurant(
          openingTime: '18:00',
          closingTime: '02:00',
        ),
      ]);

      await waitForStream();

      expect(viewModel.openingTime, '18:00');
      expect(viewModel.closingTime, '02:00');

      expect(viewModel.hasOpeningHours, isTrue);

      expect(viewModel.formattedOpeningHours, '06:00 PM - 02:00 AM');

      expect(notificationCount, greaterThan(0));
    });
  });

  group('AdminOpeningHoursViewModel - Management Operations', () {
    // TC-AOH-VM14: Successful opening hours update.
    test('Updates opening hours successfully', () async {
      await loadRestaurant();

      final result = await viewModel.updateOpeningHours(
        openingTime: '18:00',
        closingTime: '02:00',
      );

      expect(result, isTrue);

      expect(fakeRepository.updateCount, 1);

      expect(fakeRepository.updatedRestaurantId, 'restaurant_001');

      expect(fakeRepository.updatedOpeningTime, '18:00');

      expect(fakeRepository.updatedClosingTime, '02:00');

      expect(viewModel.successMessage, 'Opening hours updated successfully.');

      expect(viewModel.errorMessage, isNull);
      expect(viewModel.isBusy, isFalse);

      // Simulate the updated Firestore stream event.
      fakeRepository.emitRestaurants([
        createOpeningHoursRestaurant(
          openingTime: '18:00',
          closingTime: '02:00',
        ),
      ]);

      await waitForStream();

      expect(viewModel.openingTime, '18:00');
      expect(viewModel.closingTime, '02:00');
    });

    // TC-AOH-VM15: Successful clear operation.
    test('Clears opening hours successfully', () async {
      await loadRestaurant();

      final result = await viewModel.clearOpeningHours();

      expect(result, isTrue);
      expect(fakeRepository.clearCount, 1);

      expect(fakeRepository.clearedRestaurantId, 'restaurant_001');

      expect(viewModel.successMessage, 'Opening hours cleared successfully.');

      expect(viewModel.errorMessage, isNull);
      expect(viewModel.isBusy, isFalse);

      // Simulate cleared values received from Firestore.
      fakeRepository.emitRestaurants([
        createOpeningHoursRestaurant(openingTime: '', closingTime: ''),
      ]);

      await waitForStream();

      expect(viewModel.openingTime, isEmpty);
      expect(viewModel.closingTime, isEmpty);

      expect(viewModel.hasOpeningHours, isFalse);
      expect(viewModel.hasStoredOpeningHours, isFalse);

      expect(viewModel.restaurant?.isActive, isTrue);
    });

    // TC-AOH-VM16: Prevent duplicate operations.
    test('Prevents duplicate operations while busy', () async {
      await loadRestaurant();

      final completer = Completer<void>();

      fakeRepository.pendingUpdate = completer;

      final pendingOperation = viewModel.updateOpeningHours(
        openingTime: '09:00',
        closingTime: '21:00',
      );

      expect(viewModel.isBusy, isTrue);
      expect(viewModel.canManageOpeningHours, isFalse);

      try {
        final duplicateUpdate = await viewModel.updateOpeningHours(
          openingTime: '10:00',
          closingTime: '20:00',
        );

        final duplicateClear = await viewModel.clearOpeningHours();

        expect(duplicateUpdate, isFalse);
        expect(duplicateClear, isFalse);

        expect(fakeRepository.updateCount, 1);
        expect(fakeRepository.clearCount, 0);
      } finally {
        completer.complete();
      }

      expect(await pendingOperation, isTrue);

      expect(viewModel.isBusy, isFalse);
      expect(viewModel.canManageOpeningHours, isTrue);
    });
  });

  group('AdminOpeningHoursViewModel - Error Handling', () {
    // TC-AOH-VM17: Repository validation error.
    test('Displays repository validation errors', () async {
      await loadRestaurant();

      fakeRepository.updateError = ArgumentError(
        'Opening and closing times must be different.',
      );

      final result = await viewModel.updateOpeningHours(
        openingTime: '08:00',
        closingTime: '08:00',
      );

      expect(result, isFalse);

      expect(
        viewModel.errorMessage,
        'Opening and closing times must be different.',
      );

      expect(viewModel.successMessage, isNull);
      expect(viewModel.isBusy, isFalse);

      expect(viewModel.openingTime, '08:00');
      expect(viewModel.closingTime, '22:00');
    });

    // TC-AOH-VM18 to TC-AOH-VM22:
    // Firebase exception messages.
    final firebaseErrors = <String, String>{
      'permission-denied':
          'You do not have permission to perform this operation.',
      'unavailable': 'The database is currently unavailable. Please try again.',
      'not-found': 'The selected restaurant no longer exists.',
      'unauthenticated': 'Your session has expired. Please sign in again.',
      'deadline-exceeded': 'The operation took too long. Please try again.',
    };

    for (final entry in firebaseErrors.entries) {
      test('Handles Firebase error: ${entry.key}', () async {
        await loadRestaurant();

        fakeRepository.updateError = FirebaseException(
          plugin: 'cloud_firestore',
          code: entry.key,
        );

        final result = await viewModel.updateOpeningHours(
          openingTime: '09:00',
          closingTime: '21:00',
        );

        expect(result, isFalse);

        expect(viewModel.errorMessage, entry.value);

        expect(viewModel.successMessage, isNull);
        expect(viewModel.isBusy, isFalse);

        expect(fakeRepository.updateCount, 1);

        expect(viewModel.openingTime, '08:00');
        expect(viewModel.closingTime, '22:00');
      });
    }

    // TC-AOH-VM23: Unexpected errors.
    test('Handles unexpected operation errors', () async {
      await loadRestaurant();

      fakeRepository.updateError = StateError('Unexpected database error');

      final result = await viewModel.updateOpeningHours(
        openingTime: '09:00',
        closingTime: '21:00',
      );

      expect(result, isFalse);

      expect(viewModel.errorMessage, 'Something went wrong. Please try again.');

      expect(viewModel.successMessage, isNull);
      expect(viewModel.isBusy, isFalse);
    });

    // TC-AOH-VM24: Clear operation failure.
    test('Handles errors when clearing opening hours', () async {
      await loadRestaurant();

      fakeRepository.clearError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );

      final result = await viewModel.clearOpeningHours();

      expect(result, isFalse);
      expect(fakeRepository.clearCount, 1);

      expect(
        viewModel.errorMessage,
        'You do not have permission to perform this operation.',
      );

      expect(viewModel.successMessage, isNull);
      expect(viewModel.isBusy, isFalse);

      expect(viewModel.openingTime, '08:00');
      expect(viewModel.closingTime, '22:00');
      expect(viewModel.hasOpeningHours, isTrue);
    });

    // TC-AOH-VM25: Clear operation messages.
    test('Clears success and error messages correctly', () async {
      await loadRestaurant();

      await viewModel.updateOpeningHours(
        openingTime: '09:00',
        closingTime: '21:00',
      );

      expect(viewModel.successMessage, isNotNull);

      viewModel.clearMessages();

      expect(viewModel.successMessage, isNull);
      expect(viewModel.errorMessage, isNull);

      fakeRepository.updateError = StateError('Operation failed');

      await viewModel.updateOpeningHours(
        openingTime: '10:00',
        closingTime: '20:00',
      );

      expect(viewModel.errorMessage, isNotNull);

      viewModel.clearMessages();

      expect(viewModel.errorMessage, isNull);
      expect(viewModel.successMessage, isNull);
    });
  });

  group('AdminOpeningHoursViewModel - Lifecycle Management', () {
    // TC-AOH-VM26: Operations before loading.
    test('Prevents operations before restaurant data is loaded', () async {
      final updateResult = await viewModel.updateOpeningHours(
        openingTime: '09:00',
        closingTime: '21:00',
      );

      final clearResult = await viewModel.clearOpeningHours();

      expect(updateResult, isFalse);
      expect(clearResult, isFalse);

      expect(fakeRepository.updateCount, 0);
      expect(fakeRepository.clearCount, 0);

      expect(viewModel.isBusy, isFalse);
      expect(viewModel.canManageOpeningHours, isFalse);
    });

    // TC-AOH-VM27: Reload after stream failure.
    test('Reloads restaurant data after a loading error', () async {
      fakeRepository.emitError(
        FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
      );

      await waitForStream();

      expect(viewModel.loadError, isNotNull);
      expect(viewModel.hasRestaurant, isFalse);

      viewModel.loadRestaurant();

      expect(viewModel.isLoading, isTrue);
      expect(viewModel.loadError, isNull);

      await loadRestaurant();

      expect(fakeRepository.watchCount, 2);

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.hasRestaurant, isTrue);
      expect(viewModel.loadError, isNull);

      expect(viewModel.canManageOpeningHours, isTrue);
    });

    // TC-AOH-VM28: Dispose during pending operation.
    test('Safely handles disposal during an update operation', () async {
      await loadRestaurant();

      final completer = Completer<void>();

      fakeRepository.pendingUpdate = completer;

      final pendingOperation = viewModel.updateOpeningHours(
        openingTime: '09:00',
        closingTime: '21:00',
      );

      expect(viewModel.isBusy, isTrue);

      viewModel.dispose();

      viewModelDisposed = true;

      completer.complete();

      final result = await pendingOperation;

      expect(result, isFalse);
      expect(fakeRepository.updateCount, 1);

      // No notifications should occur after disposal.
      await waitForStream();
    });
  });
}
