import 'package:flutter/material.dart';

import '../app_state.dart';
import '../i18n.dart';
import '../widgets/update_banner.dart';
import 'favorites_screen.dart';
import 'lines_screen.dart';
import 'map_screen.dart';
import 'nearby_screen.dart';
import 'settings_screen.dart';

/// The app's tabs. Each has its own navigator, so the pages opened from a
/// tab (a stop, a line, search) open inside it and the navigation bar stays;
/// back goes back within the tab, and tapping the tab showing goes back to
/// its start.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  /// The navigator of the tab showing, where pages open (null until the
  /// tabs are built).
  static NavigatorState? get tabNavigator {
    final shell = _HomeShellState._shown;
    return shell?._navigators[shell._index].currentState;
  }

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  /// The shell on screen, for [HomeShell.tabNavigator].
  static _HomeShellState? _shown;

  // Start on Favorites when there are some, otherwise on Nearby.
  late int _index = AppScope.of(context, listen: false).favoriteRefs.isEmpty ? 1 : 0;

  final _navigators = List.generate(5, (_) => GlobalKey<NavigatorState>());

  @override
  void initState() {
    super.initState();
    _shown = this;
  }

  @override
  void dispose() {
    if (_shown == this) _shown = null;
    super.dispose();
  }

  List<({IconData icon, IconData selected, String label})> _destinations(AppLocalizations t) => [
        (icon: Icons.star_outline_rounded, selected: Icons.star_rounded, label: t.tabFavorites),
        (icon: Icons.near_me_outlined, selected: Icons.near_me, label: t.tabNearby),
        (icon: Icons.directions_bus_outlined, selected: Icons.directions_bus, label: t.tabLines),
        (icon: Icons.map_outlined, selected: Icons.map, label: t.tabMap),
        (icon: Icons.settings_outlined, selected: Icons.settings, label: t.tabSettings),
      ];

  void _select(int i) {
    if (i == _index) {
      // The tab showing: back to its start.
      _navigators[i].currentState?.popUntil((route) => route.isFirst);
    } else {
      setState(() => _index = i);
    }
  }

  /// Tab [i]'s first page. Built inside its navigator, it follows the tab
  /// showing through [_Shell].
  static Widget _screen(BuildContext context, int i) {
    final shell = context.dependOnInheritedWidgetOfExactType<_Shell>()!;
    final active = shell.index == i;
    return switch (i) {
      0 => FavoritesScreen(active: active, onBrowse: shell.select),
      1 => NearbyScreen(active: active),
      2 => const LinesScreen(),
      3 => MapScreen(active: active),
      _ => const SettingsScreen(),
    };
  }

  /// Tab [i], with its own navigator; back pops its pages while it's the
  /// tab showing.
  Widget _tab(int i) => NavigatorPopHandler<Object?>(
        enabled: i == _index,
        onPopWithResult: (_) => _navigators[i].currentState?.maybePop(),
        child: Navigator(
          key: _navigators[i],
          onGenerateRoute: (settings) => MaterialPageRoute<void>(
            settings: settings,
            builder: (context) => _screen(context, i),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final destinations = _destinations(context.t);
    final body = _Shell(
      index: _index,
      select: _select,
      child: WithUpdateBanner(
        child: IndexedStack(
          index: _index,
          children: [
            // Hidden tabs stay alive but stop animating (e.g. moving buses)
            // and refreshing.
            for (var i = 0; i < _navigators.length; i++) TickerMode(enabled: i == _index, child: _tab(i)),
          ],
        ),
      ),
    );

    final wide = MediaQuery.sizeOf(context).width >= 720;
    if (wide) {
      return Scaffold(
        body: Row(children: [
          NavigationRail(
            selectedIndex: _index,
            onDestinationSelected: _select,
            labelType: NavigationRailLabelType.all,
            leading: const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Icon(Icons.directions_bus_filled, size: 32),
            ),
            destinations: [
              for (final d in destinations)
                NavigationRailDestination(
                  icon: Icon(d.icon),
                  selectedIcon: Icon(d.selected),
                  label: Text(d.label),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: body),
        ]),
      );
    }
    return Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: [
          for (final d in destinations)
            NavigationDestination(icon: Icon(d.icon), selectedIcon: Icon(d.selected), label: d.label),
        ],
      ),
    );
  }
}

/// The tab showing, for the tabs' first pages, which their navigators
/// build.
class _Shell extends InheritedWidget {
  const _Shell({required this.index, required this.select, required super.child});

  final int index;
  final ValueChanged<int> select;

  @override
  bool updateShouldNotify(_Shell old) => old.index != index || old.select != select;
}
