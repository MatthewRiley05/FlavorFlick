// lib/screens/swipe_screen.dart
import 'package:flavor_flick/models/bookmark_model.dart';
import 'package:flavor_flick/modules/auth/openrice_login_screen.dart';
import 'package:flavor_flick/services/bookmark_cache.dart';
import 'package:flavor_flick/services/html_fetcher.dart';
import 'package:flavor_flick/services/location_service.dart';
import 'package:flavor_flick/services/openrice_parser.dart';
import 'package:flavor_flick/services/pref_keys.dart';
import 'package:flavor_flick/services/prefs_helper.dart';
import 'package:flavor_flick/services/routes_service.dart';
import 'package:flavor_flick/modules/swipe/src/card_container.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:url_launcher/url_launcher.dart';

class SwipeScreen extends StatefulWidget {
  const SwipeScreen({
    super.key,
    required this.bookmarkLink,
    required this.searchType,
    this.controller,
  });

  final String bookmarkLink;
  final String searchType;
  final CardSwiperController? controller;

  @override
  State<SwipeScreen> createState() => _SwipeScreenState();
}

class _SwipeScreenState extends State<SwipeScreen> {
  bool _isLoading = true;
  String _activeLink = '';
  List<BookmarkHtml> _bookmarks = [];
  final _userLocation = LocationService();
  late final RoutesService _routes;

  @override
  void initState() {
    super.initState();
    final apiKey = dotenv.env['ROUTES_API_KEY'] ?? '';
    if (kDebugMode) {
      debugPrint(
        'API Key loaded: ${apiKey.isNotEmpty ? "Yes (${apiKey.length} chars)" : "No"}',
      );
    }
    _routes = RoutesService(apiKey);
    _initAndFetch();
  }

  Future<void> _initAndFetch() async {
    final saved = PrefService.instance.getString(PrefKey.bookmarkLink) ?? '';
    _activeLink = widget.bookmarkLink.isNotEmpty ? widget.bookmarkLink : saved;

    final cached = BookmarkCache.load();
    if (cached.isNotEmpty) {
      await _populateDistancesAndShow(cached, persistDistances: true);
      return;
    }

    if (_activeLink.isEmpty) {
      setState(() {
        _isLoading = false;
      });
      return;
    }

    await _fetchData(_activeLink);
  }

  Future<void> _fetchData(String url) async {
    try {
      final raw = await fetchBookmarksHtml(url);
      debugPrint('Raw HTML length: ${raw.length}');

      final parsed = parseBookmarks(raw);
      debugPrint('Parsed bookmarks count: ${parsed.length}');

      await _populateDistancesAndShow(parsed);
    } catch (e, st) {
      debugPrint('Bookmark load failed: $e\n$st');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _populateDistancesAndShow(
    List<BookmarkHtml> bookmarks, {
    bool persistDistances = false,
  }) async {
    final needsDistance = bookmarks.where((b) => b.distance == null).toList();
    if (needsDistance.isNotEmpty) {
      final pos = await _userLocation.current();
      if (pos != null) {
        const int batchSize = 5;
        for (int i = 0; i < needsDistance.length; i += batchSize) {
          final batch = needsDistance.skip(i).take(batchSize).toList();
          await Future.wait(
            batch.map((b) async {
              try {
                final distanceResult = await _routes.distance(
                  originLat: pos.latitude,
                  originLng: pos.longitude,
                  destinationAddress: b.address,
                );
                b.distance = distanceResult;
                debugPrint('Distance to ${b.name}: ${distanceResult?.pretty}');
              } catch (e) {
                debugPrint('Failed to get distance for ${b.name}: $e');
              }
            }),
          );
        }
        if (persistDistances) {
          await BookmarkCache.save(bookmarks);
        }
      }
    }

    bookmarks.sort((a, b) {
      if (a.distance == null && b.distance == null) return 0;
      if (a.distance == null) return 1;
      if (b.distance == null) return -1;

      return a.distance!.meters.compareTo(b.distance!.meters);
    });

    if (!mounted) return;
    setState(() {
      _bookmarks = bookmarks;
      _isLoading = false;
    });
  }

  Future<void> _openOpenRiceLogin() async {
    final imported = await Navigator.of(context).push<List<BookmarkHtml>>(
      MaterialPageRoute(builder: (_) => const OpenRiceLoginScreen()),
    );
    if (imported != null && imported.isNotEmpty && mounted) {
      setState(() => _isLoading = true);
      _activeLink =
          PrefService.instance.getString(PrefKey.bookmarkLink) ??
          OpenRiceLoginScreen.savedListUrl;
      await _populateDistancesAndShow(imported, persistDistances: true);
    }
  }

  Future<void> _openInGoogleMaps(BookmarkHtml bookmark) async {
    try {
      final query = Uri.encodeComponent('${bookmark.name} ${bookmark.address}');

      final url = widget.searchType == 'Directions'
          ? 'https://www.google.com/maps/dir/?api=1&destination=$query'
          : 'https://www.google.com/maps/search/?api=1&query=$query';

      debugPrint('Attempting to open: $url');

      final uri = Uri.parse(url);

      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        debugPrint('Successfully launched Google Maps');
      } else {
        debugPrint('canLaunchUrl returned false for: $url');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open Google Maps')),
          );
        }
      }
    } catch (e) {
      debugPrint('Failed to open Google Maps: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error opening Google Maps')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget body;

    if (_isLoading) {
      body = const CircularProgressIndicator();
    } else if (_bookmarks.isEmpty) {
      body = Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _activeLink.isEmpty
                  ? 'Connect your OpenRice account to load your saved restaurants.'
                  : 'No bookmarks loaded yet.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _openOpenRiceLogin,
              icon: const Icon(Icons.login_rounded),
              label: const Text('Connect OpenRice'),
            ),
          ],
        ),
      );
    } else {
      body = CardSwiper(
        controller: widget.controller,
        cardsCount: _bookmarks.length,
        isLoop: false,
        onSwipe: (previousIndex, currentIndex, direction) {
          if (direction == CardSwiperDirection.right) {
            if (previousIndex >= 0 && previousIndex < _bookmarks.length) {
              _openInGoogleMaps(_bookmarks[previousIndex]);
            }
          }
          return true;
        },
        cardBuilder: (_, index, __, ___) =>
            CardContainer(bookmark: _bookmarks[index]),
      );
    }

    return Scaffold(
      body: SafeArea(child: Center(child: body)),
    );
  }
}
