import 'package:flutter/material.dart';
import '../../../../features/profile/domain/entities/saved_place.dart';

class SavedPlacesBottomSheet extends StatefulWidget {
  final List<SavedPlace> savedPlaces;
  final bool isAlarmActive;
  final ValueChanged<SavedPlace> onPlaceSelected;
  final ValueChanged<SavedPlace> onPlaceDeleted;

  const SavedPlacesBottomSheet({
    super.key,
    required this.savedPlaces,
    required this.isAlarmActive,
    required this.onPlaceSelected,
    required this.onPlaceDeleted,
  });

  @override
  State<SavedPlacesBottomSheet> createState() => _SavedPlacesBottomSheetState();
}

class _SavedPlacesBottomSheetState extends State<SavedPlacesBottomSheet> {
  late List<SavedPlace> _mutableSavedPlaces;
  late List<SavedPlace> _filteredPlaces;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _mutableSavedPlaces = List<SavedPlace>.from(widget.savedPlaces);
    _filteredPlaces = List<SavedPlace>.from(_mutableSavedPlaces);
  }

  void _filter(String query) {
    setState(() {
      _filteredPlaces = _mutableSavedPlaces
          .where((p) =>
              p.name.toLowerCase().contains(query.toLowerCase()) ||
              p.address.toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (scrollContext, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Grabber
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.black12,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 16),
              // Title
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Row(
                  children: [
                    const Icon(Icons.star_rounded, color: Colors.amber, size: 28),
                    const SizedBox(width: 8),
                    Text(
                      'Saved Places',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: theme.textTheme.titleLarge?.color,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${_mutableSavedPlaces.length} total',
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Search Bar inside bottom sheet
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05),
                  ),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: _filter,
                  style: TextStyle(color: theme.textTheme.bodyLarge?.color, fontSize: 15),
                  decoration: InputDecoration(
                    hintText: 'Search saved places...',
                    hintStyle: TextStyle(color: theme.hintColor),
                    prefixIcon: Icon(Icons.search, color: theme.hintColor),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // List of Saved Places
              Expanded(
                child: _filteredPlaces.isEmpty
                    ? Center(
                        child: Text(
                          _mutableSavedPlaces.isEmpty
                              ? 'No saved places yet.'
                              : 'No matching places found.',
                          style: TextStyle(
                            color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.5),
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: _filteredPlaces.length,
                        itemBuilder: (listContext, index) {
                          final place = _filteredPlaces[index];
                          return Card(
                            elevation: 0,
                            color: Colors.transparent,
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            child: ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              leading: CircleAvatar(
                                backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                                child: Icon(Icons.place_rounded, color: theme.colorScheme.primary),
                              ),
                              title: Text(
                                place.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: theme.textTheme.bodyLarge?.color,
                                ),
                              ),
                              subtitle: Text(
                                place.address,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.6),
                                  fontSize: 12,
                                ),
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                onPressed: () {
                                  widget.onPlaceDeleted(place);
                                  setState(() {
                                    _mutableSavedPlaces.removeWhere((p) => p.id == place.id);
                                    _filteredPlaces.removeWhere((p) => p.id == place.id);
                                  });
                                },
                              ),
                              onTap: () {
                                if (widget.isAlarmActive) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Please deactivate the current alarm first to change destination.'),
                                    ),
                                  );
                                  return;
                                }
                                Navigator.pop(context);
                                widget.onPlaceSelected(place);
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
