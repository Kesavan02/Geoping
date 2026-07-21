import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapTypeSelector extends StatelessWidget {
  final MapType currentMapType;
  final Function(MapType) onTypeSelected;

  const MapTypeSelector({
    super.key,
    required this.currentMapType,
    required this.onTypeSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Select Map Type',
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMapTypeOption(context, MapType.normal, 'Normal', Icons.map),
              _buildMapTypeOption(context, MapType.satellite, 'Satellite', Icons.satellite_alt),
              _buildMapTypeOption(context, MapType.terrain, 'Terrain', Icons.terrain),
              _buildMapTypeOption(context, MapType.hybrid, 'Hybrid', Icons.layers),
            ],
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildMapTypeOption(BuildContext context, MapType type, String label, IconData icon) {
    final isSelected = currentMapType == type;
    return GestureDetector(
      onTap: () {
        onTypeSelected(type);
        Navigator.pop(context);
      },
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isSelected ? Colors.amberAccent : Colors.grey[800],
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: isSelected ? Colors.black : Colors.white),
          ),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(color: isSelected ? Colors.amberAccent : Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }
}
