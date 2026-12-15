import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/restaurant_model.dart';
import 'package:dine_go/models/review_model.dart';
import 'package:dine_go/widgets/restaurant_card.dart';
import 'package:dine_go/widgets/restaurant_rating_badge.dart';

// Create sample restaurant data
RestaurantModel createRestaurant({
  double rating = 4.5,
  int reviewCount = 12,
  String imageUrl = '',
}) {
  return RestaurantModel(
    id: 'restaurant_001',
    name: 'DineGo Sample Restaurant',
    description: 'Traditional Sri Lankan food.',
    category: 'Sri Lankan',
    address: 'Jaffna, Sri Lanka',
    latitude: 9.66,
    longitude: 80.01,
    rating: rating,
    reviewCount: reviewCount,
    imageUrl: imageUrl,
    isActive: true,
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

// Build the restaurant card inside a test application
Future<void> pumpRestaurantCard(
    WidgetTester tester, {
      RestaurantModel? restaurant,
      VoidCallback? onTap,
      VoidCallback? onFavoriteTap,
      bool isFavorite = false,
      double? distanceKm,
      List<ReviewModel> reviews = const [],
    }) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Center(
            child: SizedBox(
              width: 360,

              child: RestaurantCard(
                restaurant:
                restaurant ?? createRestaurant(),

                onTap: onTap ?? () {},

                onFavoriteTap: onFavoriteTap,

                isFavorite: isFavorite,

                distanceKm: distanceKm,

                // Supply sample reviews without Firebase
                watchReviews: (restaurantId) {
                  return Stream<List<ReviewModel>>.value(
                    reviews
                        .where(
                          (review) =>
                      review.restaurantId ==
                          restaurantId,
                    )
                        .toList(growable: false),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  group('Restaurant Card Widget Tests', () {

    // TC-RCW01: Display restaurant information
    testWidgets(
      'Display restaurant information correctly',
          (tester) async {
        await pumpRestaurantCard(tester);

        expect(
          find.text('DineGo Sample Restaurant'),
          findsOneWidget,
        );

        expect(
          find.text('Sri Lankan'),
          findsOneWidget,
        );

        expect(
          find.text('Jaffna, Sri Lanka'),
          findsOneWidget,
        );

        expect(
          find.text('Traditional Sri Lankan food.'),
          findsOneWidget,
        );

        expect(
          find.byType(RestaurantRatingBadge),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    // TC-RCW02: Display image placeholder
    testWidgets(
      'Display placeholder when image is unavailable',
          (tester) async {
        await pumpRestaurantCard(tester);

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

    // TC-RCW03: Display calculated rating and review count
    testWidgets(
      'Display average rating and review count',
          (tester) async {
        final sampleReviews = createReviews([
          5, 5, 5, 5, 5, 5,
          4, 4, 4, 4, 4, 4,
        ]);

        await pumpRestaurantCard(
          tester,

          // Stored values are intentionally different
          // from the actual customer reviews
          restaurant: createRestaurant(
            rating: 1.0,
            reviewCount: 99,
          ),

          reviews: sampleReviews,
        );

        expect(
          find.byIcon(Icons.star_rounded),
          findsOneWidget,
        );

        // Average rating must be calculated from reviews
        expect(
          find.text('4.5'),
          findsOneWidget,
        );

        expect(
          find.text('(12 reviews)'),
          findsOneWidget,
        );

        // Old stored rating must not be displayed
        expect(
          find.text('1.0'),
          findsNothing,
        );

        expect(
          find.text('(99 reviews)'),
          findsNothing,
        );

        expect(
          find.text('New'),
          findsNothing,
        );

        expect(
          find.text('Rating unavailable'),
          findsNothing,
        );

        expect(tester.takeException(), isNull);
      },
    );

    // TC-RCW04: Handle restaurants without reviews
    testWidgets(
      'Display New when restaurant has no reviews',
          (tester) async {
        await pumpRestaurantCard(
          tester,

          // Verify that old rating values are ignored
          restaurant: createRestaurant(
            rating: 4.5,
            reviewCount: 12,
          ),

          reviews: const [],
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
          find.text('4.5'),
          findsNothing,
        );

        expect(
          find.text('(12 reviews)'),
          findsNothing,
        );

        expect(
          find.text('Rating unavailable'),
          findsNothing,
        );

        expect(tester.takeException(), isNull);
      },
    );

    // TC-RCW05: View Details button callback
    testWidgets(
      'Execute callback when View Details is pressed',
          (tester) async {
        int tapCount = 0;

        await pumpRestaurantCard(
          tester,

          onTap: () {
            tapCount++;
          },
        );

        final button = find.text('View Details');

        expect(button, findsOneWidget);

        await tester.ensureVisible(button);

        await tester.tap(button);

        await tester.pumpAndSettle();

        expect(tapCount, 1);

        expect(tester.takeException(), isNull);
      },
    );

    // TC-RCW06: Hide unavailable favorite button
    testWidgets(
      'Hide favorite button when callback is unavailable',
          (tester) async {
        await pumpRestaurantCard(tester);

        expect(
          find.byIcon(
            Icons.favorite_border_rounded,
          ),
          findsNothing,
        );

        expect(
          find.byIcon(
            Icons.favorite_rounded,
          ),
          findsNothing,
        );

        expect(tester.takeException(), isNull);
      },
    );

    // TC-RCW07: Add favorite callback
    testWidgets(
      'Display add favorite button and execute callback',
          (tester) async {
        int favoriteTapCount = 0;

        await pumpRestaurantCard(
          tester,

          isFavorite: false,

          onFavoriteTap: () {
            favoriteTapCount++;
          },
        );

        expect(
          find.byIcon(
            Icons.favorite_border_rounded,
          ),
          findsOneWidget,
        );

        final favoriteButton =
        find.byTooltip('Add to favorites');

        expect(
          favoriteButton,
          findsOneWidget,
        );

        await tester.tap(favoriteButton);

        await tester.pumpAndSettle();

        expect(favoriteTapCount, 1);

        expect(tester.takeException(), isNull);
      },
    );

    // TC-RCW08: Remove favorite callback
    testWidgets(
      'Display remove favorite button and execute callback',
          (tester) async {
        int favoriteTapCount = 0;

        await pumpRestaurantCard(
          tester,

          isFavorite: true,

          onFavoriteTap: () {
            favoriteTapCount++;
          },
        );

        expect(
          find.byIcon(
            Icons.favorite_rounded,
          ),
          findsOneWidget,
        );

        final favoriteButton =
        find.byTooltip('Remove from favorites');

        expect(
          favoriteButton,
          findsOneWidget,
        );

        await tester.tap(favoriteButton);

        await tester.pumpAndSettle();

        expect(favoriteTapCount, 1);

        expect(tester.takeException(), isNull);
      },
    );

    // TC-RCW09: Display valid restaurant distance
    testWidgets(
      'Display valid restaurant distance',
          (tester) async {
        await pumpRestaurantCard(
          tester,

          distanceKm: 2.5,
        );

        expect(
          find.text('2.5 km away'),
          findsOneWidget,
        );

        expect(
          find.byIcon(Icons.near_me_outlined),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    // TC-RCW10: Hide invalid restaurant distance
    testWidgets(
      'Hide unavailable or invalid restaurant distance',
          (tester) async {
        final invalidDistances = <double?>[
          null,
          -5.0,
          double.nan,
          double.infinity,
        ];

        for (final distance in invalidDistances) {
          await pumpRestaurantCard(
            tester,

            distanceKm: distance,
          );

          expect(
            find.textContaining('km away'),
            findsNothing,
          );

          expect(
            find.byIcon(Icons.near_me_outlined),
            findsNothing,
          );

          expect(
            tester.takeException(),
            isNull,
          );
        }
      },
    );
  });
}