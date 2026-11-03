import 'package:flutter/material.dart';

import '../app_state.dart';
import 'favorites_screen.dart';
import 'lines_screen.dart';
import 'map_screen.dart';
import 'nearby_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  // Start on Favorites when there are some, otherwise on Nearby.
  late int _index = AppScope.of(context, listen: false).favoriteRefs.isEmpty ? 1 : 0;

  static const _destinations = [
    (icon: Icons.star_outline_rounded, selected: Icons.star_rounded, label: 'Favorites'),
    (icon: Icons.near_me_outlined, selected: Icons.near_me, label: 'Nearby'),
    (icon: Icons.directions_bus_outlined, selected: Icons.directions_bus, label: 'Lines'),
    (icon: Icons.map_outlined, selected: Icons.map, label: 'Map'),
  ];

  void _select(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final tabs = [
      FavoritesScreen(active: _index == 0, onBrowse: _select),
      NearbyScreen(active: _index == 1),
      const LinesScreen(),
      MapScreen(active: _index == 3),
    ];
    final body = IndexedStack(
      index: _index,
      children: [
        // Hidden tabs stay alive but stop animating (e.g. moving buses).
        for (final (i, tab) in tabs.indexed) TickerMode(enabled: i == _index, child: tab),
      ],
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
              for (final d in _destinations)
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
          for (final d in _destinations)
            NavigationDestination(icon: Icon(d.icon), selectedIcon: Icon(d.selected), label: d.label),
        ],
      ),
    );
  }
}
