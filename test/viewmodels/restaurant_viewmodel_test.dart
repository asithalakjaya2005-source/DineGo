import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/restaurant_model.dart';
import 'package:dine_go/repositories/restaurant_repository.dart';
import 'package:dine_go/viewmodels/restaurant_viewmodel.dart';

// Fake repository for testing without Firebase
class FakeRestaurantRepository extends Fake
    implements RestaurantRepository {
  final controller =
  StreamController<List<RestaurantModel>>.broadcast();

  int watchCount = 0;

  @override
  Stream<List<RestaurantModel>> watchRestaurants() {
    watchCount++;
    return controller.stream;
  }

  void emitRestaurants(
      List<RestaurantModel> restaurants,
      ) {
    controller.add(restaurants);
  }

  void emitError(Object error) {
    controller.addError(error);
  }

  Future<void> close() async {
    await controller.close();
  }
}

// Sample restaurant records
const sampleRestaurants = [
  RestaurantModel(
    id: 'restaurant_001',
    name: 'DineGo Sample Restaurant',
    description: 'Traditional Sri Lankan food.',
    category: 'Sri Lankan',
    address: 'Jaffna, Sri Lanka',
    latitude: 9.66,
    longitude: 80.01,
    rating: 4.8,
    reviewCount: 20,
    imageUrl: '',
    isActive: true,
  ),

  RestaurantModel(
    id: 'restaurant_002',
    name: 'DineGo Sample Pizza Restaurant',
    description: 'Italian pizza and pasta.',
    category: 'Italian',
    address: 'Colombo, Sri Lanka',
    latitude: 6.9271,
    longitude: 79.8612,
    rating: 4.5,
    reviewCount: 15,
    imageUrl: '',
    isActive: true,
  ),

  RestaurantModel(
    id: 'restaurant_003',
    name: 'DineGo Sample Indian Restaurant',
    description: 'Traditional Indian food.',
    category: 'Indian',
    address: 'Jaffna, Sri Lanka',
    latitude: 9.67,
    longitude: 80.02,
    rating: 0.0,
    reviewCount: 0,
    imageUrl: '',
    isActive: true,
  ),
];

// Allow asynchronous stream events to complete
Future<void> waitForUpdates() async {
  await Future<void>.delayed(Duration.zero);
}

void main() {
  late FakeRestaurantRepository repository;

  late RestaurantViewModel viewModel;

  setUp(() async {
    repository = FakeRestaurantRepository();

    viewModel = RestaurantViewModel(
      repository: repository,
    );

    await waitForUpdates();
  });

  tearDown(() async {
    viewModel.dispose();

    await repository.close();
  });

  Future<void> loadRestaurants() async {
    repository.emitRestaurants(sampleRestaurants);

    await waitForUpdates();
  }

  group('Restaurant ViewModel Tests', () {
    // TC-RVM01
    test('Load restaurant data successfully', () async {
      expect(viewModel.isLoading, isTrue);

      await loadRestaurants();

      expect(
        viewModel.status,
        RestaurantStatus.loaded,
      );

      expect(viewModel.totalRestaurants, 3);
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.hasError, isFalse);
    });

    // TC-RVM02
    test('Search restaurants by name and address',
            () async {
          await loadRestaurants();

          viewModel.setSearchQuery('Pizza');

          expect(
            viewModel.filteredRestaurants.length,
            1,
          );

          expect(
            viewModel.filteredRestaurants.first.id,
            'restaurant_002',
          );

          viewModel.setSearchQuery('Jaffna');

          expect(
            viewModel.filteredRestaurants.length,
            2,
          );

          viewModel.setSearchQuery('  PIZZA  ');

          expect(
            viewModel.filteredRestaurants.first.id,
            'restaurant_002',
          );
        });

    // TC-RVM03
    test('Generate categories and filter restaurants',
            () async {
          await loadRestaurants();

          expect(
            viewModel.categories,
            ['All', 'Indian', 'Italian', 'Sri Lankan'],
          );

          viewModel.setCategory('Indian');

          expect(
            viewModel.filteredRestaurants.length,
            1,
          );

          expect(
            viewModel.filteredRestaurants.first.id,
            'restaurant_003',
          );
        });

    // TC-RVM04
    test('Apply search and category filters together',
            () async {
          await loadRestaurants();

          viewModel.setCategory('Indian');

          viewModel.setSearchQuery('Jaffna');

          expect(
            viewModel.filteredRestaurants.length,
            1,
          );

          viewModel.setSearchQuery('Colombo');

          expect(
            viewModel.filteredRestaurants,
            isEmpty,
          );

          expect(
            viewModel.hasNoSearchResults,
            isTrue,
          );
        });

    // TC-RVM05
    test('Clear all restaurant filters', () async {
      await loadRestaurants();

      viewModel.setCategory('Italian');

      viewModel.setSearchQuery('Pizza');

      expect(
        viewModel.hasActiveFilters,
        isTrue,
      );

      viewModel.clearFilters();

      expect(viewModel.searchQuery, '');

      expect(
        viewModel.selectedCategory,
        'All',
      );

      expect(
        viewModel.filteredRestaurants.length,
        3,
      );

      expect(
        viewModel.hasActiveFilters,
        isFalse,
      );
    });

    // TC-RVM06
    test('Handle an empty restaurant list', () async {
      repository.emitRestaurants([]);

      await waitForUpdates();

      expect(
        viewModel.status,
        RestaurantStatus.loaded,
      );

      expect(viewModel.isEmpty, isTrue);

      expect(viewModel.totalRestaurants, 0);

      expect(viewModel.categories, ['All']);

      expect(
        viewModel.hasNoSearchResults,
        isFalse,
      );
    });

    // TC-RVM07
    test('Handle errors and retry loading', () async {
      repository.emitError(
        StateError('Invalid restaurant data'),
      );

      await waitForUpdates();

      expect(viewModel.hasError, isTrue);

      expect(
        viewModel.errorMessage,
        isNotNull,
      );

      await viewModel.refreshRestaurants();

      expect(viewModel.isLoading, isTrue);

      expect(repository.watchCount, 2);

      await loadRestaurants();

      expect(viewModel.hasError, isFalse);

      expect(viewModel.errorMessage, isNull);

      expect(viewModel.totalRestaurants, 3);
    });

    // TC-RVM08
    test('Handle real-time restaurant updates',
            () async {
          await loadRestaurants();

          viewModel.setCategory('Indian');

          repository.emitRestaurants(
            sampleRestaurants.take(2).toList(),
          );

          await waitForUpdates();

          expect(viewModel.totalRestaurants, 2);

          expect(
            viewModel.categories,
            isNot(contains('Indian')),
          );

          expect(
            viewModel.selectedCategory,
            'All',
          );

          await loadRestaurants();

          expect(viewModel.totalRestaurants, 3);

          expect(
            viewModel.categories,
            contains('Indian'),
          );
        });

    // TC-RVM09
    test('Retrieve restaurants with ratings',
            () async {
          await loadRestaurants();

          final topRated =
              viewModel.topRatedRestaurants;

          expect(topRated.length, 2);

          expect(
            topRated.first.id,
            'restaurant_001',
          );

          expect(
            topRated.every(
                  (restaurant) => restaurant.hasReviews,
            ),
            isTrue,
          );
        });

    // TC-RVM10
    test('Protect the restaurant list from modification',
            () async {
          await loadRestaurants();

          expect(
                () => viewModel.restaurants.clear(),
            throwsUnsupportedError,
          );

          expect(viewModel.totalRestaurants, 3);
        });
  });
}