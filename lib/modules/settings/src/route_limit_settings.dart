import 'package:flavor_flick/modules/settings/src/radio_picker_dialog.dart';
import 'package:flavor_flick/services/pref_keys.dart';
import 'package:flavor_flick/services/prefs_helper.dart';
import 'package:flutter/material.dart';

class RouteLimitSettings extends StatefulWidget {
  const RouteLimitSettings({super.key});

  static const int defaultLimit = 20;
  static const List<int> options = [15, 20, 35, 50, 0];

  @override
  State<RouteLimitSettings> createState() => _RouteLimitSettingsState();
}

class _RouteLimitSettingsState extends State<RouteLimitSettings> {
  late int _limit;

  @override
  void initState() {
    super.initState();
    _limit =
        PrefService.instance.getInt(PrefKey.routeLimit) ??
        RouteLimitSettings.defaultLimit;
  }

  String _optionLabel(int value) =>
      value == 0 ? 'All restaurants' : 'Top $value closest';

  String _subtitleFor(int value) => value == 0
      ? 'All restaurants use Google Routes'
      : 'Top $value use Google Routes · others use ~estimates';

  Future<void> _pickLimit() async {
    final chosen = await showRadioPickerDialog<int>(
      context,
      title: 'Exact Route Limit',
      current: _limit,
      description:
          'All cards still appear in your deck. This only limits how many closest restaurants call Google Routes API; the rest use free straight-line (~) estimates.',
      options: RouteLimitSettings.options
          .map((opt) => (opt, _optionLabel(opt)))
          .toList(),
    );

    if (chosen != null && chosen != _limit) {
      await PrefService.instance.setInt(PrefKey.routeLimit, chosen);
      if (mounted) setState(() => _limit = chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        Icons.route_rounded,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: const Text('Exact Route Limit'),
      subtitle: Text(_subtitleFor(_limit)),
      trailing: const Icon(Icons.chevron_right_rounded),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      onTap: _pickLimit,
    );
  }
}
