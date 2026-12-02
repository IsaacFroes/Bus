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
import '../widgets/split_view.dart';
import 'stop_page.dart';

/// A line's route on the map, its live buses, and its stops in order.
class LinePage extends StatefulWidget {
  const LinePage({super.key, required this.lineRef});

  final String lineRef;

  @override
  State<LinePage> createState() => _LinePageState();
}

class _LinePageState extends State<LinePage> with AutoRefresh {
  late Future<LineRoute> _route = AppScope.of(context, listen: false).route(widget.lineRef);
  final _map = MapController();
  List<Vehicle> _vehicles = const [];
  String? _selectedStop;
  int _direction = 0;

  @override
  Duration get refreshInterval => const Duration(seconds: 10);

  @override
  Future<void> refresh() async {
    try {
      final v = await AppScope.of(context, listen: false).api.fetchVehicles(line: widget.lineRef);
      if (mounted) setState(() => _vehicles = v);
    } catch (_) {
      // Live positions are a bonus; keep the last known ones.
    }
  }

  void _selectStop(RouteStop stop, {bool moveMap = false}) {
    setState(() => _selectedStop = stop.ref);
    if (moveMap) _map.move(stop.position, 16.5);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => StopQuickSheet(stopRef: stop.ref, lineRef: widget.lineRef),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final line = app.line(widget.lineRef);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [
          LineBadge(widget.lineRef, size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Text(line?.name ?? context.t.lineNumber(widget.lineRef), maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
        ]),
      ),
      body: FutureBuilder<LineRoute>(
        future: _route,
        builder: (context, snap) {
          if (snap.hasError) {
            return ErrorView(
              error: snap.error!,
              onRetry: () => setState(() => _route = app.route(widget.lineRef)),
            );
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final route = snap.data!;
          return MapListSplit(
            id: 'line',
            mapFraction: 0.45,
            listWidth: 400,
            map: _buildMap(route, _visibleStops(route)),
            list: RefreshIndicator(onRefresh: refresh, child: _buildStopList(route)),
          );
        },
      ),
    );
  }

  /// The selected direction's stops in order, then any stops of the route
  /// that no direction lists (e.g. after a route change).
  ({List<RouteStop> ordered, List<RouteStop> other}) _split(LineRoute route) {
    final dirs = AppScope.of(context).directions(widget.lineRef);
    if (dirs.isEmpty) return (ordered: route.stops, other: const []);
    final byRef = {for (final s in route.stops) s.ref: s};
    final dir = dirs[_direction.clamp(0, dirs.length - 1)];
    final listed = {for (final d in dirs) ...d.stops};
    return (
      ordered: [for (final r in dir.stops) ?byRef[r]],
      other: [for (final s in route.stops) if (!listed.contains(s.ref)) s],
    );
  }

  List<RouteStop> _visibleStops(LineRoute route) {
    final split = _split(route);
    return [...split.ordered, ...split.other];
  }

  Widget _buildMap(LineRoute route, List<RouteStop> stops) {
    final color = LineColors.of(widget.lineRef);
    final points = route.path.isNotEmpty ? route.path : [for (final s in route.stops) s.position];
    return BusMap(
      controller: _map,
      options: MapOptions(
        initialCenter: salamancaCenter,
        initialZoom: 13,
        minZoom: 11,
        maxZoom: maxMapZoom,
        initialCameraFit: points.length >= 2
            ? CameraFit.bounds(bounds: LatLngBounds.fromPoints(points), padding: const EdgeInsets.all(32))
            : null,
      ),
      children: [
        if (route.path.isNotEmpty)
          PolylineLayer(polylines: [
            Polyline(
              points: route.path,
              color: color,
              strokeWidth: 5,
              borderColor: Colors.white,
              borderStrokeWidth: 1.5,
            ),
          ]),
        MarkerLayer(markers: [
          for (final s in stops)
            stopMarker(
              s.position,
              color: color,
              selected: s.ref == _selectedStop,
              onTap: () => _selectStop(s),
            ),
        ]),
        LiveBusLayer(vehicles: _vehicles),
      ],
    );
  }

  Widget _buildStopList(LineRoute route) {
    final app = AppScope.of(context);
    final theme = Theme.of(context);
    final color = LineColors.of(widget.lineRef);
    final dirs = app.directions(widget.lineRef);
    final split = _split(route);
    final ordered = split.ordered;
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline);

    Widget stopTile(RouteStop s, {Widget? leading}) {
      final transfers = (app.stop(s.ref)?.regularLines ?? const <String>[]).where((l) => l != widget.lineRef).toList();
      return InkWell(
        onTap: () => _selectStop(s, moveMap: true),
        child: IntrinsicHeight(
          child: Row(children: [
            SizedBox(width: 48, child: leading ?? Icon(Icons.place_outlined, color: color)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.name,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: s.ref == _selectedStop ? FontWeight.bold : null,
                      )),
                  const SizedBox(height: 2),
                  Row(children: [
                    Text('#${s.ref}', style: theme.textTheme.bodySmall),
                    const SizedBox(width: 8),
                    Expanded(child: LineBadgeRow(transfers, size: 16)),
                  ]),
                ]),
              ),
            ),
            FavoriteButton(stopRef: s.ref),
          ]),
        ),
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        if (dirs.length == 2)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                for (final (i, d) in dirs.indexed)
                  ButtonSegment(value: i, label: Text(context.t.toDestination(d.destination), overflow: TextOverflow.ellipsis)),
              ],
              selected: {_direction.clamp(0, 1)},
              onSelectionChanged: (sel) => setState(() => _direction = sel.first),
            ),
          )
        else if (dirs.length > 2)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Wrap(spacing: 6, runSpacing: 6, children: [
              for (final (i, d) in dirs.indexed)
                ChoiceChip(
                  label: Text(d.name),
                  selected: i == _direction,
                  onSelected: (_) => setState(() => _direction = i),
                ),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            dirs.isEmpty
                ? context.t.lineSummaryBoth(route.stops.length, _vehicles.length)
                : context.t.lineSummaryDir(
                    dirs[_direction.clamp(0, dirs.length - 1)].name, ordered.length, _vehicles.length),
            style: muted,
          ),
        ),
        for (final (i, s) in ordered.indexed)
          stopTile(s,
              leading: dirs.isEmpty && route.path.isEmpty
                  ? null
                  : _TimelineDot(color: color, first: i == 0, last: i == ordered.length - 1)),
        if (split.other.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(context.t.otherStops, style: muted),
          ),
          for (final s in split.other) stopTile(s),
        ],
      ],
    );
  }
}

class _TimelineDot extends StatelessWidget {
  const _TimelineDot({required this.color, required this.first, required this.last});

  final Color color;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Stack(alignment: Alignment.center, children: [
      Column(children: [
        Expanded(child: Container(width: 4, color: first ? Colors.transparent : color)),
        Expanded(child: Container(width: 4, color: last ? Colors.transparent : color)),
      ]),
      Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 3),
        ),
      ),
    ]);
  }
}
