import 'package:flavor_flick/models/bookmark_filter.dart';
import 'package:flavor_flick/modules/home/src/animated_brand_title.dart';
import 'package:flavor_flick/modules/home/src/filter_sheet.dart';
import 'package:flavor_flick/modules/settings/src/screens/settings_screen.dart';
import 'package:flavor_flick/modules/swipe/src/screens/swipe_screen.dart';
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
    setState(() {
      _selectedIndex = index;
    });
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
        leading: _selectedIndex == 0
            ? IconButton(
                tooltip: 'Filter',
                onPressed: _openFilterSheet,
                icon: Badge(
                  isLabelVisible: _filter.isActive,
                  child: const Icon(Icons.tune_rounded),
                ),
              )
            : null,
        title: AnimatedBrandTitle(pulseTrigger: _brandPulseCount),
        centerTitle: true,
        actions: [
          if (_selectedIndex == 0)
            IconButton(
              icon: const Icon(Icons.replay_rounded),
              tooltip: 'Undo',
              onPressed: _cardController.undo,
            ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        destinations: <NavigationDestination>[
          NavigationDestination(
            icon: Icon(
              _selectedIndex == 0 ? Icons.home_rounded : Icons.home_outlined,
            ),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(
              _selectedIndex == 1
                  ? Icons.settings_rounded
                  : Icons.settings_outlined,
            ),
            label: 'Settings',
          ),
        ],
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onItemTapped,
      ),
      body: IndexedStack(index: _selectedIndex, children: _screens),
    ),
    );
  }
}
