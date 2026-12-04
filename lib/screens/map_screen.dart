import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../app_state.dart';
import '../i18n.dart';
import '../models.dart';
import '../widgets/auto_refresh.dart';
import '../widgets/bus_map.dart';
import '../widgets/common.dart';
import '../widgets/line_badge.dart';
import '../widgets/live_buses.dart';
import 'stop_page.dart';
import 'stop_search.dart';

/// City-wide live map: every bus in service, stops when zoomed in, and the
/// routes of the lines the user picks.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key, required this.active});

  final bool active;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with AutoRefresh {
  /// Below this zoom the 349 stops would just be clutter.
  static const _stopsZoom = 15.0;

  final _map = MapController();
  List<Vehicle> _vehicles = const [];
  final Set<String> _shownLines = {};
  final Map<String, LineRoute> _routes = {};
  bool _showStops = false;

  @override
  Duration get refreshInterval => const Duration(seconds: 10);

  @override
  bool get refreshActive => widget.active;

  @override
  void didUpdateWidget(MapScreen old) {
    super.didUpdateWidget(old);
    // Showing again, it refreshes as it comes into view (AutoRefresh).
    syncAutoRefresh();
  }

  @override
  Future<void> refresh() async {
    final app = AppScope.of(context, listen: false);
    app.recheckServer();
    try {
      final v = await app.api.fetchVehicles();
      if (mounted) setState(() => _vehicles = v);
    } catch (_) {
      // Keep the last positions; the next tick will retry.
    }
  }

  Future<void> _setLines(Set<String> lines) async {
    setState(() {
      _shownLines
        ..clear()
        ..addAll(lines);
    });
    final app = AppScope.of(context, listen: false);
    for (final l in lines.where((l) => !_routes.containsKey(l))) {
      try {
        final r = await app.route(l);
        if (mounted) setState(() => _routes[l] = r);
      } catch (_) {
        // Route unavailable; the line's buses are still shown.
      }
    }
  }

  Future<void> _pickLines() async {
    final app = AppScope.of(context, listen: false);
    final picked = await showModalBottomSheet<Set<String>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _LinePicker(lines: app.lines, initial: _shownLines),
    );
    if (picked != null) _setLines(picked);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final theme = Theme.of(context);
    final buses = _shownLines.isEmpty
        ? _vehicles
        : _vehicles.where((v) => _shownLines.contains(v.lineRef)).toList();
    final stops = _shownLines.isEmpty
        ? app.stops
        : app.stops.where((s) => s.lines.any(_shownLines.contains)).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(context.t.liveMap),
        actions: const [StopSearchButton()],
      ),
      body: CatalogGate(
        child: Column(children: [
          const ServerOutageNotice(),
          Expanded(child: _buildMap(context, app, theme, buses, stops)),
        ]),
      ),
      floatingActionButton: app.userLocation == null
          ? null
          : FloatingActionButton.small(
              tooltip: context.t.myLocation,
              onPressed: () => _map.move(app.userLocation!, 16),
              child: const Icon(Icons.my_location),
            ),
    );
  }

  Widget _buildMap(BuildContext context, AppState app, ThemeData theme, List<Vehicle> buses, List<BusStop> stops) {
    return Stack(children: [
          BusMap(
            controller: _map,
            options: MapOptions(
              initialCenter: salamancaCenter,
              initialZoom: 13.5,
              minZoom: 11,
              maxZoom: maxMapZoom,
              onPositionChanged: (camera, _) {
                final show = camera.zoom >= _stopsZoom;
                if (show != _showStops) setState(() => _showStops = show);
              },
            ),
            children: [
              PolylineLayer(polylines: [
                for (final l in _shownLines)
                  if (_routes[l]?.path.isNotEmpty ?? false)
                    Polyline(
                      points: _routes[l]!.path,
                      color: LineColors.of(l),
                      strokeWidth: 5,
                      borderColor: Colors.white,
                      borderStrokeWidth: 1.5,
                    ),
              ]),
              if (_showStops)
                MarkerLayer(markers: [
                  for (final s in stops) stopMarker(s.position, onTap: () => openStop(context, s.ref)),
                ]),
              LiveBusLayer(vehicles: buses),
              if (app.userLocation != null) MarkerLayer(markers: [userMarker(app.userLocation!)]),
            ],
          ),
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Row(children: [
              FilledButton.tonalIcon(
                onPressed: _pickLines,
                icon: const Icon(Icons.filter_list),
                label: Text(_shownLines.isEmpty ? context.t.showLines : context.t.linesCount(_shownLines.length)),
              ),
              if (_shownLines.isNotEmpty) ...[
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: context.t.showAllLines,
                  onPressed: () => _setLines({}),
                  icon: const Icon(Icons.close),
                ),
              ],
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(context.t.busesLive(buses.length), style: theme.textTheme.labelLarge),
              ),
            ]),
          ),
          if (!_showStops)
            Positioned(
              bottom: 28,
              left: 0,
              right: 0,
              child: Center(
                child: Chip(
                  avatar: const Icon(Icons.zoom_in, size: 18),
                  label: Text(context.t.zoomForStops),
                  backgroundColor: theme.colorScheme.surfaceContainerHigh,
                ),
              ),
            ),
        ]);
  }
}

class _LinePicker extends StatefulWidget {
  const _LinePicker({required this.lines, required this.initial});

  final List<BusLine> lines;
  final Set<String> initial;

  @override
  State<_LinePicker> createState() => _LinePickerState();
}

class _LinePickerState extends State<_LinePicker> {
  late final Set<String> _selected = {...widget.initial};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
            child: Row(children: [
              Expanded(child: Text(context.t.showLines, style: theme.textTheme.titleLarge)),
              TextButton(onPressed: () => setState(_selected.clear), child: Text(context.t.clear)),
              FilledButton(onPressed: () => Navigator.pop(context, _selected), child: Text(context.t.apply)),
            ]),
          ),
          Flexible(
            child: ListView(shrinkWrap: true, children: [
              for (final l in widget.lines.where((l) => l.kind != LineKind.special))
                CheckboxListTile(
                  value: _selected.contains(l.ref),
                  onChanged: (v) => setState(() => v! ? _selected.add(l.ref) : _selected.remove(l.ref)),
                  secondary: LineBadge(l.ref),
                  title: Text(l.name),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}
