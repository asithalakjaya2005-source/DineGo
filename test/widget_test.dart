import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/main.dart';
import 'package:dine_go/views/splash/splash_screen.dart';

void main() {
  testWidgets('DineGo splash screen displays correctly',
          (WidgetTester tester) async {
        await tester.pumpWidget(const MyApp());

        // Verify splash screen
        expect(find.byType(SplashScreen), findsOneWidget);

        // Verify application name
        expect(
          find.text('DineGo', findRichText: true),
          findsOneWidget,
        );

        // Verify application tagline
        expect(
          find.text('Discover. Dine. Review.'),
          findsOneWidget,
        );

        // Verify application logo
        expect(
          find.byIcon(Icons.restaurant_menu_rounded),
          findsOneWidget,
        );

        // Verify loading indicator
        expect(
          find.byType(CircularProgressIndicator),
          findsOneWidget,
        );

        // Verify application version
        expect(find.text('Version 1.0.0'), findsOneWidget);
      });
}