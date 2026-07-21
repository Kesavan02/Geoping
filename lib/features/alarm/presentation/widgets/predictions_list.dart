import 'package:flutter/material.dart';
import '../../../location/data/datasources/places_service.dart';

class PredictionsList extends StatelessWidget {
  final List<PlacePrediction> predictions;
  final ValueChanged<PlacePrediction> onPredictionSelected;

  const PredictionsList({
    super.key,
    required this.predictions,
    required this.onPredictionSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      child: predictions.isEmpty
          ? const SizedBox(width: double.infinity, height: 0)
          : Container(
              margin: const EdgeInsets.only(top: 8),
              constraints: const BoxConstraints(maxHeight: 250),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: predictions.length,
                  itemBuilder: (context, index) {
                    final prediction = predictions[index];
                    return ListTile(
                      dense: true,
                      visualDensity: const VisualDensity(
                        horizontal: 0,
                        vertical: -2,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 2,
                      ),
                      leading: Icon(
                        Icons.location_on_outlined,
                        color: theme.primaryColor,
                        size: 20,
                      ),
                      title: Text(
                        prediction.mainText,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        prediction.secondaryText,
                        style: TextStyle(color: theme.hintColor, fontSize: 11),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => onPredictionSelected(prediction),
                    );
                  },
                ),
              ),
            ),
    );
  }
}
