import 'package:flavor_flick/modules/settings/src/appearance_settings_screen.dart';
import 'package:flavor_flick/services/theme_notifier.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AppearanceSettings extends StatelessWidget {
  const AppearanceSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final mode = context.watch<ThemeNotifier>().themeMode;
    final label = switch (mode) {
      ThemeMode.light => 'Light',
      ThemeMode.dark => 'Dark',
      ThemeMode.system => 'System',
    };

    return ListTile(
      leading: Icon(
        Icons.palette_rounded,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: const Text('Appearance'),
      subtitle: Text('Theme · $label'),
      trailing: const Icon(Icons.chevron_right_rounded),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const AppearanceSettingsScreen(),
        ),
      ),
    );
  }
}
