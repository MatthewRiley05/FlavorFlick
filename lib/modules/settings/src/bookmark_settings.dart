import 'package:flavor_flick/models/bookmark_model.dart';
import 'package:flavor_flick/modules/auth/openrice_login_screen.dart';
import 'package:flavor_flick/modules/settings/src/bookmark_link_dialog.dart';
import 'package:flavor_flick/services/bookmark_cache.dart';
import 'package:flavor_flick/services/pref_keys.dart';
import 'package:flavor_flick/services/prefs_helper.dart';
import 'package:flutter/material.dart';

class BookmarkSettings extends StatefulWidget {
  const BookmarkSettings({super.key, required this.onBookmarkSubmitted});

  final ValueChanged<String> onBookmarkSubmitted;

  @override
  State<BookmarkSettings> createState() => _BookmarkSettingsState();
}

class _BookmarkSettingsState extends State<BookmarkSettings> {
  String _bookmarkLink = '';
  int _cachedCount = 0;

  @override
  void initState() {
    super.initState();
    _loadBookmarkState();
  }

  void _loadBookmarkState() {
    final savedLink = PrefService.instance.getString(PrefKey.bookmarkLink);
    final cached = BookmarkCache.load();
    setState(() {
      if (savedLink != null && savedLink.isNotEmpty) {
        _bookmarkLink = savedLink;
      }
      _cachedCount = cached.length;
    });
  }

  Future<void> _saveBookmarkLink(String link) async {
    await BookmarkCache.clear();
    await PrefService.instance.setString(PrefKey.bookmarkLink, link);
    setState(() => _cachedCount = 0);
    widget.onBookmarkSubmitted(link);
  }

  Future<void> _openOpenRiceLogin() async {
    final imported = await Navigator.of(context).push<List<BookmarkHtml>>(
      MaterialPageRoute(builder: (_) => const OpenRiceLoginScreen()),
    );

    if (imported != null && imported.isNotEmpty) {
      final savedLink =
          PrefService.instance.getString(PrefKey.bookmarkLink) ??
          OpenRiceLoginScreen.savedListUrl;
      setState(() {
        _bookmarkLink = savedLink;
        _cachedCount = imported.length;
      });
      widget.onBookmarkSubmitted(savedLink);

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
    return Column(
      spacing: 16,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            ListTile(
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
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 0,
              ),
              onTap: _openOpenRiceLogin,
            ),
            ListTile(
              leading: Icon(
                Icons.bookmark_rounded,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: const Text('OpenRice Bookmark Link'),
              subtitle: Text(
                _bookmarkLink.isEmpty
                    ? 'Not configured'
                    : _bookmarkLink.length > 25
                    ? '${_bookmarkLink.substring(0, 25)}...'
                    : _bookmarkLink,
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 0,
              ),
              onTap: () => _showBookmarkLinkDialog(),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _showBookmarkLinkDialog() async {
    final result = await showDialog<String>(
      context: context,
      builder: (context) => BookmarkLinkDialog(currentLink: _bookmarkLink),
    );

    if (result != null) {
      setState(() {
        _bookmarkLink = result;
      });
      await _saveBookmarkLink(result);

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Bookmark saved')));
      }
    }
  }
}
