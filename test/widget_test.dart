import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/main.dart';
import 'package:dine_go/views/splash/splash_screen.dart';

void main() {
  testWidgets(
    'DineGo splash screen displays correctly',

        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MyApp(
          home: SplashScreen(),
        ),
      );

      expect(
        find.byType(SplashScreen),
        findsOneWidget,
      );

      expect(
        find.text(
          'DineGo',
          findRichText: true,
        ),
        findsOneWidget,
      );

      expect(
        find.text('Discover. Dine. Review.'),
        findsOneWidget,
      );

      expect(
        find.byIcon(Icons.restaurant_menu_rounded),
        findsOneWidget,
      );

      expect(
        find.byType(CircularProgressIndicator),
        findsOneWidget,
      );

      expect(
        find.text('Version 1.0.0'),
        findsOneWidget,
      );
    },
  );
}