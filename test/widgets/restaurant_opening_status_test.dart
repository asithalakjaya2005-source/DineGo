
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/restaurant_model.dart';
import 'package:dine_go/widgets/restaurant_opening_status.dart';

RestaurantModel createRestaurant({
  String openingTime = '09:00',
  String closingTime = '22:00',
  bool isActive = true,
}) {
  return RestaurantModel(
    id: 'restaurant_001',
    name: 'Test Restaurant',
    description: 'Opening status widget test.',
    category: 'Sri Lankan',
    address: 'Jaffna, Sri Lanka',
    latitude: 9.66,
    longitude: 80.01,
    rating: 0.0,
    reviewCount: 0,
    imageUrl: '',
    isActive: isActive,
    openingTime: openingTime,
    closingTime: closingTime,
  );
}

DateTime sriLankaTime(int hour, int minute) {
  return DateTime.utc(
    2026,
    12,
    16,
    hour,
    minute,
  ).subtract(
    const Duration(hours: 5, minutes: 30),
  );
}

Widget buildTestWidget({
  required RestaurantModel restaurant,
  required DateTime Function() clock,
  bool showHours = true,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),

        child: RestaurantOpeningStatusWidget(
          restaurant: restaurant,
          showHours: showHours,
          clock: clock,
        ),
      ),
    ),
  );
}

// Remove the widget and dispose its refresh timer
Future<void> disposeTestWidget(
    WidgetTester tester,
    ) async {
  await tester.pumpWidget(
    const SizedBox.shrink(),
  );

  await tester.pump();
}

void main() {
  group('Restaurant Opening Status Widget Tests', () {
    testWidgets(
      'TC-OW01 - Display Open Now status',
          (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            restaurant: createRestaurant(),
            clock: () => sriLankaTime(12, 0),
          ),
        );

        expect(
          find.text('Open Now'),
          findsOneWidget,
        );

        expect(
          find.text('09:00 AM - 10:00 PM'),
          findsOneWidget,
        );

        expect(
          find.text('Closed'),
          findsNothing,
        );

        await disposeTestWidget(tester);
      },
    );

    testWidgets(
      'TC-OW02 - Display Closed status',
          (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            restaurant: createRestaurant(),
            clock: () => sriLankaTime(23, 0),
          ),
        );

        expect(
          find.text('Closed'),
          findsOneWidget,
        );

        expect(
          find.text('Open Now'),
          findsNothing,
        );

        expect(
          find.text('09:00 AM - 10:00 PM'),
          findsOneWidget,
        );

        await disposeTestWidget(tester);
      },
    );

    testWidgets(
      'TC-OW03 - Display Hours Unavailable',
          (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            restaurant: createRestaurant(
              openingTime: '',
              closingTime: '',
            ),

            clock: () => sriLankaTime(12, 0),
          ),
        );

        expect(
          find.text('Hours Unavailable'),
          findsOneWidget,
        );

        expect(
          find.text('Open Now'),
          findsNothing,
        );

        expect(
          find.text('Closed'),
          findsNothing,
        );

        await disposeTestWidget(tester);
      },
    );

    testWidgets(
      'TC-OW04 - Hide opening hours when disabled',
          (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            restaurant: createRestaurant(),

            clock: () => sriLankaTime(12, 0),

            showHours: false,
          ),
        );

        expect(
          find.text('Open Now'),
          findsOneWidget,
        );

        expect(
          find.text('09:00 AM - 10:00 PM'),
          findsNothing,
        );

        await disposeTestWidget(tester);
      },
    );

    testWidgets(
      'TC-OW05 - Automatic status refresh',
          (tester) async {
        DateTime currentTime = sriLankaTime(21, 59);

        await tester.pumpWidget(
          buildTestWidget(
            restaurant: createRestaurant(),
            clock: () => currentTime,
          ),
        );

        expect(
          find.text('Open Now'),
          findsOneWidget,
        );

        // Move the test clock to closing time
        currentTime = sriLankaTime(22, 0);

        // Trigger the periodic refresh timer
        await tester.pump(
          const Duration(seconds: 30),
        );

        expect(
          find.text('Closed'),
          findsOneWidget,
        );

        expect(
          find.text('Open Now'),
          findsNothing,
        );

        await disposeTestWidget(tester);
      },
    );

    testWidgets(
      'TC-OW06 - Update restaurant opening hours',
          (tester) async {
        final currentTime = sriLankaTime(12, 0);

        await tester.pumpWidget(
          buildTestWidget(
            restaurant: createRestaurant(),
            clock: () => currentTime,
          ),
        );

        expect(
          find.text('Open Now'),
          findsOneWidget,
        );

        // Simulate updated restaurant information
        await tester.pumpWidget(
          buildTestWidget(
            restaurant: createRestaurant(
              openingTime: '17:00',
              closingTime: '23:00',
            ),

            clock: () => currentTime,
          ),
        );

        expect(
          find.text('Closed'),
          findsOneWidget,
        );

        expect(
          find.text('05:00 PM - 11:00 PM'),
          findsOneWidget,
        );

        expect(
          find.text('09:00 AM - 10:00 PM'),
          findsNothing,
        );

        await disposeTestWidget(tester);
      },
    );

    testWidgets(
      'TC-OW07 - Dispose automatic refresh timer',
          (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            restaurant: createRestaurant(),
            clock: () => sriLankaTime(12, 0),
          ),
        );

        expect(
          find.text('Open Now'),
          findsOneWidget,
        );

        await disposeTestWidget(tester);

        // Ensure the timer does not update a disposed widget
        await tester.pump(
          const Duration(minutes: 2),
        );

        expect(
          tester.takeException(),
          isNull,
        );

        expect(
          find.byType(RestaurantOpeningStatusWidget),
          findsNothing,
        );
      },
    );
  });
}
