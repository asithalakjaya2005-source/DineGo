import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/restaurant_model.dart';
import 'package:dine_go/models/review_model.dart';
import 'package:dine_go/repositories/restaurant_repository.dart';
import 'package:dine_go/utils/rating_utils.dart';
import 'package:dine_go/widgets/rating_summary_card.dart';
import 'package:dine_go/widgets/star_rating.dart';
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

// Create sample customer reviews
List<ReviewModel> createReviews(
    List<int> ratings,
    ) {
  return List.generate(
    ratings.length,
        (index) => ReviewModel(
      id: 'user_$index',
      restaurantId: 'restaurant_001',
      userId: 'user_$index',
      authorName: 'Customer $index',
      rating: ratings[index],
      comment: 'Sample restaurant review.',
    ),
  );
}

// Build the rating summary using test data
// without initialising Firebase services
Widget buildTestReviews(
    RestaurantModel restaurant, {
      List<ReviewModel> reviews = const [],
    }) {
  final restaurantReviews = reviews.where(
        (review) =>
    review.restaurantId == restaurant.id,
  );

  return RatingSummaryCard(
    key: ValueKey(
      'test_reviews_${restaurant.id}',
    ),

    summary: RatingSummary.fromReviews(
      restaurantReviews,
    ),
  );
}

// Build the restaurant details screen
Future<void> pumpDetailsScreen(
    WidgetTester tester,
    FakeRestaurantDetailsRepository repository, {
      List<ReviewModel> reviews = const [],
    }) async {
  await tester.pumpWidget(
    MaterialApp(
      home: RestaurantDetailsScreen(
        restaurant: createRestaurant(),

        repository: repository,

        reviewsBuilder: (restaurant) {
          return buildTestReviews(
            restaurant,
            reviews: reviews,
          );
        },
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

    // TC-RDS01: Display loading indicator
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

        expect(
          find.byType(RatingSummaryCard),
          findsNothing,
        );
      },
    );

    // TC-RDS02: Display restaurant information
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
          find.text('Ratings & Reviews'),
          findsOneWidget,
        );

        expect(
          find.byType(RatingSummaryCard),
          findsOneWidget,
        );

        expect(
          find.byKey(
            const ValueKey(
              'test_reviews_restaurant_001',
            ),
          ),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    // TC-RDS03: Display image placeholder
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

        expect(tester.takeException(), isNull);
      },
    );

    // TC-RDS04: Handle restaurants without reviews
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

          // Old stored ratings must not be displayed
          restaurant: createRestaurant(
            rating: 4.5,
            reviewCount: 12,
          ),
        );

        expect(
          find.text('Ratings & Reviews'),
          findsOneWidget,
        );

        expect(
          find.text('No Reviews Yet'),
          findsOneWidget,
        );

        expect(
          find.text(
            'Be the first to share your experience '
                'and rate this restaurant.',
          ),
          findsOneWidget,
        );

        expect(
          find.text('4.5'),
          findsNothing,
        );

        expect(
          find.text('Based on 12 reviews'),
          findsNothing,
        );

        final summaryCard =
        tester.widget<RatingSummaryCard>(
          find.byType(RatingSummaryCard),
        );

        expect(
          summaryCard.summary.reviewCount,
          0,
        );

        expect(
          summaryCard.summary.averageRating,
          0.0,
        );

        expect(tester.takeException(), isNull);
      },
    );

    // TC-RDS05: Display calculated average rating
    testWidgets(
      'Display average rating and review count',
          (tester) async {
        final sampleReviews = createReviews([
          5, 5, 5, 5, 5, 5,
          4, 4, 4, 4, 4, 4,
        ]);

        await pumpDetailsScreen(
          tester,
          repository,
          reviews: sampleReviews,
        );

        await loadRestaurant(
          tester,
          repository,

          // Use different stored values to verify
          // that stale ratings are not displayed
          restaurant: createRestaurant(
            rating: 1.0,
            reviewCount: 99,
          ),
        );

        expect(
          find.text('4.5'),
          findsOneWidget,
        );

        expect(
          find.text('Based on 12 reviews'),
          findsOneWidget,
        );

        expect(
          find.text('Excellent'),
          findsOneWidget,
        );

        expect(
          find.text('No Reviews Yet'),
          findsNothing,
        );

        expect(
          find.text('Based on 99 reviews'),
          findsNothing,
        );

        expect(
          find.text('1.0'),
          findsNothing,
        );

        // Verify the displayed star rating
        final starRating =
        tester.widget<StarRating>(
          find.byType(StarRating),
        );

        expect(starRating.rating, 4.5);

        // Verify all five rating distribution bars
        expect(
          find.byType(LinearProgressIndicator),
          findsNWidgets(5),
        );

        final summaryCard =
        tester.widget<RatingSummaryCard>(
          find.byType(RatingSummaryCard),
        );

        expect(
          summaryCard.summary.reviewCount,
          12,
        );

        expect(
          summaryCard.summary.averageRating,
          4.5,
        );

        expect(
          summaryCard.summary.countForRating(5),
          6,
        );

        expect(
          summaryCard.summary.countForRating(4),
          6,
        );

        expect(
          summaryCard.summary.percentageForRating(5),
          50.0,
        );

        expect(
          summaryCard.summary.percentageForRating(4),
          50.0,
        );

        expect(tester.takeException(), isNull);
      },
    );

    // TC-RDS06: Update restaurant details in real time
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
            description:
            'Updated restaurant description.',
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

        expect(
          find.byType(RatingSummaryCard),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    // TC-RDS07: Handle restaurant availability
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

        expect(
          find.byType(RatingSummaryCard),
          findsNothing,
        );

        // Reactivate the restaurant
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

        expect(
          find.byType(RatingSummaryCard),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    // TC-RDS08: Handle missing restaurant data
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

        expect(
          find.byType(RatingSummaryCard),
          findsNothing,
        );

        expect(tester.takeException(), isNull);
      },
    );

    // TC-RDS09: Handle errors and retry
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

        expect(
          find.byType(RatingSummaryCard),
          findsNothing,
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

        expect(
          find.byType(RatingSummaryCard),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    // TC-RDS10: Refresh details and navigate back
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
                            builder: (_) {
                              return RestaurantDetailsScreen(
                                restaurant:
                                createRestaurant(),

                                repository: repository,

                                reviewsBuilder:
                                    (restaurant) {
                                  return buildTestReviews(
                                    restaurant,
                                  );
                                },
                              );
                            },
                          ),
                        );
                      },

                      child: const Text(
                        'Open Restaurant',
                      ),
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

        expect(
          find.byType(RatingSummaryCard),
          findsOneWidget,
        );

        // Refresh restaurant information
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

        expect(
          find.byType(RatingSummaryCard),
          findsOneWidget,
        );

        // Return to the previous screen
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

        expect(
          find.byType(RatingSummaryCard),
          findsNothing,
        );

        expect(tester.takeException(), isNull);
      },
    );
  });
}