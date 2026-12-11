import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

// Custom exception for location errors
class LocationServiceException implements Exception {
  final String message;

  const LocationServiceException(this.message);

  @override
  String toString() => message;
}

class LocationService {
  // Check whether location services are enabled
  Future<bool> isLocationEnabled() async {
    if (kIsWeb) {
      return true;
    }

    return Geolocator.isLocationServiceEnabled();
  }

  // Check current location permission
  Future<LocationPermission> checkPermission() {
    return Geolocator.checkPermission();
  }

  // Request location permission
  Future<LocationPermission> requestPermission() {
    return Geolocator.requestPermission();
  }

  // Retrieve the current location
  Future<Position> getCurrentLocation() async {
    try {
      if (!kIsWeb) {
        final serviceEnabled =
        await Geolocator.isLocationServiceEnabled();

        if (!serviceEnabled) {
          throw const LocationServiceException(
            'Location services are disabled. '
                'Please enable location services.',
          );
        }

        LocationPermission permission =
        await Geolocator.checkPermission();

        if (permission == LocationPermission.denied) {
          permission =
          await Geolocator.requestPermission();
        }

        if (permission == LocationPermission.denied) {
          throw const LocationServiceException(
            'Location permission was denied. '
                'Please allow location access.',
          );
        }

        if (permission ==
            LocationPermission.deniedForever) {
          throw const LocationServiceException(
            'Location permission is permanently denied. '
                'Please enable it in your device settings.',
          );
        }

        if (permission != LocationPermission.whileInUse &&
            permission != LocationPermission.always) {
          throw const LocationServiceException(
            'Location permission is unavailable.',
          );
        }
      }

      const locationSettings = LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      );

      final position = await Geolocator.getCurrentPosition(
        locationSettings: locationSettings,
      );

      if (!isValidCoordinates(
        position.latitude,
        position.longitude,
      )) {
        throw const LocationServiceException(
          'Invalid location information received.',
        );
      }

      return position;
    } on LocationServiceException {
      rethrow;
    } on TimeoutException {
      throw const LocationServiceException(
        'Unable to determine your location. '
            'Please try again.',
      );
    } on PermissionDeniedException {
      throw const LocationServiceException(
        'Location access was denied. '
            'Please check your location permissions.',
      );
    } on LocationServiceDisabledException {
      throw const LocationServiceException(
        'Location services are disabled. '
            'Please enable location services.',
      );
    } catch (_) {
      throw const LocationServiceException(
        'Unable to retrieve your current location. '
            'Please check your device or browser settings '
            'and try again.',
      );
    }
  }

  // Validate latitude and longitude
  bool isValidCoordinates(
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

  // Open application permission settings
  Future<bool> openAppSettings() async {
    if (kIsWeb) {
      return false;
    }

    return Geolocator.openAppSettings();
  }

  // Open device location settings
  Future<bool> openLocationSettings() async {
    if (kIsWeb) {
      return false;
    }

    return Geolocator.openLocationSettings();
  }
}