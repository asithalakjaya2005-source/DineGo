import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/restaurant_model.dart';
import 'package:dine_go/repositories/restaurant_repository.dart';
import 'package:dine_go/views/restaurants/restaurant_details_screen.dart';

// Fake repository for testing without Firebase
class FakeRestaurantDetailsRepository extends Fake
    implements RestaurantRepository {
  final controller =
  StreamController<RestaurantModel?>.broadcast(
    sync: true,
  );

  int watchCount = 0;

  String? requestedRestaurantId;

  @override
  Stream<RestaurantModel?> watchRestaurantById(
      String restaurantId,
      ) {
    watchCount++;

    requestedRestaurantId = restaurantId;

    return controller.stream.map(
          (restaurant) => restaurant,
    );
  }

  void emitRestaurant(
      RestaurantModel? restaurant,
      ) {
    controller.add(restaurant);
  }

  void emitError(Object error) {
    controller.addError(error);
  }

  Future<void> close() async {
    await controller.close();
  }
}

// Create sample restaurant data
RestaurantModel createRestaurant({
  String description =
  'Traditional Sri Lankan food.',
  double rating = 0.0,
  int reviewCount = 0,
  bool isActive = true,
}) {
  return RestaurantModel(
    id: 'restaurant_001',
    name: 'DineGo Sample Restaurant',
    description: description,
    category: 'Sri Lankan',
    address: 'Jaffna, Sri Lanka',
    latitude: 9.66,
    longitude: 80.01,
    rating: rating,
    reviewCount: reviewCount,
    imageUrl: '',
    isActive: isActive,
  );
}

// Build the restaurant details screen
Future<void> pumpDetailsScreen(
    WidgetTester tester,
    FakeRestaurantDetailsRepository repository,
    ) async {
  await tester.pumpWidget(
    MaterialApp(
      home: RestaurantDetailsScreen(
        restaurant: createRestaurant(),
        repository: repository,
      ),
    ),
  );
}

// Send restaurant data to the screen
Future<void> loadRestaurant(
    WidgetTester tester,
    FakeRestaurantDetailsRepository repository, {
      RestaurantModel? restaurant,
    }) async {
  repository.emitRestaurant(
    restaurant ?? createRestaurant(),
  );

  await tester.pumpAndSettle();
}

void main() {
  late FakeRestaurantDetailsRepository repository;

  setUp(() {
    repository = FakeRestaurantDetailsRepository();
  });

  tearDown(() async {
    await repository.close();
  });

  group('Restaurant Details Screen Widget Tests', () {
    // TC-RDS01
    testWidgets(
      'Display loading indicator before data arrives',
          (tester) async {
        await pumpDetailsScreen(
          tester,
          repository,
        );

        expect(
          find.byType(CircularProgressIndicator),
          findsOneWidget,
        );

        expect(repository.watchCount, 1);

        expect(
          repository.requestedRestaurantId,
          'restaurant_001',
        );
      },
    );

    // TC-RDS02
    testWidgets(
      'Display restaurant information correctly',
          (tester) async {
        await pumpDetailsScreen(
          tester,
          repository,
        );

        await loadRestaurant(
          tester,
          repository,
        );

        expect(
          find.text('Restaurant Details'),
          findsOneWidget,
        );

        expect(
          find.text('DineGo Sample Restaurant'),
          findsOneWidget,
        );

        expect(
          find.text('Sri Lankan'),
          findsOneWidget,
        );

        expect(
          find.text('About Restaurant'),
          findsOneWidget,
        );

        expect(
          find.text('Traditional Sri Lankan food.'),
          findsOneWidget,
        );

        expect(
          find.text('Location'),
          findsOneWidget,
        );

        expect(
          find.text('Jaffna, Sri Lanka'),
          findsOneWidget,
        );

        expect(
          find.text('Ratings and Reviews'),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    // TC-RDS03
    testWidgets(
      'Display placeholder when image is unavailable',
          (tester) async {
        await pumpDetailsScreen(
          tester,
          repository,
        );

        await loadRestaurant(
          tester,
          repository,
        );

        expect(
          find.byIcon(
            Icons.restaurant_menu_rounded,
          ),
          findsOneWidget,
        );

        expect(
          find.text('Restaurant'),
          findsOneWidget,
        );

        expect(
          find.byType(Image),
          findsNothing,
        );
      },
    );

    // TC-RDS04
    testWidgets(
      'Display no ratings when reviews are unavailable',
          (tester) async {
        await pumpDetailsScreen(
          tester,
          repository,
        );

        await loadRestaurant(
          tester,
          repository,
        );

        expect(
          find.text('New'),
          findsOneWidget,
        );

        expect(
          find.text('(0 reviews)'),
          findsOneWidget,
        );

        expect(
          find.text('No ratings yet'),
          findsOneWidget,
        );

        expect(
          find.text('0 customer reviews'),
          findsOneWidget,
        );
      },
    );

    // TC-RDS05
    testWidgets(
      'Display average rating and review count',
          (tester) async {
        await pumpDetailsScreen(
          tester,
          repository,
        );

        await loadRestaurant(
          tester,
          repository,
          restaurant: createRestaurant(
            rating: 4.5,
            reviewCount: 12,
          ),
        );

        expect(
          find.text('4.5'),
          findsNWidgets(2),
        );

        expect(
          find.text('(12 reviews)'),
          findsOneWidget,
        );

        expect(
          find.text('Based on 12 reviews'),
          findsOneWidget,
        );

        expect(
          find.byIcon(Icons.star_half_rounded),
          findsOneWidget,
        );

        expect(
          find.text('No ratings yet'),
          findsNothing,
        );
      },
    );

    // TC-RDS06
    testWidgets(
      'Update restaurant description in real time',
          (tester) async {
        await pumpDetailsScreen(
          tester,
          repository,
        );

        await loadRestaurant(
          tester,
          repository,
        );

        expect(
          find.text('Traditional Sri Lankan food.'),
          findsOneWidget,
        );

        repository.emitRestaurant(
          createRestaurant(
            description: 'Updated restaurant description.',
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('Updated restaurant description.'),
          findsOneWidget,
        );

        expect(
          find.text('Traditional Sri Lankan food.'),
          findsNothing,
        );
      },
    );

    // TC-RDS07
    testWidgets(
      'Handle inactive restaurant and reactivation',
          (tester) async {
        await pumpDetailsScreen(
          tester,
          repository,
        );

        await loadRestaurant(
          tester,
          repository,
        );

        repository.emitRestaurant(
          createRestaurant(
            isActive: false,
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('Restaurant Unavailable'),
          findsOneWidget,
        );

        expect(
          find.text(
            'This restaurant is currently unavailable.',
          ),
          findsOneWidget,
        );

        expect(
          find.text('DineGo Sample Restaurant'),
          findsNothing,
        );

        repository.emitRestaurant(
          createRestaurant(
            isActive: true,
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('DineGo Sample Restaurant'),
          findsOneWidget,
        );

        expect(
          find.text('Restaurant Unavailable'),
          findsNothing,
        );
      },
    );

    // TC-RDS08
    testWidgets(
      'Handle missing restaurant information',
          (tester) async {
        await pumpDetailsScreen(
          tester,
          repository,
        );

        repository.emitRestaurant(null);

        await tester.pumpAndSettle();

        expect(
          find.text('Restaurant Unavailable'),
          findsOneWidget,
        );

        expect(
          find.text('Try Again'),
          findsOneWidget,
        );

        expect(
          find.text('Back to Restaurants'),
          findsOneWidget,
        );
      },
    );

    // TC-RDS09
    testWidgets(
      'Handle database errors and retry successfully',
          (tester) async {
        await pumpDetailsScreen(
          tester,
          repository,
        );

        repository.emitError(
          StateError('Simulated database error'),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('Unable to Load Restaurant'),
          findsOneWidget,
        );

        final retryButton =
        find.text('Try Again');

        expect(
          retryButton,
          findsOneWidget,
        );

        await tester.tap(retryButton);

        await tester.pump();

        expect(repository.watchCount, 2);

        repository.emitRestaurant(
          createRestaurant(),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('DineGo Sample Restaurant'),
          findsOneWidget,
        );

        expect(
          find.text('Unable to Load Restaurant'),
          findsNothing,
        );
      },
    );

    // TC-RDS10
    testWidgets(
      'Refresh restaurant details and navigate back',
          (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return Center(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.push<void>(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                RestaurantDetailsScreen(
                                  restaurant:
                                  createRestaurant(),
                                  repository: repository,
                                ),
                          ),
                        );
                      },
                      child: const Text('Open Restaurant'),
                    ),
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(
          find.text('Open Restaurant'),
        );

        await tester.pump();

        await tester.pump(
          const Duration(milliseconds: 400),
        );

        await loadRestaurant(
          tester,
          repository,
        );

        expect(
          find.text('DineGo Sample Restaurant'),
          findsOneWidget,
        );

        expect(repository.watchCount, 1);

        await tester.tap(
          find.byTooltip('Refresh restaurant'),
        );

        await tester.pump();

        expect(repository.watchCount, 2);

        await loadRestaurant(
          tester,
          repository,
        );

        expect(
          find.text('DineGo Sample Restaurant'),
          findsOneWidget,
        );

        await tester.tap(
          find.byType(BackButton),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('Open Restaurant'),
          findsOneWidget,
        );

        expect(
          find.text('Restaurant Details'),
          findsNothing,
        );
      },
    );
  });
}