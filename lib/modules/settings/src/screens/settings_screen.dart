import 'package:flavor_flick/modules/settings/src/appearance_settings.dart';
import 'package:flavor_flick/modules/settings/src/bookmark_settings.dart';
import 'package:flavor_flick/modules/settings/src/map_settings.dart';
import 'package:flavor_flick/modules/settings/src/route_limit_settings.dart';
import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.onBookmarksSynced,
    required this.onSearchTypeChanged,
  });
  final VoidCallback onBookmarksSynced;
  final ValueChanged<String> onSearchTypeChanged;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            BookmarkSettings(onBookmarksSynced: onBookmarksSynced),
            const RouteLimitSettings(),
            AppearanceSettings(),
            MapSettings(onSearchTypeChanged: onSearchTypeChanged),
          ],
        ),
      ),
    ),
  );
}
