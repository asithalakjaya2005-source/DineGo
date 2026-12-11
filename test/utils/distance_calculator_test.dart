import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/utils/distance_calculator.dart';

void main() {
  group('Distance Calculator Tests', () {
    // TC-DC01
    test('Accept valid coordinates', () {
      expect(
        DistanceCalculator.isValidCoordinates(
          9.66,
          80.01,
        ),
        isTrue,
      );
    });

    // TC-DC02
    test('Reject invalid coordinates', () {
      expect(
        DistanceCalculator.isValidCoordinates(
          91.0,
          80.01,
        ),
        isFalse,
      );

      expect(
        DistanceCalculator.isValidCoordinates(
          9.66,
          181.0,
        ),
        isFalse,
      );

      expect(
        DistanceCalculator.isValidCoordinates(
          double.nan,
          80.01,
        ),
        isFalse,
      );
    });

    // TC-DC03
    test('Return zero for identical locations', () {
      final distance =
      DistanceCalculator.calculateDistance(
        startLatitude: 9.66,
        startLongitude: 80.01,
        endLatitude: 9.66,
        endLongitude: 80.01,
      );

      expect(distance, 0.0);
    });

    // TC-DC04
    test('Calculate a known geographic distance', () {
      final distance =
      DistanceCalculator.calculateDistance(
        startLatitude: 0.0,
        startLongitude: 0.0,
        endLatitude: 0.0,
        endLongitude: 1.0,
      );

      expect(
        distance,
        closeTo(111.195, 0.01),
      );
    });

    // TC-DC05
    test('Calculate equal distances in both directions',
            () {
          final forward =
          DistanceCalculator.calculateDistance(
            startLatitude: 9.66,
            startLongitude: 80.01,
            endLatitude: 9.67,
            endLongitude: 80.02,
          );

          final backward =
          DistanceCalculator.calculateDistance(
            startLatitude: 9.67,
            startLongitude: 80.02,
            endLatitude: 9.66,
            endLongitude: 80.01,
          );

          expect(
            forward,
            closeTo(backward, 0.000001),
          );
        });

    // TC-DC06
    test('Reject invalid distance calculation input', () {
      expect(
            () => DistanceCalculator.calculateDistance(
          startLatitude: 100.0,
          startLongitude: 80.01,
          endLatitude: 9.67,
          endLongitude: 80.02,
        ),
        throwsArgumentError,
      );
    });

    // TC-DC07
    test('Identify restaurants within the search radius',
            () {
          expect(
            DistanceCalculator.isWithinRadius(
              distanceKm: 5.0,
              radiusKm: 10.0,
            ),
            isTrue,
          );

          expect(
            DistanceCalculator.isWithinRadius(
              distanceKm: 10.0,
              radiusKm: 10.0,
            ),
            isTrue,
          );
        });

    // TC-DC08
    test('Exclude restaurants outside the search radius',
            () {
          expect(
            DistanceCalculator.isWithinRadius(
              distanceKm: 15.0,
              radiusKm: 10.0,
            ),
            isFalse,
          );

          expect(
            DistanceCalculator.isWithinRadius(
              distanceKm: -2.0,
              radiusKm: 10.0,
            ),
            isFalse,
          );

          expect(
            DistanceCalculator.isWithinRadius(
              distanceKm: 5.0,
              radiusKm: 0.0,
            ),
            isFalse,
          );
        });

    // TC-DC09
    test('Format distances in metres and kilometres',
            () {
          expect(
            DistanceCalculator.formatDistance(0.5),
            '500 m',
          );

          expect(
            DistanceCalculator.formatDistance(2.5),
            '2.5 km',
          );
        });

    // TC-DC10
    test('Handle invalid distance formatting', () {
      expect(
        DistanceCalculator.formatDistance(-1.0),
        'Distance unavailable',
      );

      expect(
        DistanceCalculator.formatDistance(
          double.infinity,
        ),
        'Distance unavailable',
      );
    });
  });
}