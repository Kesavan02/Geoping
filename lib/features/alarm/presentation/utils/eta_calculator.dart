class JourneyStats {
  final double speedKmH;
  final String speedText;
  final String distanceText;
  final String etaText;
  final String arrivalTimeText;
  final bool isStationary;

  const JourneyStats({
    required this.speedKmH,
    required this.speedText,
    required this.distanceText,
    required this.etaText,
    required this.arrivalTimeText,
    required this.isStationary,
  });

  /// Factory to generate a stationary state
  factory JourneyStats.stationary({required double distanceMeters}) {
    return JourneyStats(
      speedKmH: 0.0,
      speedText: '0 km/h',
      distanceText: _formatDistance(distanceMeters),
      etaText: 'Stationary',
      arrivalTimeText: '--:--',
      isStationary: true,
    );
  }

  static String _formatDistance(double meters) {
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(2)} km';
    }
    return '${meters.round()} m';
  }
}

class ETACalculator {
  /// Threshold in m/s below which the user is considered stationary (0.5 m/s = 1.8 km/h)
  static const double stationaryThresholdMps = 0.5;

  /// Calculates the live journey stats based on current position and target destination
  static JourneyStats calculateStats({
    required double? distanceMeters,
    required double? speedMps,
  }) {
    if (distanceMeters == null) {
      return const JourneyStats(
        speedKmH: 0.0,
        speedText: '-- km/h',
        distanceText: '--',
        etaText: '--',
        arrivalTimeText: '--:--',
        isStationary: true,
      );
    }

    // Default to 0 if negative/null
    final actualSpeed = (speedMps == null || speedMps < 0) ? 0.0 : speedMps;

    if (actualSpeed < stationaryThresholdMps) {
      return JourneyStats.stationary(distanceMeters: distanceMeters);
    }

    final speedKmH = actualSpeed * 3.6;
    final speedText = '${speedKmH.round()} km/h';
    final distanceText = JourneyStats._formatDistance(distanceMeters);

    // Calculate time remaining in seconds
    final secondsRemaining = distanceMeters / actualSpeed;
    final minutesRemaining = (secondsRemaining / 60).round();

    String etaText;
    if (minutesRemaining < 1) {
      etaText = '< 1 min';
    } else if (minutesRemaining >= 60) {
      final hours = minutesRemaining ~/ 60;
      final mins = minutesRemaining % 60;
      etaText = mins > 0 ? '${hours}h ${mins}m' : '${hours}h';
    } else {
      etaText = '$minutesRemaining min';
    }

    // Expected arrival wall-clock time
    final now = DateTime.now();
    final arrivalTime = now.add(Duration(seconds: secondsRemaining.round()));
    final arrivalTimeText = _formatTime(arrivalTime);

    return JourneyStats(
      speedKmH: speedKmH,
      speedText: speedText,
      distanceText: distanceText,
      etaText: etaText,
      arrivalTimeText: arrivalTimeText,
      isStationary: false,
    );
  }

  static String _formatTime(DateTime time) {
    final hour = time.hour;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final formattedHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '$formattedHour:$minute $period';
  }
}
