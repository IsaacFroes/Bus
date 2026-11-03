import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../app_state.dart';
import '../format.dart';
import '../models.dart';
import '../widgets/arrivals.dart';
import '../widgets/auto_refresh.dart';
import '../widgets/bus_map.dart';
import '../widgets/common.dart';
import '../widgets/line_badge.dart';
import '../widgets/split_view.dart';

void openStop(BuildContext context, String stopRef) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => StopPage(stopRef: stopRef)));
}

/// Live arrivals at a single stop, with the approaching buses on a map.
class StopPage extends StatefulWidget {
  const StopPage({super.key, required this.stopRef});

  final String stopRef;

  @override
  State<StopPage> createState() => _StopPageState();
}

class _StopPageState extends State<StopPage> with AutoRefresh {
  List<Arrival>? _arrivals;
  Object? _error;
  DateTime? _updated;
  bool _loading = false;
  String? _lineFilter;

  @override
  Duration get refreshInterval => const Duration(seconds: 15);

  @override
  Future<void> refresh() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final list = await AppScope.of(context, listen: false).api.fetchArrivals(widget.stopRef);
      if (!mounted) return;
      setState(() {
        _arrivals = list;
        _error = null;
        _updated = DateTime.now();
      });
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
            Text(stop?.name ?? 'Stop ${widget.stopRef}', maxLines: 1, overflow: TextOverflow.ellipsis),
            Text('Stop ${widget.stopRef}', style: theme.textTheme.bodySmall),
          ],
        ),
        actions: [
          FavoriteButton(stopRef: widget.stopRef),
          IconButton(
            tooltip: 'Refresh',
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

  List<Arrival> get _visibleArrivals =>
      (_arrivals ?? const []).where((a) => _lineFilter == null || a.lineRef == _lineFilter).toList();

  Widget _buildMap(BusStop stop) {
    final seen = <String>{};
    final buses = [
      for (final a in _visibleArrivals)
        if (a.vehiclePosition != null && seen.add(a.vehicleId)) busMarker(a.vehiclePosition!, a.lineRef),
    ];
    return BusMap(
      options: MapOptions(initialCenter: stop.position, initialZoom: 16, minZoom: 11, maxZoom: maxMapZoom),
      children: [
        MarkerLayer(markers: [stopMarker(stop.position, selected: true), ...buses]),
      ],
    );
  }

  Widget _buildList(BusStop? stop) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final arrivals = _visibleArrivals;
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
      body = ListView(children: const [
        SizedBox(height: 48),
        MessageView(icon: Icons.schedule, title: 'No buses expected right now'),
      ]);
    } else {
      body = ListView.separated(
        itemCount: arrivals.length,
        separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
        itemBuilder: (_, i) => ArrivalTile(arrival: arrivals[i], now: now),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                    label: const Text('All'),
                    selected: _lineFilter == null,
                    onSelected: (_) => setState(() => _lineFilter = null),
                  ),
                ),
                for (final l in lines)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      avatar: CircleAvatar(backgroundColor: LineColors.of(l), radius: 6),
                      label: Text([l, ?destinations[l]].join(' · ')),
                      selected: _lineFilter == l,
                      onSelected: (sel) => setState(() => _lineFilter = sel ? l : null),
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
              _error != null
                  ? 'Update failed · showing data from ${formatClockSeconds(_updated!)}'
                  : 'Updated ${formatClockSeconds(_updated!)} · refreshes every 15 s',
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
  late final Future<List<Arrival>> _future =
      AppScope.of(context, listen: false).api.fetchArrivals(widget.stopRef, line: widget.lineRef);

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
                  Text(stop?.name ?? 'Stop ${widget.stopRef}', style: theme.textTheme.titleMedium),
                  Text('Stop ${widget.stopRef}', style: theme.textTheme.bodySmall),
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
                if (snap.hasError) return Text('${snap.error}', style: TextStyle(color: theme.colorScheme.error));
                if (!snap.hasData) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final list = snap.data!.take(3).toList();
                if (list.isEmpty) return const Text('No buses of this line expected right now');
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
                  nav.push(MaterialPageRoute(builder: (_) => StopPage(stopRef: widget.stopRef)));
                },
                icon: const Icon(Icons.schedule),
                label: const Text('All arrivals'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
