import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../app_state.dart';
import '../format.dart';
import '../models.dart';
import '../widgets/bus_map.dart';
import '../widgets/common.dart';
import '../widgets/line_badge.dart';
import 'stop_page.dart';
import 'stop_search.dart';

/// Stops around the user's position (or a point picked on the map).
class NearbyScreen extends StatefulWidget {
  const NearbyScreen({super.key, required this.active});

  final bool active;

  @override
  State<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends State<NearbyScreen> {
  static const _radius = 800.0;
  static const _minResults = 6;
  static const _maxResults = 30;
  static const _distance = Distance();

  final _map = MapController();
  LatLng? _origin;
  bool _manual = false;
  bool _locating = false;
  String? _notice;
  bool _mapReady = false;

  @override
  void initState() {
    super.initState();
    if (widget.active) _locate();
  }

  @override
  void didUpdateWidget(NearbyScreen old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active && _origin == null) _locate();
  }

  Future<void> _locate() async {
    if (_locating) return;
    setState(() => _locating = true);
    final result = await AppScope.of(context, listen: false).locate();
    if (!mounted) return;
    final found = result.position;
    setState(() {
      _locating = false;
      _notice = found == null ? '${result.problem}. Tap the map to pick a spot.' : null;
      _manual = found == null;
      _origin = found ?? _origin ?? salamancaCenter;
    });
    _moveMap();
  }

  void _pick(LatLng point) {
    setState(() {
      _origin = point;
      _manual = true;
      _notice = null;
    });
  }

  /// Frames the origin together with the closest few stops.
  void _moveMap() {
    if (!_mapReady || _origin == null) return;
    final closest = _nearby(AppScope.of(context, listen: false).stops).take(5);
    _map.fitCamera(CameraFit.coordinates(
      coordinates: [_origin!, for (final (s, _) in closest) s.position],
      padding: const EdgeInsets.all(48),
      maxZoom: 17,
    ));
  }

  List<(BusStop, double)> _nearby(List<BusStop> stops) {
    final origin = _origin;
    if (origin == null) return const [];
    final all = [for (final s in stops) (s, _distance(origin, s.position))]
      ..sort((a, b) => a.$2.compareTo(b.$2));
    final within = all.where((e) => e.$2 <= _radius).length;
    return all.take(within.clamp(_minResults, _maxResults)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nearby'),
        actions: [
          const StopSearchButton(),
          IconButton(
            tooltip: 'My location',
            onPressed: _locating ? null : _locate,
            icon: const Icon(Icons.my_location),
          ),
        ],
        bottom: _locating
            ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator(minHeight: 2))
            : null,
      ),
      body: CatalogGate(child: Builder(builder: (context) {
        final app = AppScope.of(context);
        final nearby = _nearby(app.stops);
        return LayoutBuilder(builder: (context, constraints) {
          final map = _buildMap(nearby);
          final list = _buildList(nearby);
          if (constraints.maxWidth >= 900) {
            return Row(children: [
              Expanded(child: map),
              const VerticalDivider(width: 1),
              SizedBox(width: 420, child: list),
            ]);
          }
          return Column(children: [
            SizedBox(height: constraints.maxHeight * 0.4, child: map),
            const Divider(height: 1),
            Expanded(child: list),
          ]);
        });
      })),
    );
  }

  Widget _buildMap(List<(BusStop, double)> nearby) {
    return BusMap(
      controller: _map,
      options: MapOptions(
        initialCenter: _origin ?? salamancaCenter,
        initialZoom: 16,
        minZoom: 11,
        onMapReady: () {
          _mapReady = true;
          _moveMap();
        },
        onTap: (_, point) => _pick(point),
      ),
      children: [
        if (_origin != null)
          CircleLayer(circles: [
            CircleMarker(
              point: _origin!,
              radius: _radius,
              useRadiusInMeter: true,
              color: Colors.blue.withValues(alpha: 0.06),
              borderColor: Colors.blue.withValues(alpha: 0.4),
              borderStrokeWidth: 1,
            ),
          ]),
        MarkerLayer(markers: [
          for (final (stop, _) in nearby)
            stopMarker(stop.position, onTap: () => openStop(context, stop.ref)),
          if (_origin != null) userMarker(_origin!, manual: _manual),
        ]),
      ],
    );
  }

  Widget _buildList(List<(BusStop, double)> nearby) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        if (_notice != null)
          MaterialBanner(
            content: Text(_notice!),
            leading: const Icon(Icons.location_off),
            actions: [TextButton(onPressed: () => setState(() => _notice = null), child: const Text('OK'))],
          ),
        if (_manual && _notice == null && _origin != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text('Showing stops around the point you picked on the map',
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
          ),
        if (_origin == null && !_locating)
          const MessageView(icon: Icons.near_me, title: 'Finding stops near you…'),
        for (final (stop, dist) in nearby)
          ListTile(
            onTap: () => openStop(context, stop.ref),
            leading: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(formatDistance(dist), style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold)),
                Text(formatWalk(dist), style: theme.textTheme.labelSmall),
              ],
            ),
            title: Text(stop.name),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: LineBadgeRow(stop.regularLines, size: 20),
            ),
            trailing: FavoriteButton(stopRef: stop.ref),
          ),
      ],
    );
  }
}
