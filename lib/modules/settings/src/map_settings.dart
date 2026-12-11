import 'package:flavor_flick/modules/settings/src/radio_picker_dialog.dart';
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

  Future<void> _showSearchTypeDialog() async {
    final result = await showRadioPickerDialog<String>(
      context,
      title: 'Search Type',
      current: _selectedSearchType,
      options: const [
        ('Directions', 'Directions'),
        ('Search', 'Search'),
      ],
    );

    if (result != null && result != _selectedSearchType) {
      await PrefService.instance.setString(PrefKey.searchType, result);
      widget.onSearchTypeChanged(result);
      if (mounted) setState(() => _selectedSearchType = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        Icons.map_rounded,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: const Text('Search Type'),
      subtitle: Text(_selectedSearchType),
      trailing: const Icon(Icons.chevron_right_rounded),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      onTap: _showSearchTypeDialog,
    );
  }
}
