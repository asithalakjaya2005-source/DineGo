import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/restaurant_model.dart';
import 'package:dine_go/services/restaurant_contact_service.dart';
import 'package:dine_go/widgets/restaurant_contact_section.dart';

// Create sample restaurant data for widget testing
RestaurantModel createRestaurant({
  String phoneNumber = '0770000000',
  String whatsappNumber = '+94770000000',
  String email = 'restaurant@example.com',
  String websiteUrl = 'https://example.com',
  double latitude = 9.66,
  double longitude = 80.01,
  bool isActive = true,
}) {
  return RestaurantModel(
    id: 'restaurant_001',
    name: 'DineGo Sample Restaurant',
    description: 'Traditional Sri Lankan food.',
    category: 'Sri Lankan',
    address: 'Jaffna, Sri Lanka',
    latitude: latitude,
    longitude: longitude,
    rating: 4.5,
    reviewCount: 2,
    imageUrl: '',
    isActive: isActive,
    openingTime: '09:00',
    closingTime: '22:00',
    phoneNumber: phoneNumber,
    whatsappNumber: whatsappNumber,
    email: email,
    websiteUrl: websiteUrl,
  );
}

// Display the contact section inside a test application
Future<void> pumpContactSection(
  WidgetTester tester, {
  RestaurantModel? restaurant,
  RestaurantContactService? contactService,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: RestaurantContactSection(
            restaurant: restaurant ?? createRestaurant(),
            contactService:
                contactService ??
                RestaurantContactService(launcher: (uri) async => true),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

// Tap a contact button safely
Future<void> tapContactAction(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));

  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('Restaurant Contact Section Widget Tests', () {
    // TC-CW01
    testWidgets('Display restaurant contact information correctly', (
      tester,
    ) async {
      await pumpContactSection(tester);

      expect(find.text('Contact Restaurant'), findsOneWidget);

      expect(find.text('Phone Number'), findsOneWidget);

      expect(find.text('+94770000000'), findsNWidgets(2));

      expect(find.text('WhatsApp'), findsOneWidget);

      expect(find.text('restaurant@example.com'), findsOneWidget);

      expect(find.text('Website'), findsOneWidget);

      expect(find.text('Get Directions'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    // TC-CW02
    testWidgets('Launch the phone dialler when phone contact is tapped', (
      tester,
    ) async {
      Uri? launchedUri;

      final service = RestaurantContactService(
        launcher: (uri) async {
          launchedUri = uri;
          return true;
        },
      );

      await pumpContactSection(tester, contactService: service);

      await tapContactAction(tester, 'contact_call');

      expect(launchedUri, isNotNull);
      expect(launchedUri!.scheme, 'tel');
      expect(launchedUri!.path, '+94770000000');
    });

    // TC-CW03
    testWidgets('Launch WhatsApp when the contact item is tapped', (
      tester,
    ) async {
      Uri? launchedUri;

      final service = RestaurantContactService(
        launcher: (uri) async {
          launchedUri = uri;
          return true;
        },
      );

      await pumpContactSection(tester, contactService: service);

      await tapContactAction(tester, 'contact_whatsapp');

      expect(launchedUri, isNotNull);
      expect(launchedUri!.host, 'wa.me');

      expect(launchedUri!.path, '/94770000000');

      expect(launchedUri!.queryParameters['text'], contains('DineGo'));
    });

    // TC-CW04
    testWidgets('Launch the email application', (tester) async {
      Uri? launchedUri;

      final service = RestaurantContactService(
        launcher: (uri) async {
          launchedUri = uri;
          return true;
        },
      );

      await pumpContactSection(tester, contactService: service);

      await tapContactAction(tester, 'contact_email');

      expect(launchedUri, isNotNull);
      expect(launchedUri!.scheme, 'mailto');

      expect(launchedUri!.path, 'restaurant@example.com');
    });

    // TC-CW05
    testWidgets('Launch the restaurant website', (tester) async {
      Uri? launchedUri;

      final service = RestaurantContactService(
        launcher: (uri) async {
          launchedUri = uri;
          return true;
        },
      );

      await pumpContactSection(tester, contactService: service);

      await tapContactAction(tester, 'contact_website');

      expect(launchedUri, isNotNull);

      expect(launchedUri.toString(), 'https://example.com');
    });

    // TC-CW06
    testWidgets('Launch Google Maps with correct destination', (tester) async {
      Uri? launchedUri;

      final service = RestaurantContactService(
        launcher: (uri) async {
          launchedUri = uri;
          return true;
        },
      );

      await pumpContactSection(tester, contactService: service);

      await tapContactAction(tester, 'contact_directions');

      expect(launchedUri, isNotNull);

      expect(launchedUri!.host, 'www.google.com');

      expect(launchedUri!.queryParameters['destination'], '9.66,80.01');
    });

    // TC-CW07
    testWidgets('Display unavailable contact information', (tester) async {
      final restaurant = createRestaurant(
        phoneNumber: '',
        whatsappNumber: '',
        email: '',
        websiteUrl: '',
      );

      await pumpContactSection(tester, restaurant: restaurant);

      expect(
        find.text(
          'Contact information is not currently '
          'available for this restaurant.',
        ),
        findsOneWidget,
      );

      expect(find.text('Not available'), findsNWidgets(4));

      expect(find.text('Get Directions'), findsOneWidget);
    });

    // TC-CW08
    testWidgets('Disable unavailable contact actions', (tester) async {
      int launchCount = 0;

      final service = RestaurantContactService(
        launcher: (uri) async {
          launchCount++;
          return true;
        },
      );

      final restaurant = createRestaurant(phoneNumber: '');

      await pumpContactSection(
        tester,
        restaurant: restaurant,
        contactService: service,
      );

      final finder = find.byKey(const ValueKey('contact_call'));

      final phoneItem = tester.widget<InkWell>(finder);

      expect(phoneItem.onTap, isNull);

      await tapContactAction(tester, 'contact_call');

      expect(launchCount, 0);
    });

    // TC-CW09
    testWidgets('Disable directions for invalid coordinates', (tester) async {
      final restaurant = createRestaurant(latitude: 100, longitude: 200);

      await pumpContactSection(tester, restaurant: restaurant);

      final button = tester.widget<ElevatedButton>(
        find.byKey(const ValueKey('contact_directions')),
      );

      expect(button.onPressed, isNull);

      expect(find.text('Directions Unavailable'), findsOneWidget);
    });

    // TC-CW10
    testWidgets('Display an error message when a launch fails', (tester) async {
      final service = RestaurantContactService(launcher: (uri) async => false);

      await pumpContactSection(tester, contactService: service);

      await tapContactAction(tester, 'contact_call');

      expect(find.text('Unable to open the phone dialler.'), findsOneWidget);

      expect(find.byType(SnackBar), findsOneWidget);
    });

    // TC-CW11
    testWidgets('Handle external application launch exceptions', (
      tester,
    ) async {
      final service = RestaurantContactService(
        launcher: (uri) async {
          throw StateError('Simulated launch exception');
        },
      );

      await pumpContactSection(tester, contactService: service);

      await tapContactAction(tester, 'contact_website');

      expect(
        find.text('Unable to open the restaurant website.'),
        findsOneWidget,
      );

      expect(tester.takeException(), isNull);
    });

    // TC-CW12
    testWidgets('Display loading indicator and prevent repeated taps', (
      tester,
    ) async {
      final completer = Completer<bool>();

      int launchCount = 0;

      final service = RestaurantContactService(
        launcher: (uri) {
          launchCount++;
          return completer.future;
        },
      );

      await pumpContactSection(tester, contactService: service);

      final phoneFinder = find.byKey(const ValueKey('contact_call'));

      await tester.ensureVisible(phoneFinder);
      await tester.tap(phoneFinder);
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      expect(launchCount, 1);

      final phoneItem = tester.widget<InkWell>(phoneFinder);

      expect(phoneItem.onTap, isNull);

      final whatsappItem = tester.widget<InkWell>(
        find.byKey(const ValueKey('contact_whatsapp')),
      );

      expect(whatsappItem.onTap, isNull);

      await tester.tap(phoneFinder);
      await tester.pump();

      expect(launchCount, 1);

      completer.complete(true);

      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);

      final updatedPhoneItem = tester.widget<InkWell>(phoneFinder);

      expect(updatedPhoneItem.onTap, isNotNull);
    });

    // TC-CW13
    testWidgets('Hide contact section for inactive restaurants', (
      tester,
    ) async {
      await pumpContactSection(
        tester,
        restaurant: createRestaurant(isActive: false),
      );

      expect(find.text('Contact Restaurant'), findsNothing);

      expect(find.text('Get Directions'), findsNothing);

      expect(find.byKey(const ValueKey('contact_call')), findsNothing);
    });

    // TC-CW14
    testWidgets('Display contact section on a narrow mobile screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);

      tester.view.devicePixelRatio = 1.0;

      addTearDown(tester.view.resetPhysicalSize);

      addTearDown(tester.view.resetDevicePixelRatio);

      await pumpContactSection(tester);

      expect(find.text('Contact Restaurant'), findsOneWidget);

      final directions = find.byKey(const ValueKey('contact_directions'));

      await tester.ensureVisible(directions);
      await tester.pumpAndSettle();

      expect(directions, findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    // TC-CW15
    testWidgets('Safely handle widget disposal during a contact launch', (
      tester,
    ) async {
      final completer = Completer<bool>();

      final service = RestaurantContactService(
        launcher: (uri) => completer.future,
      );

      await pumpContactSection(tester, contactService: service);

      final finder = find.byKey(const ValueKey('contact_call'));

      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Remove the contact section before launch completes
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: Text('Another Screen'))),
      );

      completer.complete(false);

      await tester.pumpAndSettle();

      expect(find.text('Another Screen'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
