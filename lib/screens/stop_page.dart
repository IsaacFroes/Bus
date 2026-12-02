import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../api.dart';
import '../app_state.dart';
import '../follow.dart';
import '../format.dart';
import '../i18n.dart';
import '../models.dart';
import '../widgets/arrivals.dart';
import '../widgets/auto_refresh.dart';
import '../widgets/bus_map.dart';
import '../widgets/common.dart';
import '../widgets/line_badge.dart';
import '../widgets/live_buses.dart';
import '../widgets/split_view.dart';

void openStop(BuildContext context, String stopRef) {
  Navigator.of(context).push(StopPage.route(stopRef));
}

/// Live arrivals at a single stop, with the approaching buses on a map.
class StopPage extends StatefulWidget {
  const StopPage({super.key, required this.stopRef});

  final String stopRef;

  /// A route to the stop, named so it can be recognised (see [isRouteFor]).
  static Route<void> route(String stopRef) => MaterialPageRoute<void>(
        settings: RouteSettings(name: '/stop/$stopRef'),
        builder: (_) => StopPage(stopRef: stopRef),
      );

  static bool isRouteFor(Route<dynamic> route, String stopRef) => route.settings.name == '/stop/$stopRef';

  @override
  State<StopPage> createState() => _StopPageState();
}

class _StopPageState extends State<StopPage> with AutoRefresh {
  List<Arrival>? _arrivals;
  Object? _error;
  DateTime? _updated;
  bool _loading = false;
  String? _lineFilter;
  final _map = MapController();

  /// With a line selected, its route.
  LineRoute? _lineRoute;

  /// Every bus in service: unlike arrivals, the positions feed reports
  /// speeds, so the map can move buses from the first update.
  List<Vehicle> _vehicles = const [];

  @override
  Duration get refreshInterval => const Duration(seconds: 15);

  @override
  Future<void> refresh() async {
    if (_loading) return;
    setState(() => _loading = true);
    AppScope.of(context, listen: false).recheckServer();
    try {
      final api = AppScope.of(context, listen: false).api;
      _refreshVehicles(api);
      final list = await api.fetchArrivals(widget.stopRef);
      if (!mounted) return;
      setState(() {
        _arrivals = list;
        _error = null;
        _updated = DateTime.now();
      });
      // Then drop timetabled buses that went by early, once that's known.
      await AppScope.of(context, listen: false).checkPassed(widget.stopRef, list);
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final stop = app.stop(widget.stopRef);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(stop?.name ?? context.t.stopNumber(widget.stopRef), maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(context.t.stopNumber(widget.stopRef), style: theme.textTheme.bodySmall),
          ],
        ),
        actions: [
          FavoriteButton(stopRef: widget.stopRef),
          IconButton(
            tooltip: context.t.refresh,
            onPressed: _loading ? null : refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: _loading
            ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator(minHeight: 2))
            : null,
      ),
      body: MapListSplit(
        id: 'stop',
        mapFraction: 0.33,
        listWidth: 440,
        map: stop == null ? const SizedBox.shrink() : _buildMap(stop),
        list: _buildList(stop),
      ),
    );
  }

  Future<void> _refreshVehicles(BusApi api) async {
    try {
      final v = await api.fetchVehicles();
      if (mounted) setState(() => _vehicles = v);
    } catch (_) {
      // Keep the last positions; arrivals still carry where each bus is.
    }
  }

  /// Shows [line]'s route and buses, framing the stop and its next bus.
  Future<void> _setLineFilter(String? line) async {
    setState(() {
      _lineFilter = line;
      _lineRoute = null;
    });
    final stop = AppScope.of(context, listen: false).stop(widget.stopRef);
    if (line == null) {
      if (stop != null) _map.move(stop.position, 16);
      return;
    }
    final next = _visibleArrivals.where((a) => a.vehiclePosition != null).firstOrNull;
    if (stop != null) _frame(stop.position, next?.vehiclePosition);
    try {
      final route = await AppScope.of(context, listen: false).route(line);
      if (mounted && _lineFilter == line) setState(() => _lineRoute = route);
    } catch (_) {
      // The buses still show without the route line.
    }
  }

  void _frame(LatLng stop, LatLng? bus) {
    if (bus == null) {
      _map.move(stop, 16);
    } else {
      _map.fitCamera(CameraFit.coordinates(coordinates: [stop, bus], padding: const EdgeInsets.all(56), maxZoom: 17));
    }
  }

  List<Arrival> get _visibleArrivals =>
      (_arrivals ?? const []).where((a) => _lineFilter == null || a.lineRef == _lineFilter).toList();

  Widget _buildMap(BusStop stop) {
    final seen = <String>{};
    final line = _lineFilter;
    final live = {for (final v in _vehicles) v.id: v};
    final buses = [
      // With a line selected, all its buses; otherwise the ones on their way here.
      if (line != null)
        for (final v in _vehicles)
          if (v.lineRef == line && seen.add(v.id)) v,
      for (final a in _visibleArrivals)
        if (a.vehiclePosition != null && seen.add(a.vehicleId))
          live[a.vehicleId] ??
              Vehicle(id: a.vehicleId, lineRef: a.lineRef, position: a.vehiclePosition!, bearing: a.bearing),
    ];
    final route = _lineRoute;
    return BusMap(
      controller: _map,
      options: MapOptions(initialCenter: stop.position, initialZoom: 16, minZoom: 11, maxZoom: maxMapZoom),
      children: [
        if (line != null && route != null && route.path.isNotEmpty)
          PolylineLayer(polylines: [
            Polyline(
              points: route.path,
              color: LineColors.of(line).withValues(alpha: 0.8),
              strokeWidth: 4,
              borderColor: Colors.white,
              borderStrokeWidth: 1,
            ),
          ]),
        MarkerLayer(markers: [stopMarker(stop.position, selected: true)]),
        LiveBusLayer(vehicles: buses),
      ],
    );
  }

  /// Follows [a] in the notification tray, or stops following it.
  Future<void> _toggleFollow(BusStop stop, Arrival a) async {
    final follower = AppScope.of(context, listen: false).follower;
    final messenger = ScaffoldMessenger.of(context);
    final t = context.t;
    void show(String text, [SnackBarAction? action]) => messenger
      ..hideCurrentSnackBar()
      // Messages with an action stay until dismissed unless told otherwise.
      ..showSnackBar(SnackBar(content: Text(text), action: action, persist: false));

    if (follower.isFollowing(stop.ref, a.vehicleId)) {
      await follower.unfollow(stop.ref, a.vehicleId);
      show(t.stoppedFollowing(a.lineRef));
      return;
    }
    switch (await follower.follow(stop, a, t)) {
      case FollowResult.following:
        show(
          t.followingBus(a.lineRef),
          SnackBarAction(label: t.undo, onPressed: () => follower.unfollow(stop.ref, a.vehicleId)),
        );
      case FollowResult.notificationsDenied:
        show(
          t.allowNotifications,
          SnackBarAction(label: t.tabSettings, onPressed: follower.openSettings),
        );
      case FollowResult.unsupported:
        show(t.followAndroidOnly);
    }
  }

  Widget _buildList(BusStop? stop) {
    final theme = Theme.of(context);
    final t = context.t;
    final now = DateTime.now();
    final app = AppScope.of(context);
    // Live buses, plus timetabled ones the live feed doesn't list.
    final arrivals = app.arrivalsAt(widget.stopRef, _visibleArrivals, line: _lineFilter);
    final follower = app.follower;
    final lines = stop?.lines ?? const <String>[];
    // Where each line heads from this stop, for the filter chips.
    final destinations = <String, String>{};
    for (final (line, dest) in AppScope.of(context).destinationsAt(widget.stopRef)) {
      if (dest != null) destinations[line] = destinations.containsKey(line) ? '${destinations[line]} / $dest' : dest;
    }

    Widget body;
    if (_arrivals == null && _error != null) {
      body = ErrorView(error: _error!, onRetry: refresh);
    } else if (_arrivals == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (arrivals.isEmpty) {
      // During a server outage the live list is empty for every stop.
      final outage = app.serverEmpty && !app.hasScheduleToday;
      body = ListView(physics: const AlwaysScrollableScrollPhysics(), children: [
        const SizedBox(height: 48),
        MessageView(
          icon: outage ? Icons.cloud_off : Icons.schedule,
          title: outage ? t.noLiveArrivals : t.noBusesIn(t.minutesSpan(app.lookAheadMinutes)),
          message: outage || app.hasScheduleToday ? null : t.liveReachNote,
        ),
      ]);
    } else {
      body = ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: arrivals.length,
        separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
        itemBuilder: (_, i) => ArrivalTile(
          arrival: arrivals[i],
          now: now,
          // Show where this bus is, together with the stop.
          onTap: arrivals[i].vehiclePosition == null || stop == null
              ? null
              : () => _frame(stop.position, arrivals[i].vehiclePosition),
          onLongPress: stop == null || arrivals[i].vehicleId.isEmpty ? null : () => _toggleFollow(stop, arrivals[i]),
          following: stop != null && follower.isFollowing(stop.ref, arrivals[i].vehicleId),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ServerOutageNotice(),
        if (lines.length > 1)
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(t.all),
                    selected: _lineFilter == null,
                    onSelected: (_) => _setLineFilter(null),
                  ),
                ),
                for (final l in lines)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      avatar: CircleAvatar(backgroundColor: LineColors.of(l), radius: 6),
                      label: Text([l, ?destinations[l]].join(' · ')),
                      selected: _lineFilter == l,
                      onSelected: (sel) => _setLineFilter(sel ? l : null),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(child: RefreshIndicator(onRefresh: refresh, child: body)),
        if (_updated != null)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              [
                _error != null
                    ? t.updateFailedFrom(formatClockSeconds(_updated!))
                    : t.updatedEvery(formatClockSeconds(_updated!), 15),
                app.hasScheduleToday
                    ? t.liveReachSchedule(t.minutesSpan(BusApi.arrivalsHorizonMinutes))
                    : t.liveReach(t.minutesSpan(BusApi.arrivalsHorizonMinutes)),
                if (follower.supported && arrivals.isNotEmpty) t.holdToFollow,
              ].join('\n'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: _error != null ? theme.colorScheme.error : theme.colorScheme.outline,
              ),
            ),
          ),
      ],
    );
  }
}

/// Compact sheet with the next buses of one line at a stop.
class StopQuickSheet extends StatefulWidget {
  const StopQuickSheet({super.key, required this.stopRef, required this.lineRef});

  final String stopRef;
  final String lineRef;

  @override
  State<StopQuickSheet> createState() => _StopQuickSheetState();
}

class _StopQuickSheetState extends State<StopQuickSheet> {
  late final Future<List<Arrival>> _future = () async {
    final app = AppScope.of(context, listen: false);
    final list = await app.api.fetchArrivals(widget.stopRef, line: widget.lineRef);
    await app.checkPassed(widget.stopRef, list, line: widget.lineRef);
    return list;
  }();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final stop = app.stop(widget.stopRef);
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 12, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(stop?.name ?? context.t.stopNumber(widget.stopRef), style: theme.textTheme.titleMedium),
                  Text(context.t.stopNumber(widget.stopRef), style: theme.textTheme.bodySmall),
                ]),
              ),
              FavoriteButton(stopRef: widget.stopRef),
            ]),
            if (stop != null) ...[
              const SizedBox(height: 8),
              LineDestinationList(app.destinationsAt(stop.ref)),
            ],
            const SizedBox(height: 12),
            FutureBuilder<List<Arrival>>(
              future: _future,
              builder: (context, snap) {
                if (snap.hasError) {
                  return Text(describeError(context.t, snap.error!), style: TextStyle(color: theme.colorScheme.error));
                }
                if (!snap.hasData) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final list = app.arrivalsAt(widget.stopRef, snap.data!, line: widget.lineRef).take(3).toList();
                if (list.isEmpty) return Text(context.t.noBusesOfLineIn(context.t.minutesSpan(app.lookAheadMinutes)));
                final now = DateTime.now();
                return Column(children: [for (final a in list) ArrivalTile(arrival: a, now: now)]);
              },
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: () {
                  final nav = Navigator.of(context);
                  nav.pop();
                  nav.push(StopPage.route(widget.stopRef));
                },
                icon: const Icon(Icons.schedule),
                label: Text(context.t.allArrivals),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
