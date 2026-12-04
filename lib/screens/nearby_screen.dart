import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../app_state.dart';
import '../format.dart';
import '../i18n.dart';
import '../location.dart';
import '../metro.dart';
import '../models.dart';
import '../widgets/auto_refresh.dart';
import '../widgets/bus_map.dart';
import '../widgets/live_buses.dart';
import '../widgets/common.dart';
import '../widgets/line_badge.dart';
import '../widgets/split_view.dart';
import 'line_page.dart';
import 'metro_line_page.dart';
import 'stop_page.dart';
import 'stop_search.dart';

/// Stops around the user's position (or a point picked on the map).
class NearbyScreen extends StatefulWidget {
  const NearbyScreen({super.key, required this.active});

  final bool active;

  @override
  State<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends State<NearbyScreen> with AutoRefresh {
  static const _radius = 800.0;

  /// Live buses within this distance are shown on the map.
  static const _busRadius = 1500.0;
  static const _minResults = 6;
  static const _maxResults = 30;
  static const _distance = Distance();

  final _map = MapController();
  LatLng? _origin;
  bool _manual = false;
  bool _locating = false;
  /// Why the user's position couldn't be used, until dismissed.
  LocationProblem? _notice;
  bool _mapReady = false;
  List<Vehicle> _vehicles = const [];

  @override
  Duration get refreshInterval => const Duration(seconds: 10);

  @override
  bool get refreshActive => widget.active;

  /// Live positions of every bus; the map shows the ones near the origin.
  @override
  Future<void> refresh() async {
    final app = AppScope.of(context, listen: false);
    app.recheckServer();
    try {
      final v = await app.api.fetchVehicles();
      if (mounted) setState(() => _vehicles = v);
    } catch (_) {
      // Keep the last positions; the next tick retries.
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.active) _locate();
  }

  @override
  void didUpdateWidget(NearbyScreen old) {
    super.didUpdateWidget(old);
    // Showing again, it refreshes as it comes into view (AutoRefresh).
    if (widget.active && !old.active && _origin == null) _locate();
    syncAutoRefresh();
  }

  Future<void> _locate() async {
    if (_locating) return;
    setState(() => _locating = true);
    final result = await AppScope.of(context, listen: false).locate();
    if (!mounted) return;
    final found = result.position;
    setState(() {
      _locating = false;
      _notice = found == null ? result.problem ?? LocationProblem.failed : null;
      _manual = found == null;
      _origin = found ?? _origin ?? salamancaCenter;
    });
    _moveMap();
  }

  /// Fresh buses, and a fresh position unless the user picked a spot.
  Future<void> _pullToRefresh() => Future.wait([refresh(), if (!_manual) _locate()]);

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

  /// Metropolitan stops within the radius, closest first.
  List<(MetroStopPlace, double)> _nearbyMetro(List<MetroStopPlace> places) {
    final origin = _origin;
    if (origin == null) return const [];
    return [
      for (final p in places)
        if (_distance(origin, p.position) case final d when d <= _radius) (p, d),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
  }

  void _openMetro(MetroStopPlace place) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => MetroStopSheet(place: place),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t.tabNearby),
        actions: [
          const StopSearchButton(),
          IconButton(
            tooltip: context.t.myLocation,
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
        final metro = _nearbyMetro(app.metroStops);
        return MapListSplit(
          id: 'nearby',
          map: _buildMap(nearby, metro),
          list: RefreshIndicator(onRefresh: _pullToRefresh, child: _buildList(nearby, metro)),
        );
      })),
    );
  }

  Widget _buildMap(List<(BusStop, double)> nearby, List<(MetroStopPlace, double)> metro) {
    return BusMap(
      controller: _map,
      options: MapOptions(
        initialCenter: _origin ?? salamancaCenter,
        initialZoom: 16,
        minZoom: 11,
        maxZoom: maxMapZoom,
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
          for (final (place, _) in metro)
            stopMarker(place.position, color: place.served.first.$1.color, onTap: () => _openMetro(place)),
          if (_origin != null) userMarker(_origin!, manual: _manual),
        ]),
        if (_origin case final origin?)
          LiveBusLayer(
            vehicles: _vehicles,
            where: (p) => _distance(origin, p) <= _busRadius,
            onTap: (v) => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => LinePage(lineRef: v.lineRef)),
            ),
          ),
      ],
    );
  }

  Widget _buildList(List<(BusStop, double)> nearby, List<(MetroStopPlace, double)> metro) {
    final theme = Theme.of(context);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const ServerOutageNotice(),
        if (_notice != null)
          MaterialBanner(
            content: Text(context.t.pickSpotHint(_notice!.describe(context.t))),
            leading: const Icon(Icons.location_off),
            actions: [TextButton(onPressed: () => setState(() => _notice = null), child: Text(context.t.ok))],
          ),
        if (_manual && _notice == null && _origin != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(context.t.pickedPointNotice,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
          ),
        if (_origin == null && !_locating)
          MessageView(icon: Icons.near_me, title: context.t.findingStops),
        for (final (stop, dist) in nearby)
          ListTile(
            onTap: () => openStop(context, stop.ref),
            leading: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(formatDistance(dist), style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold)),
                Text(formatWalk(context.t, dist), style: theme.textTheme.labelSmall),
              ],
            ),
            title: Text(stop.name),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: LineDestinationList(AppScope.of(context).destinationsAt(stop.ref)),
            ),
            trailing: FavoriteButton(stopRef: stop.ref),
          ),
        if (metro.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
            child: Text(context.t.metroStopsHeader,
                style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary)),
          ),
        for (final (place, dist) in metro)
          ListTile(
            onTap: () => _openMetro(place),
            leading: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(formatDistance(dist), style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold)),
                Text(formatWalk(context.t, dist), style: theme.textTheme.labelSmall),
              ],
            ),
            title: Text(place.name),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(spacing: 4, children: [
                for (final line in {for (final (l, _, _) in place.served) l})
                  LineBadge(line.ref, size: 20, color: line.color),
              ]),
            ),
            trailing: const Icon(Icons.schedule),
          ),
      ],
    );
  }
}
