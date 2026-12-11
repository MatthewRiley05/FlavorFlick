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
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            const _SectionHeader('Account'),
            BookmarkSettings(onBookmarksSynced: onBookmarksSynced),
            const Divider(indent: 16, endIndent: 16),
            const _SectionHeader('Navigation & Distance'),
            const RouteLimitSettings(),
            MapSettings(onSearchTypeChanged: onSearchTypeChanged),
            const Divider(indent: 16, endIndent: 16),
            const _SectionHeader('Appearance'),
            const AppearanceSettings(),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        title,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
