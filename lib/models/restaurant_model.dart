import 'package:cloud_firestore/cloud_firestore.dart';

enum RestaurantOpeningStatus { open, closed, unknown }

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

  // Restaurant contact information
  final String phoneNumber;
  final String whatsappNumber;
  final String email;
  final String websiteUrl;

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
    this.phoneNumber = '',
    this.whatsappNumber = '',
    this.email = '',
    this.websiteUrl = '',
  });

  // Convert a Firestore document into a restaurant object
  factory RestaurantModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError('Restaurant document does not exist.');
    }

    return RestaurantModel.fromMap(document.id, data);
  }

  // Safely read optional string fields
  static String _readString(dynamic value) {
    return value is String ? value.trim() : '';
  }

  // Convert restaurant data into a model
  factory RestaurantModel.fromMap(String id, Map<String, dynamic> data) {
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

      openingTime: _readString(data['openingTime']),
      closingTime: _readString(data['closingTime']),

      phoneNumber: _readString(data['phoneNumber']),
      whatsappNumber: _readString(data['whatsappNumber']),
      email: _readString(data['email']),
      websiteUrl: _readString(data['websiteUrl']),
    );
  }

  // Convert restaurant information for Firestore creation
  Map<String, dynamic> toCreateMap() {
    return {
      ...toUpdateMap(),

      'rating': 0.0,
      'reviewCount': 0,
      'isActive': isActive,
      'openingTime': openingTime.trim(),
      'closingTime': closingTime.trim(),
    };
  }

  // Convert editable restaurant information for Firestore
  Map<String, dynamic> toUpdateMap() {
    return {
      'name': name.trim(),
      'description': description.trim(),
      'category': category.trim(),
      'address': address.trim(),

      'latitude': latitude,
      'longitude': longitude,

      'imageUrl': imageUrl.trim(),

      'phoneNumber': phoneNumber.trim(),
      'whatsappNumber': whatsappNumber.trim(),
      'email': email.trim(),
      'websiteUrl': websiteUrl.trim(),
    };
  }

  // Check restaurant image availability
  bool get hasImage => imageUrl.trim().isNotEmpty;

  // Check restaurant review availability
  bool get hasReviews => reviewCount > 0;

  // Format restaurant rating
  String get formattedRating => hasReviews ? rating.toStringAsFixed(1) : 'New';

  // Convert HH:mm time into minutes
  static int? _timeToMinutes(String value) {
    final time = value.trim();

    final pattern = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$');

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

    return opening != null && closing != null && opening != closing;
  }

  // Calculate restaurant status using Sri Lanka time
  RestaurantOpeningStatus openingStatusAt(DateTime dateTime) {
    if (!isActive) {
      return RestaurantOpeningStatus.closed;
    }

    if (!hasOpeningHours) {
      return RestaurantOpeningStatus.unknown;
    }

    final sriLankaTime = dateTime.toUtc().add(
      const Duration(hours: 5, minutes: 30),
    );

    final currentMinutes = (sriLankaTime.hour * 60) + sriLankaTime.minute;

    final opening = _timeToMinutes(openingTime)!;
    final closing = _timeToMinutes(closingTime)!;

    bool isOpen;

    if (opening < closing) {
      // Restaurant opens and closes on the same day
      isOpen = currentMinutes >= opening && currentMinutes < closing;
    } else {
      // Restaurant closes after midnight
      isOpen = currentMinutes >= opening || currentMinutes < closing;
    }

    return isOpen
        ? RestaurantOpeningStatus.open
        : RestaurantOpeningStatus.closed;
  }

  // Get the current restaurant opening status
  RestaurantOpeningStatus get openingStatus => openingStatusAt(DateTime.now());

  // Check whether the restaurant is currently open
  bool get isOpenNow => openingStatus == RestaurantOpeningStatus.open;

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
  String get formattedOpeningTime => _formatTime(openingTime);

  // Format the restaurant closing time
  String get formattedClosingTime => _formatTime(closingTime);

  // Display complete opening hours
  String get formattedOpeningHours {
    if (!hasOpeningHours) {
      return 'Opening hours not available';
    }

    return '$formattedOpeningTime - $formattedClosingTime';
  }

  // Normalize a phone number into international format
  static String _normalizePhoneNumber(String value) {
    final cleaned = value.trim().replaceAll(RegExp(r'[\s()-]'), '');

    if (!RegExp(r'^\+?[0-9]+$').hasMatch(cleaned)) {
      return '';
    }

    String normalized = cleaned;

    // Convert international dialing prefix
    if (normalized.startsWith('00')) {
      normalized = '+${normalized.substring(2)}';
    }

    // Convert Sri Lankan local numbers
    if (RegExp(r'^0[0-9]{9}$').hasMatch(normalized)) {
      normalized = '+94${normalized.substring(1)}';
    }

    // Accept Sri Lankan country code without plus sign
    if (RegExp(r'^94[0-9]{9}$').hasMatch(normalized)) {
      normalized = '+$normalized';
    }

    // Validate international phone number format
    if (!RegExp(r'^\+[1-9][0-9]{7,14}$').hasMatch(normalized)) {
      return '';
    }

    // Validate Sri Lankan number length
    if (normalized.startsWith('+94') &&
        !RegExp(r'^\+94[1-9][0-9]{8}$').hasMatch(normalized)) {
      return '';
    }

    return normalized;
  }

  // Return the normalized restaurant phone number
  String get normalizedPhoneNumber => _normalizePhoneNumber(phoneNumber);

  // Return the normalized WhatsApp number
  String get normalizedWhatsappNumber => _normalizePhoneNumber(whatsappNumber);

  // Check phone number availability
  bool get hasPhoneNumber => normalizedPhoneNumber.isNotEmpty;

  // Check WhatsApp number availability
  bool get hasWhatsappNumber => normalizedWhatsappNumber.isNotEmpty;

  // WhatsApp requires digits without the plus sign
  String get whatsappInternationalNumber {
    if (!hasWhatsappNumber) {
      return '';
    }

    return normalizedWhatsappNumber.substring(1);
  }

  // Validate restaurant email address format
  bool get hasEmail {
    final value = email.trim();

    return RegExp(
      r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+'
      r'(?:\.[A-Za-z0-9\-]+)+$',
    ).hasMatch(value);
  }

  // Validate restaurant website URL
  bool get hasWebsite {
    final uri = Uri.tryParse(websiteUrl.trim());

    if (uri == null) {
      return false;
    }

    return (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.hasAuthority &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty;
  }

  // Check whether any contact information is available
  bool get hasContactInformation =>
      hasPhoneNumber || hasWhatsappNumber || hasEmail || hasWebsite;

  // Validate restaurant location coordinates
  bool get hasValidLocation =>
      latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;
}
