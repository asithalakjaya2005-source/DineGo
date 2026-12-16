import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/favorite_model.dart';
import 'package:dine_go/repositories/favorite_repository.dart';
import 'package:dine_go/viewmodels/favorite_viewmodel.dart';

// Fake repository used for isolated ViewModel testing.
class FakeFavoriteRepository implements FavoriteRepository {
  final StreamController<List<FavoriteModel>> _controller =
  StreamController<List<FavoriteModel>>.broadcast();

  List<FavoriteModel> _favorites = [];

  String? userId = 'test_customer_001';

  bool emailVerified = true;
  bool shouldFail = false;

  int addCalls = 0;
  int removeCalls = 0;

  Completer<void>? addGate;

  @override
  String? get currentUserId => userId;

  @override
  bool get canAccessFavorites =>
      userId != null && emailVerified;

  @override
  Stream<List<FavoriteModel>> watchFavorites() {
    return _controller.stream;
  }

  // Simulate a Firestore real-time update.
  void emitFavorites(List<FavoriteModel> favorites) {
    _favorites = List<FavoriteModel>.of(favorites);

    _controller.add(
      List<FavoriteModel>.of(_favorites),
    );
  }

  // Simulate a database loading error.
  void emitError() {
    _controller.addError(
      Exception('Database connection failed.'),
    );
  }

  @override
  Future<void> addFavorite(String restaurantId) async {
    addCalls++;

    final gate = addGate;

    if (gate != null) {
      await gate.future;
    }

    if (shouldFail) {
      throw Exception('Unable to add favorite.');
    }

    final alreadyExists = _favorites.any(
          (favorite) =>
      favorite.restaurantId == restaurantId,
    );

    if (!alreadyExists) {
      _favorites.add(
        FavoriteModel(
          id: restaurantId,
          restaurantId: restaurantId,
          createdAt: DateTime(2026, 12, 15),
        ),
      );
    }

    _controller.add(
      List<FavoriteModel>.of(_favorites),
    );
  }

  @override
  Future<void> removeFavorite(String restaurantId) async {
    removeCalls++;

    if (shouldFail) {
      throw Exception('Unable to remove favorite.');
    }

    _favorites.removeWhere(
          (favorite) =>
      favorite.restaurantId == restaurantId,
    );

    _controller.add(
      List<FavoriteModel>.of(_favorites),
    );
  }

  Future<void> dispose() async {
    final gate = addGate;

    if (gate != null && !gate.isCompleted) {
      gate.complete();
    }

    await _controller.close();
  }

  // Unused repository methods are not required by these tests.
  @override
  dynamic noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }
}

// Allow asynchronous stream events to finish.
Future<void> flushEvents() async {
  await Future<void>.delayed(Duration.zero);
}

void main() {
  late FakeFavoriteRepository repository;
  late FavoriteViewModel viewModel;

  const restaurantId = 'restaurant_001';
  const secondRestaurantId = 'restaurant_003';

  const firstFavorite = FavoriteModel(
    id: restaurantId,
    restaurantId: restaurantId,
  );

  const secondFavorite = FavoriteModel(
    id: secondRestaurantId,
    restaurantId: secondRestaurantId,
  );

  setUp(() {
    repository = FakeFavoriteRepository();

    viewModel = FavoriteViewModel(
      repository: repository,
    );
  });

  tearDown(() async {
    viewModel.dispose();

    await repository.dispose();
  });

  // Load an initial favorites list.
  Future<void> loadFavorites(
      List<FavoriteModel> favorites,
      ) async {
    await viewModel.loadFavorites();

    repository.emitFavorites(favorites);

    await flushEvents();
  }

  group('FavoriteViewModel Tests', () {
    // TC-FVM01: Load an empty favorites list.
    test('Loads an empty favorites list', () async {
      expect(
        viewModel.status,
        FavoriteStatus.initial,
      );

      final loading = viewModel.loadFavorites();

      expect(viewModel.isLoading, isTrue);

      await loading;

      repository.emitFavorites([]);

      await flushEvents();

      expect(
        viewModel.status,
        FavoriteStatus.loaded,
      );

      expect(viewModel.isEmpty, isTrue);
      expect(viewModel.favoriteCount, 0);
      expect(viewModel.hasFavorites, isFalse);
    });

    // TC-FVM02: Load existing favorites.
    test('Loads existing favorites correctly', () async {
      await loadFavorites([
        firstFavorite,
        secondFavorite,
      ]);

      expect(viewModel.favoriteCount, 2);
      expect(viewModel.hasFavorites, isTrue);
      expect(viewModel.isEmpty, isFalse);

      expect(
        viewModel.isFavorite(restaurantId),
        isTrue,
      );

      expect(
        viewModel.favoriteRestaurantIds,
        unorderedEquals([
          restaurantId,
          secondRestaurantId,
        ]),
      );

      expect(
            () => viewModel.favorites.clear(),
        throwsUnsupportedError,
      );
    });

    // TC-FVM03: Add a restaurant to favorites.
    test('Adds a restaurant successfully', () async {
      await loadFavorites([]);

      final success = await viewModel.addFavorite(
        restaurantId,
      );

      await flushEvents();

      expect(success, isTrue);

      expect(
        viewModel.isFavorite(restaurantId),
        isTrue,
      );

      expect(viewModel.favoriteCount, 1);
      expect(repository.addCalls, 1);

      expect(
        viewModel.successMessage,
        'Restaurant added to favorites.',
      );
    });

    // TC-FVM04: Remove a saved restaurant.
    test('Removes a restaurant successfully', () async {
      await loadFavorites([firstFavorite]);

      final success =
      await viewModel.removeFavorite(
        restaurantId,
      );

      await flushEvents();

      expect(success, isTrue);

      expect(
        viewModel.isFavorite(restaurantId),
        isFalse,
      );

      expect(viewModel.favoriteCount, 0);
      expect(viewModel.isEmpty, isTrue);
      expect(repository.removeCalls, 1);

      expect(
        viewModel.successMessage,
        'Restaurant removed from favorites.',
      );
    });

    // TC-FVM05: Toggle the favorite state.
    test('Toggles favorite state correctly', () async {
      await loadFavorites([]);

      final added = await viewModel.toggleFavorite(
        restaurantId,
      );

      await flushEvents();

      expect(added, isTrue);

      expect(
        viewModel.isFavorite(restaurantId),
        isTrue,
      );

      final removed = await viewModel.toggleFavorite(
        restaurantId,
      );

      await flushEvents();

      expect(removed, isTrue);

      expect(
        viewModel.isFavorite(restaurantId),
        isFalse,
      );

      expect(repository.addCalls, 1);
      expect(repository.removeCalls, 1);
    });

    // TC-FVM06: Prevent repeated requests.
    test('Prevents repeated favorite requests', () async {
      await loadFavorites([]);

      repository.addGate = Completer<void>();

      final firstRequest = viewModel.addFavorite(
        restaurantId,
      );

      expect(
        viewModel.isUpdating(restaurantId),
        isTrue,
      );

      expect(viewModel.isBusy, isTrue);

      expect(
        viewModel.canToggleFavorite(restaurantId),
        isFalse,
      );

      final secondRequest =
      await viewModel.addFavorite(
        restaurantId,
      );

      expect(secondRequest, isFalse);
      expect(repository.addCalls, 1);

      repository.addGate!.complete();

      expect(await firstRequest, isTrue);

      await flushEvents();

      expect(viewModel.favoriteCount, 1);

      expect(
        viewModel.isUpdating(restaurantId),
        isFalse,
      );

      expect(viewModel.isBusy, isFalse);
    });

    // TC-FVM07: Reject an invalid restaurant ID.
    test('Rejects invalid restaurant IDs', () async {
      await loadFavorites([]);

      final success = await viewModel.addFavorite(
        'restaurants/invalid',
      );

      expect(success, isFalse);
      expect(repository.addCalls, 0);
      expect(viewModel.favoriteCount, 0);

      expect(
        viewModel.operationError,
        'Invalid restaurant ID.',
      );
    });

    // TC-FVM08: Prevent unauthorized access.
    test('Rejects unverified customer access', () async {
      repository.emailVerified = false;

      await viewModel.loadFavorites();

      expect(
        viewModel.canAccessFavorites,
        isFalse,
      );

      final success = await viewModel.addFavorite(
        restaurantId,
      );

      expect(success, isFalse);
      expect(repository.addCalls, 0);
      expect(viewModel.favorites, isEmpty);

      expect(
        viewModel.operationError,
        'Please log in and verify your email.',
      );
    });

    // TC-FVM09: Handle a failed favorite operation.
    test('Handles favorite operation errors', () async {
      await loadFavorites([]);

      repository.shouldFail = true;

      final success = await viewModel.addFavorite(
        restaurantId,
      );

      expect(success, isFalse);
      expect(viewModel.favoriteCount, 0);
      expect(viewModel.operationError, isNotNull);
      expect(viewModel.successMessage, isNull);
      expect(viewModel.isBusy, isFalse);

      viewModel.clearError();

      expect(viewModel.operationError, isNull);
    });

    // TC-FVM10: Handle loading errors and retry.
    test('Handles loading errors and retries', () async {
      await loadFavorites([]);

      repository.emitError();

      await flushEvents();

      expect(viewModel.hasError, isTrue);
      expect(viewModel.loadingError, isNotNull);

      await viewModel.retry();

      repository.emitFavorites([firstFavorite]);

      await flushEvents();

      expect(viewModel.hasError, isFalse);
      expect(viewModel.loadingError, isNull);
      expect(viewModel.favoriteCount, 1);

      expect(
        viewModel.status,
        FavoriteStatus.loaded,
      );
    });

    // TC-FVM11: Clear favorite data after logout.
    test('Clears favorites when customer logs out', () async {
      await loadFavorites([firstFavorite]);

      expect(viewModel.favoriteCount, 1);

      repository.userId = null;

      await viewModel.clearFavorites();

      expect(viewModel.favoriteCount, 0);
      expect(viewModel.favorites, isEmpty);
      expect(viewModel.isBusy, isFalse);

      expect(
        viewModel.status,
        FavoriteStatus.initial,
      );

      repository.emitFavorites([firstFavorite]);

      await flushEvents();

      expect(viewModel.favoriteCount, 0);
    });

    // TC-FVM12: Keep different customer sessions separate.
    test('Prevents previous customer data leakage', () async {
      await loadFavorites([firstFavorite]);

      expect(viewModel.favoriteCount, 1);

      repository.userId = 'test_customer_002';

      // Previous customer data must no longer be visible.
      expect(viewModel.favorites, isEmpty);

      repository.emitFavorites([firstFavorite]);

      await flushEvents();

      expect(viewModel.favoriteCount, 0);

      // Load favorites for the new customer.
      await loadFavorites([secondFavorite]);

      expect(viewModel.favoriteCount, 1);

      expect(
        viewModel.isFavorite(restaurantId),
        isFalse,
      );

      expect(
        viewModel.isFavorite(secondRestaurantId),
        isTrue,
      );
    });
  });
}