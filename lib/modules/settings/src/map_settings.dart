import 'package:flavor_flick/services/pref_keys.dart';
import 'package:flavor_flick/services/prefs_helper.dart';
import 'package:flutter/material.dart';

class MapSettings extends StatefulWidget {
  const MapSettings({super.key, required this.onSearchTypeChanged});

  final ValueChanged<String> onSearchTypeChanged;

  @override
  State<MapSettings> createState() => _MapSettingsState();
}

class _MapSettingsState extends State<MapSettings> {
  String _selectedSearchType = 'Directions';

  @override
  void initState() {
    super.initState();
    final savedType = PrefService.instance.getString(PrefKey.searchType);
    if (savedType != null && savedType.isNotEmpty) {
      _selectedSearchType = savedType;
    }
  }

  Future<void> _selectType(String type) async {
    if (type == _selectedSearchType) return;
    setState(() => _selectedSearchType = type);
    await PrefService.instance.setString(PrefKey.searchType, type);
    widget.onSearchTypeChanged(type);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.map_rounded, color: colors.primary),
              const SizedBox(width: 16),
              Text('Google Maps Action', style: textTheme.bodyLarge),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 40),
            child: Text(
              _selectedSearchType == 'Directions'
                  ? 'Opens turn-by-turn directions when you swipe right.'
                  : 'Opens the restaurant pin and details in Google Maps.',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: 'Directions',
                icon: Icon(Icons.directions_rounded, size: 18),
                label: Text('Directions'),
              ),
              ButtonSegment(
                value: 'Search',
                icon: Icon(Icons.search_rounded, size: 18),
                label: Text('Search'),
              ),
            ],
            selected: {_selectedSearchType},
            onSelectionChanged: (selection) => _selectType(selection.first),
          ),
        ],
      ),
    );
  }
}
