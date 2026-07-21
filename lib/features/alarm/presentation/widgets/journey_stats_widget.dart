import 'package:flutter/material.dart';
import '../utils/eta_calculator.dart';

class JourneyStatsWidget extends StatelessWidget {
  final JourneyStats stats;

  const JourneyStatsWidget({
    super.key,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final cardBgColor = isDark 
        ? Colors.white.withValues(alpha: 0.04) 
        : Colors.black.withValues(alpha: 0.03);
        
    final dividerColor = isDark 
        ? Colors.white.withValues(alpha: 0.08) 
        : Colors.black.withValues(alpha: 0.06);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: dividerColor,
          width: 1.0,
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            // ── SPEED COLUMN ───────────────────────────────────────────────
            Expanded(
              child: _buildStatColumn(
                context,
                icon: Icons.speed_rounded,
                iconColor: Colors.blueAccent,
                value: stats.speedText,
                label: 'Speed',
              ),
            ),
            
            VerticalDivider(
              color: dividerColor,
              thickness: 1,
              width: 1,
            ),
            
            // ── DISTANCE COLUMN ────────────────────────────────────────────
            Expanded(
              child: _buildStatColumn(
                context,
                icon: Icons.place_rounded,
                iconColor: theme.colorScheme.primary,
                value: stats.distanceText,
                label: 'To Stop',
              ),
            ),
            
            VerticalDivider(
              color: dividerColor,
              thickness: 1,
              width: 1,
            ),
            
            // ── ETA COLUMN ──────────────────────────────────────────────────
            Expanded(
              child: _buildStatColumn(
                context,
                icon: Icons.access_time_filled_rounded,
                iconColor: stats.isStationary ? Colors.grey : Colors.greenAccent,
                value: stats.etaText,
                label: stats.isStationary ? 'Stationary' : 'Est: ${stats.arrivalTimeText}',
                valueColor: stats.isStationary ? Colors.amberAccent : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatColumn(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
    Color? valueColor,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          icon,
          color: iconColor,
          size: 20,
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? theme.textTheme.bodyLarge?.color,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: isDark 
                ? Colors.white.withValues(alpha: 0.5) 
                : Colors.black.withValues(alpha: 0.5),
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
