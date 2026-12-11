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

  String _labelFor(int value) =>
      value == 0 ? 'All restaurants' : 'Top $value closest';

  Future<void> _pickLimit() async {
    var selected = _limit;
    final chosen = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Walking Route Limit'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Exact walking routes are fetched for the closest restaurants first; others use straight-line estimates.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              RadioGroup<int>(
                groupValue: selected,
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => selected = value);
                  }
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: RouteLimitSettings.options
                      .map(
                        (opt) => RadioListTile<int>(
                          value: opt,
                          title: Text(_labelFor(opt)),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(selected),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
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
      title: const Text('Walking Route Limit'),
      subtitle: Text(_labelFor(_limit)),
      trailing: const Icon(Icons.chevron_right_rounded),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
      onTap: _pickLimit,
    );
  }
}
