import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../app_state.dart';
import '../models.dart';
import '../widgets/auto_refresh.dart';
import '../widgets/bus_map.dart';
import '../widgets/common.dart';
import '../widgets/line_badge.dart';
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
          Expanded(child: Text(line?.name ?? 'Line ${widget.lineRef}', maxLines: 2, overflow: TextOverflow.ellipsis)),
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
          return LayoutBuilder(builder: (context, constraints) {
            final map = _buildMap(route);
            final list = _buildStopList(route);
            if (constraints.maxWidth >= 900) {
              return Row(children: [
                Expanded(child: map),
                const VerticalDivider(width: 1),
                SizedBox(width: 400, child: list),
              ]);
            }
            return Column(children: [
              SizedBox(height: constraints.maxHeight * 0.45, child: map),
              const Divider(height: 1),
              Expanded(child: list),
            ]);
          });
        },
      ),
    );
  }

  Widget _buildMap(LineRoute route) {
    final color = LineColors.of(widget.lineRef);
    final points = route.path.isNotEmpty ? route.path : [for (final s in route.stops) s.position];
    return BusMap(
      controller: _map,
      options: MapOptions(
        initialCenter: salamancaCenter,
        initialZoom: 13,
        minZoom: 11,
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
          for (final s in route.stops)
            stopMarker(
              s.position,
              color: color,
              selected: s.ref == _selectedStop,
              onTap: () => _selectStop(s),
            ),
        ]),
        MarkerLayer(markers: [for (final v in _vehicles) busMarker(v.position, v.lineRef)]),
      ],
    );
  }

  Widget _buildStopList(LineRoute route) {
    final app = AppScope.of(context);
    final theme = Theme.of(context);
    final color = LineColors.of(widget.lineRef);
    final ordered = route.path.isNotEmpty;
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: route.stops.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              '${route.stops.length} stops · ${_vehicles.length} buses running',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
            ),
          );
        }
        final s = route.stops[i - 1];
        final transfers = (app.stop(s.ref)?.regularLines ?? const <String>[])
            .where((l) => l != widget.lineRef)
            .toList();
        return InkWell(
          onTap: () => _selectStop(s, moveMap: true),
          child: IntrinsicHeight(
            child: Row(children: [
              SizedBox(
                width: 48,
                child: ordered
                    ? _TimelineDot(color: color, first: i == 1, last: i == route.stops.length)
                    : Icon(Icons.place_outlined, color: color),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.name, style: theme.textTheme.bodyLarge?.copyWith(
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
      },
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
