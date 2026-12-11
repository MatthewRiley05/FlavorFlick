import 'package:flavor_flick/models/bookmark_filter.dart';
import 'package:flavor_flick/modules/home/src/animated_brand_title.dart';
import 'package:flavor_flick/modules/home/src/animated_nav_icon.dart';
import 'package:flavor_flick/modules/home/src/filter_sheet.dart';
import 'package:flavor_flick/modules/home/src/shared_axis_indexed_stack.dart';
import 'package:flavor_flick/modules/settings/src/screens/settings_screen.dart';
import 'package:flavor_flick/modules/swipe/src/screens/swipe_screen.dart';
import 'package:flavor_flick/services/haptics.dart';
import 'package:flavor_flick/services/pref_keys.dart';
import 'package:flavor_flick/services/prefs_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  int _syncVersion = 0;
  int _brandPulseCount = 0;
  String _searchType = "Directions";
  BookmarkFilter _filter = const BookmarkFilter();
  late final CardSwiperController _cardController;

  @override
  void initState() {
    super.initState();
    _cardController = CardSwiperController();
    final savedType = PrefService.instance.getString(PrefKey.searchType);
    if (savedType != null && savedType.isNotEmpty) {
      _searchType = savedType;
    }
  }

  @override
  void dispose() {
    _cardController.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    if (index == _selectedIndex) return;
    AppHaptics.tick();
    setState(() {
      _selectedIndex = index;
    });
  }

  Widget _appBarActionSwitcher({required Widget child}) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.8, end: 1.0).animate(animation),
          child: child,
        ),
      ),
      child: child,
    );
  }

  void _onBookmarksSynced() {
    setState(() {
      _syncVersion++;
      _selectedIndex = 0;
    });
  }

  void _updateSearchType(String searchType) {
    setState(() {
      _searchType = searchType;
    });
  }

  Future<void> _openFilterSheet() async {
    final next = await showBookmarkFilterSheet(context, current: _filter);
    if (next != null && mounted) {
      setState(() => _filter = next);
    }
  }

  List<Widget> get _screens => [
    SwipeScreen(
      key: ValueKey('$_searchType-$_syncVersion'),
      searchType: _searchType,
      filter: _filter,
      controller: _cardController,
      onRefreshTriggered: () => setState(() => _brandPulseCount++),
      onClearFilters: () => setState(() => _filter = const BookmarkFilter()),
    ),
    SettingsScreen(
      onBookmarksSynced: _onBookmarksSynced,
      onSearchTypeChanged: _updateSearchType,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selectedIndex != 0) {
          setState(() => _selectedIndex = 0);
        }
      },
      child: Scaffold(
      appBar: AppBar(
        leading: _appBarActionSwitcher(
          child: _selectedIndex == 0
              ? IconButton(
                  key: const ValueKey('filter-btn'),
                  tooltip: 'Filter',
                  onPressed: _openFilterSheet,
                  icon: Badge(
                    isLabelVisible: _filter.isActive,
                    child: const Icon(Icons.filter_alt_rounded),
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('no-filter-btn')),
        ),
        title: AnimatedBrandTitle(pulseTrigger: _brandPulseCount),
        centerTitle: true,
        actions: [
          _appBarActionSwitcher(
            child: _selectedIndex == 0
                ? IconButton(
                    key: const ValueKey('undo-btn'),
                    icon: const Icon(Icons.replay_rounded),
                    tooltip: 'Undo',
                    onPressed: _cardController.undo,
                  )
                : const SizedBox.shrink(key: ValueKey('no-undo-btn')),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        destinations: <NavigationDestination>[
          NavigationDestination(
            icon: AnimatedNavIcon(
              selected: _selectedIndex == 0,
              outlinedIcon: Icons.home_outlined,
              filledIcon: Icons.home_rounded,
            ),
            label: 'Home',
          ),
          NavigationDestination(
            icon: AnimatedNavIcon(
              selected: _selectedIndex == 1,
              outlinedIcon: Icons.settings_outlined,
              filledIcon: Icons.settings_rounded,
              turnsOnSelect: 0.25,
            ),
            label: 'Settings',
          ),
        ],
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onItemTapped,
      ),
      body: SharedAxisIndexedStack(index: _selectedIndex, children: _screens),
    ),
    );
  }
}
