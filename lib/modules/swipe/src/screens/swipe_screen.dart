// lib/screens/swipe_screen.dart
import 'package:flavor_flick/models/bookmark_filter.dart';
import 'package:flavor_flick/models/bookmark_model.dart';
import 'package:flavor_flick/models/distance_result.dart';
import 'package:flavor_flick/modules/auth/openrice_login_screen.dart';
import 'package:flavor_flick/modules/settings/src/route_limit_settings.dart';
import 'package:flavor_flick/services/bookmark_cache.dart';
import 'package:flavor_flick/services/geo_utils.dart';
import 'package:flavor_flick/services/haptics.dart';
import 'package:flavor_flick/services/location_service.dart';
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
    required this.searchType,
    this.filter = const BookmarkFilter(),
    this.controller,
    this.onRefreshTriggered,
    this.onClearFilters,
  });

  final String searchType;
  final BookmarkFilter filter;
  final CardSwiperController? controller;
  final VoidCallback? onRefreshTriggered;
  final VoidCallback? onClearFilters;

  @override
  State<SwipeScreen> createState() => _SwipeScreenState();
}

class _SwipeScreenState extends State<SwipeScreen> {
  bool _isLoading = true;
  bool _isRefreshingRoutes = false;
  bool _deckExhausted = false;
  bool _wasPastThreshold = false;
  int _currentIndex = 0;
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
      _wasPastThreshold = false;
      _currentIndex = 0;
      _deckVersion++;
    });
  }

  Future<void> _initAndFetch() async {
    final cached = BookmarkCache.load();
    if (cached.isEmpty) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    // Show cached cards immediately (pre-sorted with last-known GPS if ready),
    // then refresh exact distances in the background.
    final quickPos = await _userLocation.lastKnown();
    if (quickPos != null) {
      for (final b in cached) {
        if (b.hasCoordinates) {
          b.distance = DistanceResult(
            haversineMeters(
              quickPos.latitude,
              quickPos.longitude,
              b.lat!,
              b.lng!,
            ),
            isEstimate: true,
          );
        }
      }
      _sortByDistance(cached);
    }

    if (!mounted) return;
    setState(() {
      _allBookmarks = cached;
      _bookmarks = widget.filter.apply(cached);
      _isLoading = false;
      _isRefreshingRoutes = true;
    });

    await _recalculateDistances(cached);
    if (mounted) {
      setState(() => _isRefreshingRoutes = false);
    }
  }

  void _sortByDistance(List<BookmarkHtml> bookmarks) {
    bookmarks.sort((a, b) {
      if (a.distance == null && b.distance == null) return 0;
      if (a.distance == null) return 1;
      if (b.distance == null) return -1;
      return a.distance!.meters.compareTo(b.distance!.meters);
    });
  }

  Future<void> _recalculateDistances(List<BookmarkHtml> bookmarks) async {
    for (final b in bookmarks) {
      b.distance = null;
    }
    await _populateDistancesAndShow(bookmarks, persistDistances: true);
  }

  Future<void> _populateDistancesAndShow(
    List<BookmarkHtml> bookmarks, {
    bool persistDistances = false,
  }) async {
    final needsDistance = bookmarks.where((b) => b.distance == null).toList();
    if (needsDistance.isNotEmpty) {
      final pos = await _userLocation.current();
      if (pos != null) {
        // Compute instant straight-line estimates for any cached coordinates.
        for (final b in needsDistance) {
          if (b.hasCoordinates) {
            final meters = haversineMeters(
              pos.latitude,
              pos.longitude,
              b.lat!,
              b.lng!,
            );
            b.distance = DistanceResult(meters, isEstimate: true);
          }
        }

        final withCoords = needsDistance.where((b) => b.hasCoordinates).toList()
          ..sort((a, b) => a.distance!.meters.compareTo(b.distance!.meters));
        final missingCoords =
            needsDistance.where((b) => !b.hasCoordinates).toList();

        final limit =
            PrefService.instance.getInt(PrefKey.routeLimit) ??
            RouteLimitSettings.defaultLimit;
        final topNearest = limit == 0
            ? withCoords
            : withCoords.take(limit).toList();

        // Geocode any uncached restaurants once + fetch exact routes for top N.
        final toLookup = [...missingCoords, ...topNearest];

        const int batchSize = 5;
        for (int i = 0; i < toLookup.length; i += batchSize) {
          final batch = toLookup.skip(i).take(batchSize).toList();
          await Future.wait(
            batch.map((b) async {
              try {
                final destination = [
                  b.name,
                  b.address,
                ].where((s) => s.trim().isNotEmpty).join(', ');
                final result = await _routes.lookup(
                  originLat: pos.latitude,
                  originLng: pos.longitude,
                  destinationAddress: destination,
                  destinationLat: b.lat,
                  destinationLng: b.lng,
                );
                if (result != null) {
                  b.distance = result.distance;
                  b.lat ??= result.lat;
                  b.lng ??= result.lng;
                }
                debugPrint('Distance to ${b.name}: ${b.distance?.pretty}');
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

    _sortByDistance(bookmarks);

    if (!mounted) return;
    setState(() {
      _allBookmarks = bookmarks;
      // Avoid resetting the deck if the user has already started swiping.
      if (_currentIndex == 0 && !_deckExhausted) {
        _bookmarks = widget.filter.apply(bookmarks);
      }
      _isLoading = false;
    });
  }

  Future<void> _refreshDistancesAndReset() async {
    AppHaptics.impact();
    widget.onRefreshTriggered?.call();
    final cached = BookmarkCache.load();
    if (cached.isEmpty) return;

    setState(() {
      _deckExhausted = false;
      _wasPastThreshold = false;
      _currentIndex = 0;
      _deckVersion++;
    });

    await _recalculateDistances(cached);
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

  Future<void> _openInOpenRice(BookmarkHtml bookmark) async {
    final uri = Uri.parse(
      'https://www.openrice.com/en/hongkong/r-p-r${bookmark.id}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open OpenRice')),
      );
    }
  }

  void _showRestaurantDetails(BookmarkHtml bookmark) {
    AppHaptics.tick();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) {
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        final textTheme = theme.textTheme;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                bookmark.name,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (bookmark.address.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.place_outlined,
                      size: 18,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        bookmark.address,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (bookmark.tags.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: bookmark.tags
                      .map(
                        (tag) => Chip(
                          label: Text(tag),
                          visualDensity: VisualDensity.compact,
                        ),
                      )
                      .toList(),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        _openInOpenRice(bookmark);
                      },
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: const Text('OpenRice'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        _openInGoogleMaps(bookmark);
                      },
                      icon: const Icon(Icons.directions_rounded, size: 18),
                      label: const Text('Google Maps'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget body;

    if (_isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_allBookmarks.isEmpty) {
      body = _StatusCard(
        icon: Icons.bookmarks_outlined,
        title: 'No bookmarks yet',
        subtitle:
            'Connect your OpenRice account to load your saved restaurants.',
        action: FilledButton.icon(
          onPressed: _openOpenRiceLogin,
          icon: const Icon(Icons.login_rounded),
          label: const Text('Connect OpenRice'),
        ),
      );
    } else if (_bookmarks.isEmpty) {
      body = _StatusCard(
        icon: Icons.no_meals_rounded,
        title: 'No restaurants found',
        subtitle:
            'Try loosening your distance or cuisine filter, or pull down to refresh.',
        useSecondaryTone: true,
        action: widget.filter.isActive && widget.onClearFilters != null
            ? FilledButton.tonalIcon(
                onPressed: () {
                  AppHaptics.tick();
                  widget.onClearFilters!();
                },
                icon: const Icon(Icons.filter_alt_off_rounded),
                label: const Text('Clear Filters'),
              )
            : null,
      );
    } else if (_deckExhausted) {
      body = const _StatusCard(
        icon: Icons.restaurant_menu_rounded,
        title: 'All caught up!',
        subtitle: 'Pull down to refresh your location and reset the deck.',
      );
    } else {
      final colors = Theme.of(context).colorScheme;
      final textTheme = Theme.of(context).textTheme;
      final displayIndex = _currentIndex.clamp(0, _bookmarks.length - 1) + 1;

      body = Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 2),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: colors.outlineVariant.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.layers_rounded,
                    size: 15,
                    color: colors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$displayIndex / ${_bookmarks.length}',
                    style: textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                  if (widget.filter.isActive) ...[
                    const SizedBox(width: 6),
                    Text(
                      '· Filtered',
                      style: textTheme.labelSmall?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: CardSwiper(
              key: ValueKey('deck-$_deckVersion-${_bookmarks.length}'),
              controller: widget.controller,
              cardsCount: _bookmarks.length,
              numberOfCardsDisplayed: _bookmarks.length < 2 ? 1 : 2,
              isLoop: false,
              allowedSwipeDirection: const AllowedSwipeDirection.symmetric(
                horizontal: true,
              ),
              onEnd: () => setState(() => _deckExhausted = true),
              onUndo: (_, currentIndex, _) {
                AppHaptics.undo();
                _wasPastThreshold = false;
                setState(() {
                  _deckExhausted = false;
                  _currentIndex = currentIndex;
                });
                return true;
              },
              onSwipe: (previousIndex, currentIndex, direction) {
                _wasPastThreshold = false;
                if (direction == CardSwiperDirection.right) {
                  AppHaptics.confirm();
                  if (previousIndex >= 0 && previousIndex < _bookmarks.length) {
                    _openInGoogleMaps(_bookmarks[previousIndex]);
                  }
                } else {
                  AppHaptics.skip();
                }
                if (currentIndex != null) {
                  setState(() => _currentIndex = currentIndex);
                }
                return true;
              },
              cardBuilder: (_, index, percentThresholdX, _) {
                if (index == _currentIndex) {
                  final absPct = percentThresholdX.abs();
                  if (!_wasPastThreshold && absPct >= 45) {
                    _wasPastThreshold = true;
                    AppHaptics.tick();
                  } else if (_wasPastThreshold && absPct < 35) {
                    _wasPastThreshold = false;
                    AppHaptics.tick();
                  }
                }
                return CardContainer(
                  bookmark: _bookmarks[index],
                  swipeProgress: (percentThresholdX / 100).clamp(-1.0, 1.0),
                  onTap: () => _showRestaurantDetails(_bookmarks[index]),
                );
              },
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
              child: SizedBox(
                height: constraints.maxHeight,
                child: Column(
                  children: [
                    if (_isRefreshingRoutes)
                      const LinearProgressIndicator(minHeight: 2),
                    Expanded(child: body),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.useSecondaryTone = false,
    this.action,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool useSecondaryTone;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final badgeBg =
        useSecondaryTone ? colors.secondaryContainer : colors.primaryContainer;
    final badgeFg = useSecondaryTone
        ? colors.onSecondaryContainer
        : colors.onPrimaryContainer;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          elevation: 0,
          color: colors.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: BorderSide(
              color: colors.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(icon, size: 32, color: badgeFg),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (action != null) ...[
                  const SizedBox(height: 20),
                  action!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
