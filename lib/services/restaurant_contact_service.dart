
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/restaurant_model.dart';

// Available restaurant contact actions
enum RestaurantContactAction {
  call,
  whatsapp,
  email,
  website,
  directions,
}

// Result of a restaurant contact action
class RestaurantContactResult {
  final bool success;
  final String message;

  const RestaurantContactResult({
    required this.success,
    required this.message,
  });
}

class RestaurantContactService {
  // Optional launcher for automated testing
  final Future<bool> Function(Uri)? launcher;

  const RestaurantContactService({
    this.launcher,
  });

  // Create a phone call URI
  Uri? buildPhoneUri(
      RestaurantModel restaurant,
      ) {
    if (!restaurant.hasPhoneNumber) {
      return null;
    }

    return Uri(
      scheme: 'tel',
      path: restaurant.normalizedPhoneNumber,
    );
  }

  // Create a WhatsApp chat URL
  Uri? buildWhatsappUri(
      RestaurantModel restaurant,
      ) {
    if (!restaurant.hasWhatsappNumber) {
      return null;
    }

    final message =
        'Hello, I found ${restaurant.name} '
        'through DineGo. '
        'I would like to know more about your restaurant.';

    return Uri.https(
      'wa.me',
      '/${restaurant.whatsappInternationalNumber}',
      {
        'text': message,
      },
    );
  }

  // Create an email URI
  Uri? buildEmailUri(
      RestaurantModel restaurant,
      ) {
    if (!restaurant.hasEmail) {
      return null;
    }

    final subject =
        'Restaurant Enquiry - ${restaurant.name}';

    final body =
        'Hello,\n\n'
        'I found ${restaurant.name} through DineGo. '
        'I would like to know more about your restaurant.'
        '\n\nThank you.';

    final query =
        'subject=${Uri.encodeComponent(subject)}'
        '&body=${Uri.encodeComponent(body)}';

    return Uri(
      scheme: 'mailto',
      path: restaurant.email.trim(),
      query: query,
    );
  }

  // Create the restaurant website URL
  Uri? buildWebsiteUri(
      RestaurantModel restaurant,
      ) {
    if (!restaurant.hasWebsite) {
      return null;
    }

    return Uri.tryParse(
      restaurant.websiteUrl.trim(),
    );
  }

  // Create Google Maps directions URL
  Uri? buildDirectionsUri(
      RestaurantModel restaurant,
      ) {
    if (!restaurant.hasValidLocation) {
      return null;
    }

    final destination =
        '${restaurant.latitude},${restaurant.longitude}';

    return Uri.https(
      'www.google.com',
      '/maps/dir/',
      {
        'api': '1',
        'destination': destination,
      },
    );
  }

  // Select the correct URI for each contact action
  Uri? buildContactUri({
    required RestaurantModel restaurant,
    required RestaurantContactAction action,
  }) {
    switch (action) {
      case RestaurantContactAction.call:
        return buildPhoneUri(restaurant);

      case RestaurantContactAction.whatsapp:
        return buildWhatsappUri(restaurant);

      case RestaurantContactAction.email:
        return buildEmailUri(restaurant);

      case RestaurantContactAction.website:
        return buildWebsiteUri(restaurant);

      case RestaurantContactAction.directions:
        return buildDirectionsUri(restaurant);
    }
  }

  // Check whether a contact action is available
  bool isActionAvailable({
    required RestaurantModel restaurant,
    required RestaurantContactAction action,
  }) {
    if (!restaurant.isActive) {
      return false;
    }

    return buildContactUri(
      restaurant: restaurant,
      action: action,
    ) !=
        null;
  }

  // Return a message for missing contact information
  String _unavailableMessage(
      RestaurantContactAction action,
      ) {
    switch (action) {
      case RestaurantContactAction.call:
        return 'Restaurant phone number is not available.';

      case RestaurantContactAction.whatsapp:
        return 'WhatsApp contact is not available.';

      case RestaurantContactAction.email:
        return 'Restaurant email address is not available.';

      case RestaurantContactAction.website:
        return 'Restaurant website is not available.';

      case RestaurantContactAction.directions:
        return 'Restaurant location is not available.';
    }
  }

  // Return a message when the launch request succeeds
  String _successMessage(
      RestaurantContactAction action,
      ) {
    switch (action) {
      case RestaurantContactAction.call:
        return 'Phone dialler requested.';

      case RestaurantContactAction.whatsapp:
        return 'WhatsApp opened or requested.';

      case RestaurantContactAction.email:
        return 'Email application requested.';

      case RestaurantContactAction.website:
        return 'Restaurant website requested.';

      case RestaurantContactAction.directions:
        return 'Google Maps directions requested.';
    }
  }

  // Return a message when an external launch fails
  String _failureMessage(
      RestaurantContactAction action,
      ) {
    switch (action) {
      case RestaurantContactAction.call:
        return 'Unable to open the phone dialler.';

      case RestaurantContactAction.whatsapp:
        return 'Unable to open WhatsApp.';

      case RestaurantContactAction.email:
        return 'Unable to open an email application.';

      case RestaurantContactAction.website:
        return 'Unable to open the restaurant website.';

      case RestaurantContactAction.directions:
        return 'Unable to open Google Maps.';
    }
  }

  // Launch the selected external application
  Future<RestaurantContactResult> performAction({
    required RestaurantModel restaurant,
    required RestaurantContactAction action,
  }) async {
    // Prevent contact actions for inactive restaurants
    if (!restaurant.isActive) {
      return const RestaurantContactResult(
        success: false,
        message: 'This restaurant is currently unavailable.',
      );
    }

    final uri = buildContactUri(
      restaurant: restaurant,
      action: action,
    );

    // Handle missing or invalid contact information
    if (uri == null) {
      return RestaurantContactResult(
        success: false,
        message: _unavailableMessage(action),
      );
    }

    try {
      final bool launched;

      // Use an injected launcher during automated testing
      if (launcher != null) {
        launched = await launcher!(uri);
      } else {
        final isWebLink =
            uri.scheme == 'https' || uri.scheme == 'http';

        // Use the appropriate launch mode for Android and Web
        launched = await launchUrl(
          uri,
          mode: kIsWeb
              ? LaunchMode.platformDefault
              : LaunchMode.externalApplication,
          webOnlyWindowName: isWebLink ? '_blank' : '_self',
        );
      }

      if (!launched) {
        return RestaurantContactResult(
          success: false,
          message: _failureMessage(action),
        );
      }

      return RestaurantContactResult(
        success: true,
        message: _successMessage(action),
      );
    } catch (_) {
      // Handle unsupported applications and launch errors
      return RestaurantContactResult(
        success: false,
        message: _failureMessage(action),
      );
    }
  }

  // Open the phone dialler
  Future<RestaurantContactResult> callRestaurant(
      RestaurantModel restaurant,
      ) {
    return performAction(
      restaurant: restaurant,
      action: RestaurantContactAction.call,
    );
  }

  // Open WhatsApp chat
  Future<RestaurantContactResult> openWhatsapp(
      RestaurantModel restaurant,
      ) {
    return performAction(
      restaurant: restaurant,
      action: RestaurantContactAction.whatsapp,
    );
  }

  // Open the email application
  Future<RestaurantContactResult> sendEmail(
      RestaurantModel restaurant,
      ) {
    return performAction(
      restaurant: restaurant,
      action: RestaurantContactAction.email,
    );
  }

  // Open the restaurant website
  Future<RestaurantContactResult> openWebsite(
      RestaurantModel restaurant,
      ) {
    return performAction(
      restaurant: restaurant,
      action: RestaurantContactAction.website,
    );
  }

  // Open Google Maps directions
  Future<RestaurantContactResult> openDirections(
      RestaurantModel restaurant,
      ) {
    return performAction(
      restaurant: restaurant,
      action: RestaurantContactAction.directions,
    );
  }
}
