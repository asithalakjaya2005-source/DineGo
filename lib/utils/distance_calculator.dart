import 'dart:math' as math;

class DistanceCalculator {
  static const double earthRadiusKm = 6371.0;

  // Validate latitude and longitude
  static bool isValidCoordinates(
      double latitude,
      double longitude,
      ) {
    return latitude.isFinite &&
        longitude.isFinite &&
        latitude >= -90.0 &&
        latitude <= 90.0 &&
        longitude >= -180.0 &&
        longitude <= 180.0;
  }

  // Convert degrees into radians
  static double _toRadians(double degrees) {
    return degrees * math.pi / 180.0;
  }

  // Calculate distance using the Haversine formula
  static double calculateDistance({
    required double startLatitude,
    required double startLongitude,
    required double endLatitude,
    required double endLongitude,
  }) {
    if (!isValidCoordinates(
      startLatitude,
      startLongitude,
    ) ||
        !isValidCoordinates(
          endLatitude,
          endLongitude,
        )) {
      throw ArgumentError(
        'Invalid latitude or longitude values.',
      );
    }

    final latitudeDifference = _toRadians(
      endLatitude - startLatitude,
    );

    final longitudeDifference = _toRadians(
      endLongitude - startLongitude,
    );

    final startLatitudeRadians =
    _toRadians(startLatitude);

    final endLatitudeRadians =
    _toRadians(endLatitude);

    final latitudeValue =
    math.sin(latitudeDifference / 2);

    final longitudeValue =
    math.sin(longitudeDifference / 2);

    final a =
        latitudeValue * latitudeValue +
            math.cos(startLatitudeRadians) *
                math.cos(endLatitudeRadians) *
                longitudeValue *
                longitudeValue;

    // Prevent floating-point calculation errors
    final safeValue = a.clamp(0.0, 1.0).toDouble();

    final c = 2 *
        math.atan2(
          math.sqrt(safeValue),
          math.sqrt(1 - safeValue),
        );

    return earthRadiusKm * c;
  }

  // Check whether a distance is within the search radius
  static bool isWithinRadius({
    required double distanceKm,
    required double radiusKm,
  }) {
    if (!distanceKm.isFinite ||
        !radiusKm.isFinite ||
        distanceKm < 0 ||
        radiusKm <= 0) {
      return false;
    }

    return distanceKm <= radiusKm;
  }

  // Format distance for the user interface
  static String formatDistance(double distanceKm) {
    if (!distanceKm.isFinite || distanceKm < 0) {
      return 'Distance unavailable';
    }

    if (distanceKm < 1) {
      final distanceMeters =
      (distanceKm * 1000).round();

      return '$distanceMeters m';
    }

    return '${distanceKm.toStringAsFixed(1)} km';
  }
}