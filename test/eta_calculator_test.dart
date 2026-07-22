import 'package:flutter_test/flutter_test.dart';
import 'package:remainder/features/alarm/presentation/utils/eta_calculator.dart';

void main() {
  group('ETACalculator Tests', () {
    test('calculateStats handles null distance', () {
      final stats = ETACalculator.calculateStats(distanceMeters: null, speedMps: 10.0);
      expect(stats.distanceText, '--');
      expect(stats.etaText, '--');
      expect(stats.speedText, '-- km/h');
      expect(stats.isStationary, true);
    });

    test('calculateStats handles stationary state (speed < 0.5 m/s)', () {
      final stats = ETACalculator.calculateStats(distanceMeters: 500, speedMps: 0.3);
      expect(stats.isStationary, true);
      expect(stats.speedKmH, 0.0);
      expect(stats.speedText, '0 km/h');
      expect(stats.etaText, 'Stationary');
      expect(stats.distanceText, '500 m');
      expect(stats.arrivalTimeText, '--:--');
    });

    test('calculateStats calculates active journey stats correctly', () {
      // 10 m/s = 36 km/h. Distance = 1200 meters.
      // Time remaining = 1200 / 10 = 120 seconds = 2 minutes.
      final stats = ETACalculator.calculateStats(distanceMeters: 1200, speedMps: 10.0);
      expect(stats.isStationary, false);
      expect(stats.speedKmH, 36.0);
      expect(stats.speedText, '36 km/h');
      expect(stats.distanceText, '1.20 km');
      expect(stats.etaText, '2 min');
      expect(stats.arrivalTimeText, isNot('--:--'));
    });

    test('calculateStats handles speeds near the threshold', () {
      // 0.6 m/s = 2.16 km/h (rounds to 2 km/h)
      final stats = ETACalculator.calculateStats(distanceMeters: 100, speedMps: 0.6);
      expect(stats.isStationary, false);
      expect(stats.speedText, '2 km/h');
    });

    test('calculateStats formatting sub-minute ETA', () {
      // 10 m/s, distance 5 meters. Time = 0.5s. Rounds to 0 mins.
      final stats = ETACalculator.calculateStats(distanceMeters: 5, speedMps: 10.0);
      expect(stats.etaText, '< 1 min');
    });

    test('calculateStats formatting multi-hour ETA', () {
      // 1 m/s = 3.6 km/h. Distance = 7200 meters (7.2 km).
      // Time = 7200 / 1 = 7200 seconds = 120 minutes = 2 hours.
      final stats = ETACalculator.calculateStats(distanceMeters: 7200, speedMps: 1.0);
      expect(stats.etaText, '2h');
    });
  });
}
