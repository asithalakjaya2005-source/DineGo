import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

import 'package:dine_go/models/restaurant_model.dart';
import 'package:dine_go/repositories/restaurant_repository.dart';
import 'package:dine_go/services/location_service.dart';
import 'package:dine_go/views/restaurants/nearby_restaurants_screen.dart';
import 'package:dine_go/widgets/restaurant_card.dart';

// Fake GPS position
class FakePosition extends Fake implements Position {
  @override
  final double latitude;

  @override
  final double longitude;

  FakePosition({
    required this.latitude,
    required this.longitude,
  });
}

// Fake location service
class FakeLocationService extends Fake
    implements LocationService {
  int requestCount = 0;

  Object? nextError;

  Position position = FakePosition(
    latitude: 9.66,
    longitude: 80.01,
  );

  @override
  Future<Position> getCurrentLocation() async {
    requestCount++;

    final error = nextError;

    if (error != null) {
      throw error;
    }

    return position;
  }
}

// Fake restaurant repository
class FakeNearbyRestaurantRepository extends Fake
    implements RestaurantRepository {
  final controller =
  StreamController<List<RestaurantModel>>.broadcast(
    sync: true,
  );

  @override
  Stream<List<RestaurantModel>> watchRestaurants() {
    return controller.stream;
  }

  void emitRestaurants(
      List<RestaurantModel> restaurants,
      ) {
    controller.add(restaurants);
  }

  Future<void> close() async {
    await controller.close();
  }
}

// Generate sample restaurant data
RestaurantModel createRestaurant({
  required String id,
  required String name,
  required double latitude,
  required double longitude,
  bool isActive = true,
}) {
  return RestaurantModel(
    id: id,
    name: name,
    description: 'Sample restaurant for testing.',
    category: 'Sri Lankan',
    address: 'Sri Lanka',
    latitude: latitude,
    longitude: longitude,
    rating: 0.0,
    reviewCount: 0,
    imageUrl: '',
    isActive: isActive,
  );
}

// Generate nearby and distant sample restaurants
List<RestaurantModel> createSampleRestaurants() {
  return [
    createRestaurant(
      id: 'restaurant_002',
      name: 'Sample Indian Restaurant',
      latitude: 9.67,
      longitude: 80.02,
    ),
    createRestaurant(
      id: 'restaurant_003',
      name: 'Sample Distant Restaurant',
      latitude: 9.86,
      longitude: 80.01,
    ),
    createRestaurant(
      id: 'restaurant_001',
      name: 'Sample Sri Lankan Restaurant',
      latitude: 9.66,
      longitude: 80.01,
    ),
  ];
}

// Build the nearby restaurants screen
Future<void> pumpNearbyScreen(
    WidgetTester tester,
    FakeNearbyRestaurantRepository repository,
    FakeLocationService locationService, {
      List<RestaurantModel>? restaurants,
    }) async {
  await tester.pumpWidget(
    MaterialApp(
      home: NearbyRestaurantsScreen(
        locationService: locationService,
        restaurantRepository: repository,
      ),
    ),
  );

  await tester.pump();

  repository.emitRestaurants(
    restaurants ?? createSampleRestaurants(),
  );

  await tester.pumpAndSettle();
}

// Tap a visible button or selection
Future<void> tapText(
    WidgetTester tester,
    String text,
    ) async {
  final finder = find.text(text);

  await tester.ensureVisible(finder);

  await tester.tap(finder);

  await tester.pumpAndSettle();
}

// Retrieve restaurant card widgets
List<RestaurantCard> getRestaurantCards(
    WidgetTester tester,
    ) {
  return tester
      .widgetList<RestaurantCard>(
    find.byType(RestaurantCard),
  )
      .toList();
}

void main() {
  late FakeLocationService locationService;

  late FakeNearbyRestaurantRepository repository;

  setUp(() {
    locationService = FakeLocationService();

    repository = FakeNearbyRestaurantRepository();
  });

  tearDown(() async {
    await repository.close();
  });

  group('Nearby Restaurants Widget Tests', () {
    // TC-NRW01
    testWidgets(
      'Display initial nearby restaurants screen',
          (tester) async {
        await pumpNearbyScreen(
          tester,
          repository,
          locationService,
        );

        expect(
          find.text('Your Current Location'),
          findsOneWidget,
        );

        expect(
          find.text('Use My Location'),
          findsOneWidget,
        );

        expect(
          find.text('Find Nearby Restaurants'),
          findsOneWidget,
        );

        expect(
          find.byType(RestaurantCard),
          findsNothing,
        );

        expect(locationService.requestCount, 0);
      },
    );

    // TC-NRW02
    testWidgets(
      'Select 10 km as the default search radius',
          (tester) async {
        await pumpNearbyScreen(
          tester,
          repository,
          locationService,
        );

        final chip = tester.widget<ChoiceChip>(
          find.widgetWithText(
            ChoiceChip,
            '10 km',
          ),
        );

        expect(chip.selected, isTrue);
      },
    );

    // TC-NRW03
    testWidgets(
      'Retrieve location and display nearby restaurants',
          (tester) async {
        await pumpNearbyScreen(
          tester,
          repository,
          locationService,
        );

        await tapText(
          tester,
          'Use My Location',
        );

        expect(
          find.text('Location detected'),
          findsOneWidget,
        );

        expect(
          find.text('Update My Location'),
          findsOneWidget,
        );

        expect(
          find.text('2 restaurants within 10 km'),
          findsOneWidget,
        );

        expect(
          find.byType(RestaurantCard),
          findsNWidgets(2),
        );

        expect(locationService.requestCount, 1);
      },
    );

    // TC-NRW04
    testWidgets(
      'Handle denied location permission and retry',
          (tester) async {
        locationService.nextError =
        const LocationServiceException(
          'Location permission was denied.',
        );

        await pumpNearbyScreen(
          tester,
          repository,
          locationService,
        );

        await tapText(
          tester,
          'Use My Location',
        );

        expect(
          find.text(
            'Location permission was denied.',
          ),
          findsOneWidget,
        );

        expect(
          find.byType(RestaurantCard),
          findsNothing,
        );

        locationService.nextError = null;

        await tapText(
          tester,
          'Use My Location',
        );

        expect(
          find.text('Location detected'),
          findsOneWidget,
        );

        expect(
          find.text(
            'Location permission was denied.',
          ),
          findsNothing,
        );

        expect(locationService.requestCount, 2);
      },
    );

    // TC-NRW05
    testWidgets(
      'Update restaurants when search radius changes',
          (tester) async {
        await pumpNearbyScreen(
          tester,
          repository,
          locationService,
        );

        await tapText(
          tester,
          'Use My Location',
        );

        expect(
          find.text('2 restaurants within 10 km'),
          findsOneWidget,
        );

        await tapText(tester, '5 km');

        expect(
          find.text('2 restaurants within 5 km'),
          findsOneWidget,
        );

        await tapText(tester, '25 km');

        expect(
          find.text('3 restaurants within 25 km'),
          findsOneWidget,
        );

        await tapText(tester, '50 km');

        expect(
          find.text('3 restaurants within 50 km'),
          findsOneWidget,
        );

        await tapText(tester, '10 km');

        expect(
          find.text('2 restaurants within 10 km'),
          findsOneWidget,
        );
      },
    );

    // TC-NRW06
    testWidgets(
      'Sort restaurants from nearest to farthest',
          (tester) async {
        await pumpNearbyScreen(
          tester,
          repository,
          locationService,
        );

        await tapText(
          tester,
          'Use My Location',
        );

        final cards = getRestaurantCards(tester);

        expect(cards.length, 2);

        expect(
          cards[0].restaurant.id,
          'restaurant_001',
        );

        expect(
          cards[1].restaurant.id,
          'restaurant_002',
        );

        expect(
          cards[0].distanceKm!,
          closeTo(0.0, 0.001),
        );

        expect(
          cards[1].distanceKm!,
          closeTo(1.56, 0.05),
        );

        expect(
          cards[0].distanceKm!,
          lessThan(cards[1].distanceKm!),
        );
      },
    );

    // TC-NRW07
    testWidgets(
      'Display calculated restaurant distances',
          (tester) async {
        await pumpNearbyScreen(
          tester,
          repository,
          locationService,
        );

        await tapText(
          tester,
          'Use My Location',
        );

        expect(
          find.text('0.0 km away'),
          findsOneWidget,
        );

        expect(
          find.text('1.6 km away'),
          findsOneWidget,
        );

        expect(
          find.text('Sorted by nearest distance'),
          findsOneWidget,
        );
      },
    );

    // TC-NRW08
    testWidgets(
      'Display empty state when no restaurants are nearby',
          (tester) async {
        locationService.position = FakePosition(
          latitude: 7.2906,
          longitude: 80.6337,
        );

        await pumpNearbyScreen(
          tester,
          repository,
          locationService,
        );

        await tapText(
          tester,
          'Use My Location',
        );

        expect(
          find.text('No Nearby Restaurants'),
          findsOneWidget,
        );

        expect(
          find.byType(RestaurantCard),
          findsNothing,
        );
      },
    );

    // TC-NRW09
    testWidgets(
      'Update nearby results in real time',
          (tester) async {
        await pumpNearbyScreen(
          tester,
          repository,
          locationService,
        );

        await tapText(
          tester,
          'Use My Location',
        );

        expect(
          find.byType(RestaurantCard),
          findsNWidgets(2),
        );

        final restaurants =
        createSampleRestaurants();

        repository.emitRestaurants(
          restaurants
              .where(
                (restaurant) =>
            restaurant.id != 'restaurant_002',
          )
              .toList(),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('1 restaurant within 10 km'),
          findsOneWidget,
        );

        expect(
          find.byType(RestaurantCard),
          findsOneWidget,
        );

        repository.emitRestaurants(restaurants);

        await tester.pumpAndSettle();

        expect(
          find.text('2 restaurants within 10 km'),
          findsOneWidget,
        );

        expect(
          find.byType(RestaurantCard),
          findsNWidgets(2),
        );
      },
    );

    // TC-NRW10
    testWidgets(
      'Exclude inactive restaurants and invalid coordinates',
          (tester) async {
        final restaurants = [
          ...createSampleRestaurants(),

          createRestaurant(
            id: 'restaurant_004',
            name: 'Inactive Restaurant',
            latitude: 9.66,
            longitude: 80.01,
            isActive: false,
          ),

          createRestaurant(
            id: 'restaurant_005',
            name: 'Invalid Location Restaurant',
            latitude: 100.0,
            longitude: 80.01,
          ),
        ];

        await pumpNearbyScreen(
          tester,
          repository,
          locationService,
          restaurants: restaurants,
        );

        await tapText(
          tester,
          'Use My Location',
        );

        expect(
          find.text('Inactive Restaurant'),
          findsNothing,
        );

        expect(
          find.text('Invalid Location Restaurant'),
          findsNothing,
        );

        expect(
          find.byType(RestaurantCard),
          findsNWidgets(2),
        );

        expect(tester.takeException(), isNull);
      },
    );
  });
}