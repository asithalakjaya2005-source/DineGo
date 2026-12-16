import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/favorite_model.dart';
import 'package:dine_go/models/restaurant_model.dart';
import 'package:dine_go/viewmodels/favorite_viewmodel.dart';
import 'package:dine_go/views/favorites/favorites_screen.dart';

import '../viewmodels/favorite_viewmodel_test.dart'
    show FakeFavoriteRepository;

void main() {
  late FakeFavoriteRepository repository;
  late FavoriteViewModel viewModel;

  const firstFavorite = FavoriteModel(
    id: 'restaurant_001',
    restaurantId: 'restaurant_001',
  );

  const secondFavorite = FavoriteModel(
    id: 'restaurant_003',
    restaurantId: 'restaurant_003',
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

  // Build the Favorites Screen for widget testing.
  Future<void> pumpScreen(
      WidgetTester tester, {
        Stream<List<RestaurantModel>> Function()?
        watchRestaurants,
      }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FavoritesScreen(
          favoriteViewModel: viewModel,
          watchRestaurants: watchRestaurants ??
                  () => Stream<List<RestaurantModel>>.value(
                const [],
              ),
          onRestaurantTap: (_) {},
        ),
      ),
    );

    await tester.pump();
  }

  // Load favorites through the fake repository.
  Future<void> loadFavorites(
      WidgetTester tester,
      List<FavoriteModel> favorites,
      ) async {
    final loading = viewModel.loadFavorites();

    await tester.pump();

    await loading;

    repository.emitFavorites(favorites);

    await tester.pump();
    await tester.pump();
  }

  group('FavoritesScreen Widget Tests', () {
    // TC-FS01: Display the screen title and loading state.
    testWidgets(
      'Displays title and loading indicator',
          (tester) async {
        await pumpScreen(tester);

        final loading = viewModel.loadFavorites();

        await tester.pump();

        await loading;

        expect(
          find.text('My Favorites'),
          findsOneWidget,
        );

        expect(
          find.byType(CircularProgressIndicator),
          findsOneWidget,
        );
      },
    );

    // TC-FS02: Display an empty favorites list.
    testWidgets(
      'Displays empty favorites state',
          (tester) async {
        await pumpScreen(tester);

        await loadFavorites(tester, []);

        expect(
          find.text('No Favorites Yet'),
          findsOneWidget,
        );

        expect(
          find.text(
            'Save your favorite restaurants by '
                'tapping the heart icon.',
          ),
          findsOneWidget,
        );

        expect(
          find.text(
            'Your saved restaurants will appear here.',
          ),
          findsOneWidget,
        );
      },
    );

    // TC-FS03: Prevent unverified customer access.
    testWidgets(
      'Displays authentication requirement',
          (tester) async {
        repository.emailVerified = false;

        await pumpScreen(tester);

        expect(
          find.text(
            'Please log in and verify your email '
                'to access favorites.',
          ),
          findsOneWidget,
        );

        expect(
          find.text('Your Saved Restaurants'),
          findsNothing,
        );
      },
    );

    // TC-FS04: Display one unavailable saved restaurant.
    testWidgets(
      'Displays unavailable restaurant correctly',
          (tester) async {
        await pumpScreen(tester);

        await loadFavorites(
          tester,
          [firstFavorite],
        );

        expect(
          find.text('Your Saved Restaurants'),
          findsOneWidget,
        );

        expect(
          find.text('1 saved restaurant'),
          findsOneWidget,
        );

        expect(
          find.text('Restaurant Unavailable'),
          findsOneWidget,
        );

        expect(
          find.byTooltip('Remove from favorites'),
          findsOneWidget,
        );
      },
    );

    // TC-FS05: Display the correct favorites count.
    testWidgets(
      'Displays multiple saved restaurants',
          (tester) async {
        await pumpScreen(tester);

        await loadFavorites(
          tester,
          [
            firstFavorite,
            secondFavorite,
          ],
        );

        expect(
          find.text('2 saved restaurants'),
          findsOneWidget,
        );

        expect(viewModel.favoriteCount, 2);

        expect(
          find.text('No Favorites Yet'),
          findsNothing,
        );
      },
    );

    // TC-FS06: Remove a saved unavailable restaurant.
    testWidgets(
      'Removes a saved restaurant successfully',
          (tester) async {
        await pumpScreen(tester);

        await loadFavorites(
          tester,
          [firstFavorite],
        );

        await tester.tap(
          find.byTooltip('Remove from favorites'),
        );

        await tester.pump();
        await tester.pumpAndSettle();

        expect(repository.removeCalls, 1);
        expect(viewModel.favoriteCount, 0);

        expect(
          find.text('No Favorites Yet'),
          findsOneWidget,
        );

        expect(
          find.text('Restaurant Unavailable'),
          findsNothing,
        );
      },
    );

    // TC-FS07: Display favorites loading errors.
    testWidgets(
      'Displays favorites loading error',
          (tester) async {
        await pumpScreen(tester);

        await loadFavorites(tester, []);

        repository.emitError();

        await tester.pump();
        await tester.pump();

        expect(
          find.text('Something Went Wrong'),
          findsOneWidget,
        );

        expect(
          find.text(
            'Unable to load favorites. '
                'Please try again.',
          ),
          findsOneWidget,
        );

        expect(
          find.text('Try Again'),
          findsOneWidget,
        );
      },
    );

    // TC-FS08: Retry after a favorites loading error.
    testWidgets(
      'Retries loading favorites successfully',
          (tester) async {
        await pumpScreen(tester);

        await loadFavorites(tester, []);

        repository.emitError();

        await tester.pump();
        await tester.pump();

        // Verify the error state before retrying.
        expect(viewModel.hasError, isTrue);

        expect(
          find.text('Something Went Wrong'),
          findsOneWidget,
        );

        expect(
          find.text('Try Again'),
          findsOneWidget,
        );

        // Retry loading favorites.
        await tester.tap(
          find.text('Try Again'),
        );

        await tester.pump();

        // Allow asynchronous subscription cancellation
        // and reconnection to finish.
        await tester.runAsync(() async {
          await Future<void>.delayed(Duration.zero);
        });

        await tester.pump();

        expect(
          viewModel.status,
          FavoriteStatus.loading,
        );

        // Simulate new data after retry.
        repository.emitFavorites([
          firstFavorite,
        ]);

        await tester.pump();
        await tester.pump();

        expect(
          viewModel.status,
          FavoriteStatus.loaded,
        );

        expect(viewModel.hasError, isFalse);

        expect(viewModel.favoriteCount, 1);

        expect(
          find.text('Something Went Wrong'),
          findsNothing,
        );

        expect(
          find.text('1 saved restaurant'),
          findsOneWidget,
        );
      },
    );

    // TC-FS09: Update the screen using real-time data.
    testWidgets(
      'Updates favorites using repository stream',
          (tester) async {
        await pumpScreen(tester);

        await loadFavorites(tester, []);

        expect(
          find.text('No Favorites Yet'),
          findsOneWidget,
        );

        repository.emitFavorites([
          firstFavorite,
          secondFavorite,
        ]);

        await tester.pump();
        await tester.pump();

        expect(
          find.text('2 saved restaurants'),
          findsOneWidget,
        );

        expect(
          find.text('No Favorites Yet'),
          findsNothing,
        );

        repository.emitFavorites([]);

        await tester.pump();
        await tester.pump();

        expect(
          find.text('No Favorites Yet'),
          findsOneWidget,
        );
      },
    );

    // TC-FS10: Handle restaurant data errors and retry.
    testWidgets(
      'Handles restaurant loading error and retry',
          (tester) async {
        int streamCalls = 0;

        await pumpScreen(
          tester,
          watchRestaurants: () {
            streamCalls++;

            if (streamCalls == 1) {
              return Stream<List<RestaurantModel>>.error(
                Exception(
                  'Restaurant loading failed.',
                ),
              );
            }

            return Stream<List<RestaurantModel>>.value(
              const [],
            );
          },
        );

        await loadFavorites(
          tester,
          [firstFavorite],
        );

        expect(
          find.text(
            'Unable to load restaurant details.',
          ),
          findsOneWidget,
        );

        await tester.tap(
          find.text('Try Again'),
        );

        await tester.pump();
        await tester.pumpAndSettle();

        expect(streamCalls, 2);

        expect(
          find.text('Something Went Wrong'),
          findsNothing,
        );

        expect(
          find.text('1 saved restaurant'),
          findsOneWidget,
        );
      },
    );
  });
}