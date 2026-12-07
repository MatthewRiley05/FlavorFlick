import 'package:flavor_flick/models/bookmark_model.dart';
import 'package:flavor_flick/modules/auth/openrice_login_screen.dart';
import 'package:flavor_flick/services/bookmark_cache.dart';
import 'package:flutter/material.dart';

class BookmarkSettings extends StatefulWidget {
  const BookmarkSettings({super.key, required this.onBookmarksSynced});

  final VoidCallback onBookmarksSynced;

  @override
  State<BookmarkSettings> createState() => _BookmarkSettingsState();
}

class _BookmarkSettingsState extends State<BookmarkSettings> {
  int _cachedCount = 0;

  @override
  void initState() {
    super.initState();
    _cachedCount = BookmarkCache.load().length;
  }

  Future<void> _openOpenRiceLogin() async {
    final imported = await Navigator.of(context).push<List<BookmarkHtml>>(
      MaterialPageRoute(builder: (_) => const OpenRiceLoginScreen()),
    );

    if (imported != null && imported.isNotEmpty) {
      setState(() => _cachedCount = imported.length);
      widget.onBookmarksSynced();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Imported ${imported.length} OpenRice bookmarks'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        Icons.login_rounded,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: const Text('Sync OpenRice Account'),
      subtitle: Text(
        _cachedCount > 0
            ? '$_cachedCount bookmarks synced'
            : 'Log in to import your saved list',
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
      onTap: _openOpenRiceLogin,
    );
  }
}
