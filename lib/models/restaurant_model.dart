
import 'package:cloud_firestore/cloud_firestore.dart';

enum RestaurantOpeningStatus {
  open,
  closed,
  unknown,
}

class RestaurantModel {
  final String id;
  final String name;
  final String description;
  final String category;
  final String address;
  final double latitude;
  final double longitude;
  final double rating;
  final int reviewCount;
  final String imageUrl;
  final bool isActive;

  final String openingTime;
  final String closingTime;

  const RestaurantModel({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.rating,
    required this.reviewCount,
    required this.imageUrl,
    required this.isActive,
    this.openingTime = '',
    this.closingTime = '',
  });

  // Convert a Firestore document into a restaurant object
  factory RestaurantModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    if (data == null) {
      throw StateError(
        'Restaurant document does not exist.',
      );
    }

    return RestaurantModel.fromMap(
      document.id,
      data,
    );
  }

  // Convert restaurant data into a model
  factory RestaurantModel.fromMap(
      String id,
      Map<String, dynamic> data,
      ) {
    return RestaurantModel(
      id: id,
      name: data['name'] as String,
      description: data['description'] as String,
      category: data['category'] as String,
      address: data['address'] as String,
      latitude: (data['latitude'] as num).toDouble(),
      longitude: (data['longitude'] as num).toDouble(),
      rating: (data['rating'] as num).toDouble(),
      reviewCount: data['reviewCount'] as int,
      imageUrl: data['imageUrl'] as String,
      isActive: data['isActive'] as bool,
      openingTime: data['openingTime'] is String
          ? data['openingTime'] as String
          : '',
      closingTime: data['closingTime'] is String
          ? data['closingTime'] as String
          : '',
    );
  }

  // Check restaurant image availability
  bool get hasImage => imageUrl.trim().isNotEmpty;

  // Check restaurant review availability
  bool get hasReviews => reviewCount > 0;

  // Format restaurant rating
  String get formattedRating =>
      hasReviews ? rating.toStringAsFixed(1) : 'New';

  // Convert HH:mm time into minutes
  static int? _timeToMinutes(String value) {
    final time = value.trim();

    final pattern = RegExp(
      r'^([01]\d|2[0-3]):([0-5]\d)$',
    );

    final match = pattern.firstMatch(time);

    if (match == null) {
      return null;
    }

    final hours = int.parse(match.group(1)!);
    final minutes = int.parse(match.group(2)!);

    return (hours * 60) + minutes;
  }

  // Check whether valid opening hours are available
  bool get hasOpeningHours {
    final opening = _timeToMinutes(openingTime);
    final closing = _timeToMinutes(closingTime);

    return opening != null &&
        closing != null &&
        opening != closing;
  }

  // Calculate restaurant status using Sri Lanka time
  RestaurantOpeningStatus openingStatusAt(
      DateTime dateTime,
      ) {
    if (!isActive) {
      return RestaurantOpeningStatus.closed;
    }

    if (!hasOpeningHours) {
      return RestaurantOpeningStatus.unknown;
    }

    final sriLankaTime = dateTime.toUtc().add(
      const Duration(hours: 5, minutes: 30),
    );

    final currentMinutes =
        (sriLankaTime.hour * 60) + sriLankaTime.minute;

    final opening = _timeToMinutes(openingTime)!;
    final closing = _timeToMinutes(closingTime)!;

    bool isOpen;

    if (opening < closing) {
      // Restaurant opens and closes on the same day
      isOpen = currentMinutes >= opening &&
          currentMinutes < closing;
    } else {
      // Restaurant closes after midnight
      isOpen = currentMinutes >= opening ||
          currentMinutes < closing;
    }

    return isOpen
        ? RestaurantOpeningStatus.open
        : RestaurantOpeningStatus.closed;
  }

  // Get the current restaurant opening status
  RestaurantOpeningStatus get openingStatus =>
      openingStatusAt(DateTime.now());

  // Check whether the restaurant is currently open
  bool get isOpenNow =>
      openingStatus == RestaurantOpeningStatus.open;

  // Get the opening status text
  String get openingStatusText {
    switch (openingStatus) {
      case RestaurantOpeningStatus.open:
        return 'Open Now';

      case RestaurantOpeningStatus.closed:
        return 'Closed';

      case RestaurantOpeningStatus.unknown:
        return 'Hours Unavailable';
    }
  }

  // Convert 24-hour time into 12-hour format
  static String _formatTime(String value) {
    final totalMinutes = _timeToMinutes(value);

    if (totalMinutes == null) {
      return 'Not available';
    }

    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;

    final period = hours >= 12 ? 'PM' : 'AM';
    final displayHour = hours % 12 == 0 ? 12 : hours % 12;

    return '${displayHour.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')} $period';
  }

  // Format the restaurant opening time
  String get formattedOpeningTime =>
      _formatTime(openingTime);

  // Format the restaurant closing time
  String get formattedClosingTime =>
      _formatTime(closingTime);

  // Display complete opening hours
  String get formattedOpeningHours {
    if (!hasOpeningHours) {
      return 'Opening hours not available';
    }

    return '$formattedOpeningTime - $formattedClosingTime';
  }
}
