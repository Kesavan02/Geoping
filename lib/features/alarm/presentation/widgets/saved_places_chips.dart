import 'package:flutter/material.dart';
import '../../../../features/profile/domain/entities/saved_place.dart';

class SavedPlacesChips extends StatelessWidget {
  final List<SavedPlace> savedPlaces;
  final bool isAlarmActive;
  final ValueChanged<SavedPlace> onPlaceSelected;

  const SavedPlacesChips({
    super.key,
    required this.savedPlaces,
    required this.isAlarmActive,
    required this.onPlaceSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (savedPlaces.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: savedPlaces.length,
        itemBuilder: (context, index) {
          final place = savedPlaces[index];
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ActionChip(
              avatar: const Icon(
                Icons.star_rounded,
                color: Colors.amber,
                size: 18,
              ),
              label: Text(
                place.name,
                style: TextStyle(
                  color: theme.textTheme.bodyMedium?.color,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              backgroundColor: theme.cardColor.withValues(alpha: 0.9),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.1)
                      : Colors.black.withValues(alpha: 0.05),
                ),
              ),
              onPressed: () {
                if (isAlarmActive) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please deactivate the current alarm first to change destination.'),
                    ),
                  );
                  return;
                }
                onPlaceSelected(place);
              },
            ),
          );
        },
      ),
    );
  }
}
