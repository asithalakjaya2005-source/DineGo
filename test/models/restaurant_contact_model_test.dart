import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/models/restaurant_model.dart';

// Create sample restaurant data
RestaurantModel createRestaurant({
  String phoneNumber = '',
  String whatsappNumber = '',
  String email = '',
  String websiteUrl = '',
  double latitude = 9.66,
  double longitude = 80.01,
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
    isActive: true,
    openingTime: '09:00',
    closingTime: '22:00',
    phoneNumber: phoneNumber,
    whatsappNumber: whatsappNumber,
    email: email,
    websiteUrl: websiteUrl,
  );
}

// Create sample Firestore restaurant data
Map<String, dynamic> createRestaurantMap() {
  return {
    'name': 'DineGo Sample Restaurant',
    'description': 'Traditional Sri Lankan food.',
    'category': 'Sri Lankan',
    'address': 'Jaffna, Sri Lanka',
    'latitude': 9.66,
    'longitude': 80.01,
    'rating': 4.5,
    'reviewCount': 2,
    'imageUrl': '',
    'isActive': true,
    'openingTime': '09:00',
    'closingTime': '22:00',
  };
}

void main() {
  group('Restaurant Contact Model Validation Tests', () {
    // TC-CM01
    test('Read contact information from Firestore data', () {
      final data = createRestaurantMap();

      data.addAll({
        'phoneNumber': '0770000000',
        'whatsappNumber': '+94770000000',
        'email': 'restaurant@example.com',
        'websiteUrl': 'https://example.com',
      });

      final restaurant = RestaurantModel.fromMap('restaurant_001', data);

      expect(restaurant.phoneNumber, '0770000000');
      expect(restaurant.whatsappNumber, '+94770000000');
      expect(restaurant.email, 'restaurant@example.com');
      expect(restaurant.websiteUrl, 'https://example.com');
      expect(restaurant.hasContactInformation, isTrue);
    });

    // TC-CM02
    test('Handle missing contact fields', () {
      final restaurant = RestaurantModel.fromMap(
        'restaurant_001',
        createRestaurantMap(),
      );

      expect(restaurant.phoneNumber, isEmpty);
      expect(restaurant.whatsappNumber, isEmpty);
      expect(restaurant.email, isEmpty);
      expect(restaurant.websiteUrl, isEmpty);
      expect(restaurant.hasContactInformation, isFalse);
    });

    // TC-CM03
    test('Handle incorrect contact field data types', () {
      final data = createRestaurantMap();

      data.addAll({
        'phoneNumber': 770000000,
        'whatsappNumber': true,
        'email': null,
        'websiteUrl': ['invalid'],
      });

      final restaurant = RestaurantModel.fromMap('restaurant_001', data);

      expect(restaurant.phoneNumber, isEmpty);
      expect(restaurant.whatsappNumber, isEmpty);
      expect(restaurant.email, isEmpty);
      expect(restaurant.websiteUrl, isEmpty);
      expect(restaurant.hasContactInformation, isFalse);
    });

    // TC-CM04
    test('Normalize Sri Lankan local phone numbers', () {
      final restaurant = createRestaurant(phoneNumber: '0770000000');

      expect(restaurant.normalizedPhoneNumber, '+94770000000');

      expect(restaurant.hasPhoneNumber, isTrue);
    });

    // TC-CM05
    test('Accept international phone numbers', () {
      final restaurant = createRestaurant(phoneNumber: '+94770000000');

      expect(restaurant.normalizedPhoneNumber, '+94770000000');

      expect(restaurant.hasPhoneNumber, isTrue);
    });

    // TC-CM06
    test('Normalize phone numbers containing spaces and hyphens', () {
      final restaurant = createRestaurant(phoneNumber: '077 000-0000');

      expect(restaurant.normalizedPhoneNumber, '+94770000000');

      expect(restaurant.hasPhoneNumber, isTrue);
    });

    // TC-CM07
    test('Normalize international dialing prefix', () {
      final restaurant = createRestaurant(phoneNumber: '0094770000000');

      expect(restaurant.normalizedPhoneNumber, '+94770000000');
    });

    // TC-CM08
    test('Normalize country code without plus sign', () {
      final restaurant = createRestaurant(phoneNumber: '94770000000');

      expect(restaurant.normalizedPhoneNumber, '+94770000000');
    });

    // TC-CM09
    test('Reject invalid phone numbers', () {
      final invalidNumbers = [
        '',
        'abc123',
        '123',
        '077000',
        '+947700000000',
        '+94077000000',
        '0770000000#',
      ];

      for (final number in invalidNumbers) {
        final restaurant = createRestaurant(phoneNumber: number);

        expect(
          restaurant.hasPhoneNumber,
          isFalse,
          reason: 'Invalid phone number: $number',
        );

        expect(restaurant.normalizedPhoneNumber, isEmpty);
      }
    });

    // TC-CM10
    test('Generate WhatsApp international number format', () {
      final restaurant = createRestaurant(whatsappNumber: '0770000000');

      expect(restaurant.hasWhatsappNumber, isTrue);

      expect(restaurant.normalizedWhatsappNumber, '+94770000000');

      expect(restaurant.whatsappInternationalNumber, '94770000000');
    });

    // TC-CM11
    test('Reject invalid WhatsApp numbers', () {
      final restaurant = createRestaurant(whatsappNumber: 'invalid-number');

      expect(restaurant.hasWhatsappNumber, isFalse);

      expect(restaurant.whatsappInternationalNumber, isEmpty);
    });

    // TC-CM12
    test('Accept valid email addresses', () {
      final validEmails = [
        'restaurant@example.com',
        'info@restaurant.lk',
        'contact.test@example.com',
        'restaurant+info@example.com',
      ];

      for (final email in validEmails) {
        final restaurant = createRestaurant(email: email);

        expect(restaurant.hasEmail, isTrue, reason: 'Valid email: $email');
      }
    });

    // TC-CM13
    test('Reject invalid email addresses', () {
      final invalidEmails = [
        '',
        'invalid-email',
        'restaurant@',
        '@example.com',
        'restaurant@example',
        'restaurant name@example.com',
      ];

      for (final email in invalidEmails) {
        final restaurant = createRestaurant(email: email);

        expect(restaurant.hasEmail, isFalse, reason: 'Invalid email: $email');
      }
    });

    // TC-CM14
    test('Accept valid HTTP and HTTPS website URLs', () {
      final validUrls = [
        'https://example.com',
        'http://example.com',
        'https://example.com/menu',
      ];

      for (final url in validUrls) {
        final restaurant = createRestaurant(websiteUrl: url);

        expect(restaurant.hasWebsite, isTrue, reason: 'Valid website: $url');
      }
    });

    // TC-CM15
    test('Reject invalid and unsupported website URLs', () {
      final invalidUrls = [
        '',
        'example.com',
        'https://',
        'javascript:alert(1)',
        'ftp://example.com',
        'file:///test.txt',
        'https://user:password@example.com',
      ];

      for (final url in invalidUrls) {
        final restaurant = createRestaurant(websiteUrl: url);

        expect(restaurant.hasWebsite, isFalse, reason: 'Invalid website: $url');
      }
    });

    // TC-CM16
    test('Detect available and unavailable contact information', () {
      final emptyRestaurant = createRestaurant();

      expect(emptyRestaurant.hasContactInformation, isFalse);

      final restaurants = [
        createRestaurant(phoneNumber: '0770000000'),
        createRestaurant(whatsappNumber: '0770000000'),
        createRestaurant(email: 'restaurant@example.com'),
        createRestaurant(websiteUrl: 'https://example.com'),
      ];

      for (final restaurant in restaurants) {
        expect(restaurant.hasContactInformation, isTrue);
      }

      final invalidRestaurant = createRestaurant(
        phoneNumber: 'invalid',
        whatsappNumber: '123',
        email: 'invalid-email',
        websiteUrl: 'invalid-website',
      );

      expect(invalidRestaurant.hasContactInformation, isFalse);
    });

    // TC-CM17
    test('Accept valid geographic coordinates', () {
      final restaurant = createRestaurant(latitude: 9.66, longitude: 80.01);

      expect(restaurant.hasValidLocation, isTrue);

      final boundaryRestaurant = createRestaurant(
        latitude: -90,
        longitude: 180,
      );

      expect(boundaryRestaurant.hasValidLocation, isTrue);
    });

    // TC-CM18
    test('Reject invalid geographic coordinates', () {
      final restaurants = [
        createRestaurant(latitude: 91),
        createRestaurant(latitude: -91),
        createRestaurant(longitude: 181),
        createRestaurant(longitude: -181),
        createRestaurant(latitude: double.nan),
        createRestaurant(longitude: double.infinity),
      ];

      for (final restaurant in restaurants) {
        expect(restaurant.hasValidLocation, isFalse);
      }
    });
  });
}
