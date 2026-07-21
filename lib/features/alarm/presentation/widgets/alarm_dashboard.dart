import 'package:flutter/material.dart';
import '../utils/eta_calculator.dart';
import 'journey_stats_widget.dart';

class AlarmDashboard extends StatelessWidget {
  final bool hasDestination;
  final bool isAlarmActive;
  final double? distanceToDestination;
  final double? currentSpeed;
  final double alarmRadius;
  final Function(double) onRadiusChanged;
  final VoidCallback onToggleAlarm;
  final VoidCallback onClearDestination;
  final bool isDestinationSaved;
  final VoidCallback? onSavePlace;

  const AlarmDashboard({
    super.key,
    required this.hasDestination,
    required this.isAlarmActive,
    this.distanceToDestination,
    this.currentSpeed,
    required this.alarmRadius,
    required this.onRadiusChanged,
    required this.onToggleAlarm,
    required this.onClearDestination,
    this.isDestinationSaved = false,
    this.onSavePlace,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(right: 42),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: theme.cardColor.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.1),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!hasDestination) ...[
            Row(
              children: [
                Icon(Icons.touch_app, color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Tap anywhere on the map to place your bus stop marker.',
                    style: TextStyle(
                      color: theme.textTheme.bodyMedium?.color,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      isAlarmActive
                          ? Icons.notifications_active_rounded
                          : Icons.place_rounded,
                      color: isAlarmActive
                          ? Colors.green
                          : theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isAlarmActive ? 'Alarm Active' : 'Destination Set',
                      style: TextStyle(
                        color: isAlarmActive
                            ? Colors.green
                            : theme.colorScheme.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    if (onSavePlace != null) ...[
                      IconButton(
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.only(right: 12),
                        icon: Icon(
                          isDestinationSaved
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: isDestinationSaved
                              ? Colors.amber
                              : theme.iconTheme.color?.withValues(alpha: 0.6),
                          size: 24,
                        ),
                        tooltip: isDestinationSaved ? 'Remove from Saved' : 'Save Place',
                        onPressed: onSavePlace,
                      ),
                    ],
                    IconButton(
                      constraints: const BoxConstraints(),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        Icons.cancel_rounded,
                        color: theme.iconTheme.color?.withValues(alpha: 0.6),
                        size: 24,
                      ),
                      tooltip: 'Clear Destination',
                      onPressed: onClearDestination,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (isAlarmActive && distanceToDestination != null) ...[
              JourneyStatsWidget(
                stats: ETACalculator.calculateStats(
                  distanceMeters: distanceToDestination,
                  speedMps: currentSpeed,
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Text(
                  'Alert radius: ',
                  style: TextStyle(
                    color: theme.textTheme.bodyMedium?.color?.withValues(
                      alpha: 0.7,
                    ),
                  ),
                ),
                Expanded(
                  child: Slider(
                    value: alarmRadius,
                    min: 100,
                    max: 2000,
                    divisions: 19,
                    activeColor: theme.colorScheme.primary,
                    label: '${alarmRadius.round()}m',
                    onChanged: isAlarmActive ? null : onRadiusChanged,
                  ),
                ),
                Text(
                  '${alarmRadius.round()}m',
                  style: TextStyle(
                    color: theme.textTheme.bodyLarge?.color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isAlarmActive
                    ? Colors.red
                    : theme.colorScheme.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: onToggleAlarm,
              child: Text(
                isAlarmActive ? 'Deactivate Alarm' : 'Set Alarm',
                style: TextStyle(
                  color: isAlarmActive
                      ? Colors.white
                      : (isDark ? Colors.black : Colors.white),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
