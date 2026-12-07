// lib/screens/swipe_screen.dart
import 'package:flavor_flick/models/bookmark_filter.dart';
import 'package:flavor_flick/models/bookmark_model.dart';
import 'package:flavor_flick/modules/auth/openrice_login_screen.dart';
import 'package:flavor_flick/services/bookmark_cache.dart';
import 'package:flavor_flick/services/location_service.dart';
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
    required this.searchType,
    this.filter = const BookmarkFilter(),
    this.controller,
  });

  final String searchType;
  final BookmarkFilter filter;
  final CardSwiperController? controller;

  @override
  State<SwipeScreen> createState() => _SwipeScreenState();
}

class _SwipeScreenState extends State<SwipeScreen> {
  bool _isLoading = true;
  bool _deckExhausted = false;
  int _deckVersion = 0;
  List<BookmarkHtml> _allBookmarks = [];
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

  @override
  void didUpdateWidget(covariant SwipeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filter != widget.filter) {
      _applyFilter();
    }
  }

  void _applyFilter() {
    setState(() {
      _bookmarks = widget.filter.apply(_allBookmarks);
      _deckExhausted = false;
      _deckVersion++;
    });
  }

  Future<void> _initAndFetch() async {
    final cached = BookmarkCache.load();
    if (cached.isNotEmpty) {
      await _populateDistancesAndShow(cached, persistDistances: true);
      return;
    }

    if (mounted) {
      setState(() => _isLoading = false);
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
      _allBookmarks = bookmarks;
      _bookmarks = widget.filter.apply(bookmarks);
      _isLoading = false;
    });
  }

  Future<void> _refreshDistancesAndReset() async {
    final cached = BookmarkCache.load();
    if (cached.isEmpty) return;

    for (final b in cached) {
      b.distance = null;
    }

    setState(() {
      _deckExhausted = false;
      _deckVersion++;
    });

    await _populateDistancesAndShow(cached, persistDistances: true);
  }

  Future<void> _openOpenRiceLogin() async {
    final imported = await Navigator.of(context).push<List<BookmarkHtml>>(
      MaterialPageRoute(builder: (_) => const OpenRiceLoginScreen()),
    );
    if (imported != null && imported.isNotEmpty && mounted) {
      setState(() => _isLoading = true);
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
      body = const Center(child: CircularProgressIndicator());
    } else if (_allBookmarks.isEmpty) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Connect your OpenRice account to load your saved restaurants.',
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
        ),
      );
    } else if (_bookmarks.isEmpty) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.filter_list_off_rounded,
                size: 48,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Text(
                'No restaurants match your filters',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'Tap the filter button in the top-left to adjust or clear filters.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    } else if (_deckExhausted) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.restaurant_menu_rounded,
                size: 48,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Text(
                'You\'ve swiped through all places',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'Pull down to refresh your location and reset the deck.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    } else {
      final colors = Theme.of(context).colorScheme;
      body = Column(
        children: [
          Expanded(
            child: CardSwiper(
              key: ValueKey('deck-$_deckVersion-${_bookmarks.length}'),
              controller: widget.controller,
              cardsCount: _bookmarks.length,
              isLoop: false,
              allowedSwipeDirection: const AllowedSwipeDirection.symmetric(
                horizontal: true,
              ),
              onEnd: () => setState(() => _deckExhausted = true),
              onUndo: (_, _, _) {
                if (_deckExhausted) setState(() => _deckExhausted = false);
                return true;
              },
              onSwipe: (previousIndex, currentIndex, direction) {
                if (direction == CardSwiperDirection.right) {
                  if (previousIndex >= 0 && previousIndex < _bookmarks.length) {
                    _openInGoogleMaps(_bookmarks[previousIndex]);
                  }
                }
                return true;
              },
              cardBuilder: (_, index, percentThresholdX, _) => CardContainer(
                bookmark: _bookmarks[index],
                swipeProgress: (percentThresholdX / 100).clamp(-1.0, 1.0),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () =>
                      widget.controller?.swipe(CardSwiperDirection.left),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.errorContainer,
                    foregroundColor: colors.onErrorContainer,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('Skip'),
                ),
                const SizedBox(width: 12),
                IconButton.filledTonal(
                  tooltip: 'Undo',
                  onPressed: () => widget.controller?.undo(),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(52, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: const Icon(Icons.replay_rounded),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: () =>
                      widget.controller?.swipe(CardSwiperDirection.right),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  icon: const Icon(Icons.directions_rounded),
                  label: const Text("Let's Go"),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => RefreshIndicator(
            onRefresh: _refreshDistancesAndReset,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(height: constraints.maxHeight, child: body),
            ),
          ),
        ),
      ),
    );
  }
}
