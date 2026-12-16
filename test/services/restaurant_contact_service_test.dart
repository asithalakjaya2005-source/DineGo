import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/restaurant_model.dart';
import 'package:dine_go/services/restaurant_contact_service.dart';

// Create sample restaurant data for testing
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

void main() {
  const service = RestaurantContactService();

  group('Restaurant Contact Service Tests', () {
    // TC-CS01
    test('Generate a valid phone call URI', () {
      final restaurant = createRestaurant();

      final uri = service.buildPhoneUri(restaurant);

      expect(uri, isNotNull);
      expect(uri!.scheme, 'tel');
      expect(uri.path, '+94770000000');
    });

    // TC-CS02
    test('Generate a valid WhatsApp chat URL', () {
      final restaurant = createRestaurant();

      final uri = service.buildWhatsappUri(restaurant);

      expect(uri, isNotNull);
      expect(uri!.scheme, 'https');
      expect(uri.host, 'wa.me');
      expect(uri.path, '/94770000000');

      expect(uri.queryParameters['text'], contains(restaurant.name));

      expect(uri.queryParameters['text'], contains('DineGo'));
    });

    // TC-CS03
    test('Generate a valid email URI', () {
      final restaurant = createRestaurant();

      final uri = service.buildEmailUri(restaurant);

      expect(uri, isNotNull);
      expect(uri!.scheme, 'mailto');
      expect(uri.path, restaurant.email);

      expect(
        uri.queryParameters['subject'],
        'Restaurant Enquiry - DineGo Sample Restaurant',
      );

      expect(uri.queryParameters['body'], contains(restaurant.name));
    });

    // TC-CS04
    test('Generate a valid restaurant website URL', () {
      final restaurant = createRestaurant();

      final uri = service.buildWebsiteUri(restaurant);

      expect(uri, isNotNull);

      expect(uri.toString(), 'https://example.com');
    });

    // TC-CS05
    test('Generate a valid Google Maps directions URL', () {
      final restaurant = createRestaurant();

      final uri = service.buildDirectionsUri(restaurant);

      expect(uri, isNotNull);
      expect(uri!.scheme, 'https');
      expect(uri.host, 'www.google.com');
      expect(uri.path, '/maps/dir/');

      expect(uri.queryParameters['api'], '1');

      expect(uri.queryParameters['destination'], '9.66,80.01');
    });

    // TC-CS06
    test('Handle missing contact information', () {
      final restaurant = createRestaurant(
        phoneNumber: '',
        whatsappNumber: '',
        email: '',
        websiteUrl: '',
      );

      expect(service.buildPhoneUri(restaurant), isNull);

      expect(service.buildWhatsappUri(restaurant), isNull);

      expect(service.buildEmailUri(restaurant), isNull);

      expect(service.buildWebsiteUri(restaurant), isNull);

      expect(service.buildDirectionsUri(restaurant), isNotNull);
    });

    // TC-CS07
    test('Reject invalid restaurant contact data', () {
      final restaurant = createRestaurant(
        phoneNumber: 'invalid-number',
        whatsappNumber: '123',
        email: 'invalid-email',
        websiteUrl: 'javascript:alert(1)',
      );

      expect(service.buildPhoneUri(restaurant), isNull);

      expect(service.buildWhatsappUri(restaurant), isNull);

      expect(service.buildEmailUri(restaurant), isNull);

      expect(service.buildWebsiteUri(restaurant), isNull);
    });

    // TC-CS08
    test('Reject invalid restaurant coordinates', () {
      final restaurant = createRestaurant(latitude: 100, longitude: 200);

      expect(service.buildDirectionsUri(restaurant), isNull);

      expect(
        service.isActionAvailable(
          restaurant: restaurant,
          action: RestaurantContactAction.directions,
        ),
        isFalse,
      );
    });

    // TC-CS09
    test('Enable all valid contact actions', () {
      final restaurant = createRestaurant();

      for (final action in RestaurantContactAction.values) {
        expect(
          service.isActionAvailable(restaurant: restaurant, action: action),
          isTrue,
          reason: '${action.name} should be available',
        );
      }
    });

    // TC-CS10
    test('Disable contact actions for inactive restaurants', () {
      final restaurant = createRestaurant(isActive: false);

      for (final action in RestaurantContactAction.values) {
        expect(
          service.isActionAvailable(restaurant: restaurant, action: action),
          isFalse,
        );
      }
    });

    // TC-CS11
    test('Successfully launch all valid contact actions', () async {
      final launchedUris = <Uri>[];

      final testService = RestaurantContactService(
        launcher: (uri) async {
          launchedUris.add(uri);
          return true;
        },
      );

      final restaurant = createRestaurant();

      final results = [
        await testService.callRestaurant(restaurant),
        await testService.openWhatsapp(restaurant),
        await testService.sendEmail(restaurant),
        await testService.openWebsite(restaurant),
        await testService.openDirections(restaurant),
      ];

      for (final result in results) {
        expect(result.success, isTrue);
        expect(result.message, isNotEmpty);
      }

      expect(launchedUris.length, 5);

      expect(launchedUris[0].scheme, 'tel');
      expect(launchedUris[1].host, 'wa.me');
      expect(launchedUris[2].scheme, 'mailto');
      expect(launchedUris[3].host, 'example.com');
      expect(launchedUris[4].host, 'www.google.com');
    });

    // TC-CS12
    test('Prevent launching unavailable contact actions', () async {
      int launchCount = 0;

      final testService = RestaurantContactService(
        launcher: (uri) async {
          launchCount++;
          return true;
        },
      );

      final restaurant = createRestaurant(phoneNumber: '');

      final result = await testService.callRestaurant(restaurant);

      expect(result.success, isFalse);

      expect(result.message, 'Restaurant phone number is not available.');

      expect(launchCount, 0);
    });

    // TC-CS13
    test('Prevent launching actions for inactive restaurants', () async {
      int launchCount = 0;

      final testService = RestaurantContactService(
        launcher: (uri) async {
          launchCount++;
          return true;
        },
      );

      final restaurant = createRestaurant(isActive: false);

      for (final action in RestaurantContactAction.values) {
        final result = await testService.performAction(
          restaurant: restaurant,
          action: action,
        );

        expect(result.success, isFalse);

        expect(result.message, 'This restaurant is currently unavailable.');
      }

      expect(launchCount, 0);
    });

    // TC-CS14
    test('Handle unsuccessful external application launches', () async {
      final testService = RestaurantContactService(
        launcher: (uri) async {
          return false;
        },
      );

      final restaurant = createRestaurant();

      final result = await testService.openWebsite(restaurant);

      expect(result.success, isFalse);

      expect(result.message, 'Unable to open the restaurant website.');
    });

    // TC-CS15
    test('Handle external application launch exceptions', () async {
      final testService = RestaurantContactService(
        launcher: (uri) async {
          throw StateError('Simulated launch error');
        },
      );

      final restaurant = createRestaurant();

      final result = await testService.openDirections(restaurant);

      expect(result.success, isFalse);

      expect(result.message, 'Unable to open Google Maps.');
    });
  });
}
