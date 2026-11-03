import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../app_state.dart';
import '../format.dart';
import '../metro.dart';
import '../widgets/bus_map.dart';
import '../widgets/line_badge.dart';
import 'stop_page.dart';

void openMetroLine(BuildContext context, MetroLine line, {MetroDirection? direction, MetroStop? stop}) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => MetroLinePage(line: line, initialDirection: direction, initialStop: stop),
    ),
  );
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String _formatDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// A metropolitan line: route, stops and the published timetable.
class MetroLinePage extends StatefulWidget {
  const MetroLinePage({super.key, required this.line, this.initialDirection, this.initialStop});

  final MetroLine line;
  final MetroDirection? initialDirection;

  /// Stop to show estimated arrivals for; must belong to [initialDirection].
  final MetroStop? initialStop;

  @override
  State<MetroLinePage> createState() => _MetroLinePageState();
}

class _MetroLinePageState extends State<MetroLinePage> {
  static const _calendar = ServiceCalendar();
  final _map = MapController();
  final _scroll = ScrollController();
  late MetroDirection _dir = widget.initialDirection ?? widget.line.directions.first;

  /// Stop whose estimated arrivals are shown; null shows terminus departures.
  late MetroStop? _stop = widget.initialStop;

  /// Timetable column being viewed; null means "today's".
  ServiceDay? _viewDay;

  MetroLine get line => widget.line;

  void _setDirection(MetroDirection d) {
    setState(() {
      _dir = d;
      _stop = null;
      if (_viewDay != null && !d.timetable.containsKey(_viewDay)) _viewDay = null;
    });
    final points = _points(d);
    if (points.length >= 2) {
      _map.fitCamera(CameraFit.bounds(bounds: LatLngBounds.fromPoints(points), padding: const EdgeInsets.all(32)));
    }
  }

  void _selectStop(MetroStop stop) {
    setState(() => _stop = stop == _stop ? null : stop);
    if (stop.position != null) _map.move(stop.position!, 15.5);
    _scroll.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  List<LatLng> _points(MetroDirection d) => d.path.isNotEmpty
      ? d.path
      : [
          for (final s in d.stops)
            if (s.position != null) s.position!,
        ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            LineBadge(line.ref, size: 34, color: line.color),
            const SizedBox(width: 12),
            Expanded(child: Text(line.name, maxLines: 2, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final map = _buildMap();
          final panel = _buildPanel();
          if (constraints.maxWidth >= 900) {
            return Row(
              children: [
                Expanded(child: map),
                const VerticalDivider(width: 1),
                SizedBox(width: 440, child: panel),
              ],
            );
          }
          return Column(
            children: [
              SizedBox(height: constraints.maxHeight * 0.32, child: map),
              const Divider(height: 1),
              Expanded(child: panel),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMap() {
    final points = _points(_dir);
    return BusMap(
      controller: _map,
      options: MapOptions(
        initialCenter: salamancaCenter,
        initialZoom: 12.5,
        minZoom: 10,
        initialCameraFit: points.length >= 2
            ? CameraFit.bounds(bounds: LatLngBounds.fromPoints(points), padding: const EdgeInsets.all(32))
            : null,
      ),
      children: [
        if (_dir.path.isNotEmpty)
          PolylineLayer(
            polylines: [
              Polyline(
                points: _dir.path,
                color: line.color,
                strokeWidth: 5,
                borderColor: Colors.white,
                borderStrokeWidth: 1.5,
              ),
            ],
          ),
        MarkerLayer(
          markers: [
            for (final s in _dir.stops)
              if (s.position != null)
                stopMarker(s.position!, color: line.color, selected: s == _stop, onTap: () => _selectStop(s)),
          ],
        ),
      ],
    );
  }

  Widget _buildPanel() {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayColumn = _calendar.serviceDay(today, _dir.timetable.keys);
    final viewDay = _viewDay ?? todayColumn;
    final viewingToday = _viewDay == null || _viewDay == todayColumn;
    final departures = viewingToday
        ? _dir.runningOn(today)
        : (viewDay == null ? const <MetroDeparture>[] : _dir.timetable[viewDay]!);
    final stop = _stop;
    final upcoming = _dir.upcoming(now, at: stop);
    final usedMarkers = {for (final d in _dir.timetable.values.expand((l) => l)) ...d.markers.split('')}
        .where(_dir.markers.containsKey)
        .toList();
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        if (line.directions.length > 1)
          SegmentedButton<MetroDirection>(
            showSelectedIcon: false,
            segments: [
              for (final d in line.directions) ButtonSegment(value: d, label: Text('From ${d.from.split(' (').first}')),
            ],
            selected: {_dir},
            onSelectionChanged: (s) => _setDirection(s.first),
          ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                stop == null ? 'Next departures from ${_dir.from}' : 'Estimated arrivals at ${stop.name}',
                style: theme.textTheme.titleSmall,
              ),
            ),
            if (stop != null)
              IconButton(
                tooltip: 'Show departures from ${_dir.from}',
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => _stop = null),
                icon: const Icon(Icons.close, size: 20),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (upcoming.isEmpty)
          Text('No departures in the next week', style: muted)
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final u in upcoming)
                _UpcomingChip(departure: u, now: now, color: line.color, estimated: stop != null),
            ],
          ),
        const SizedBox(height: 4),
        Text(
          stop == null
              ? 'Timetabled departures; this line has no live tracking. Tap a stop for estimated arrival times there.'
              : 'Estimated from the timetable and the distance along the route, at an average bus speed. '
                    'Traffic and stop variants can change it.',
          style: muted,
        ),
        const SizedBox(height: 20),
        Text('Timetable · departures from ${_dir.from.split(' (').first}', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final day in ServiceDay.values)
              if (_dir.timetable.containsKey(day))
                ChoiceChip(
                  label: Text(day == todayColumn ? '${day.label} (today)' : day.label),
                  selected: day == viewDay,
                  onSelected: (_) => setState(() => _viewDay = day == todayColumn ? null : day),
                ),
          ],
        ),
        if (todayColumn == null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('No service today.', style: muted),
          ),
        if (todayColumn == ServiceDay.weekdaySchool || todayColumn == ServiceDay.weekdayNoSchool)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('School days are estimated from the usual Castilla y León school calendar.', style: muted),
          ),
        const SizedBox(height: 12),
        if (viewDay != null)
          _TimetableGrid(departures: departures, now: viewingToday ? now : null, markers: _dir.markers),
        if (usedMarkers.isNotEmpty || _dir.notes.isNotEmpty || line.notes.isNotEmpty) ...[
          const SizedBox(height: 12),
          for (final key in usedMarkers)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('${_markerSymbol(key)}  ${_dir.markers[key]!.text}', style: muted),
            ),
          for (final n in [..._dir.notes, ...line.notes])
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('•  $n', style: muted),
            ),
        ],
        const SizedBox(height: 20),
        Text('Stops', style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        for (final (i, s) in _dir.stops.indexed)
          _MetroStopTile(
            stop: s,
            color: line.color,
            first: i == 0,
            last: i == _dir.stops.length - 1,
            selected: s == stop,
            onTap: () => _selectStop(s),
          ),
        const SizedBox(height: 20),
        Text(
          'Timetable from ${line.operator}'
          '${line.published == null ? '' : ', published ${_formatDate(line.published!)}'}.'
          ' Check ${line.source.replaceFirst('https://', '')} for changes.'
          ' Stop locations © OpenStreetMap contributors.',
          style: muted,
        ),
      ],
    );
  }
}

/// Footnote symbols: the source uses colours, which we show as letters.
String _markerSymbol(String key) => switch (key) {
  'r' => '†',
  'n' => '☾',
  _ => key,
};

class _UpcomingChip extends StatelessWidget {
  const _UpcomingChip({required this.departure, required this.now, required this.color, this.estimated = false});

  final ScheduledDeparture departure;
  final DateTime now;
  final Color color;

  /// Shows the time as an approximation ("≈ 09:22").
  final bool estimated;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mins = departure.time.difference(now).inMinutes;
    final when = mins < 60 ? (mins <= 0 ? 'now' : 'in $mins min') : formatDay(departure.time, now);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.6)),
        color: color.withValues(alpha: 0.12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${estimated ? '≈ ' : ''}${formatClock(departure.time)}'
            '${departure.departure.markers.split('').map(_markerSymbol).join()}',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          Text(when, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _TimetableGrid extends StatelessWidget {
  const _TimetableGrid({required this.departures, required this.now, required this.markers});

  final List<MetroDeparture> departures;

  /// When viewing today, departures before this are dimmed.
  final DateTime? now;
  final Map<String, MetroMarker> markers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (departures.isEmpty) {
      return Text('No departures', style: theme.textTheme.bodyMedium);
    }
    final nowMinutes = now == null ? null : now!.hour * 60 + now!.minute;
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final d in departures)
          SizedBox(
            width: 64,
            child: Text(
              d.clock + d.markers.split('').where(markers.containsKey).map(_markerSymbol).join(),
              style: theme.textTheme.bodyLarge?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
                color: nowMinutes != null && d.minutes < nowMinutes
                    ? theme.colorScheme.onSurface.withValues(alpha: 0.35)
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}

class _MetroStopTile extends StatelessWidget {
  const _MetroStopTile({
    required this.stop,
    required this.color,
    required this.first,
    required this.last,
    required this.selected,
    this.onTap,
  });

  final MetroStop stop;
  final Color color;
  final bool first;
  final bool last;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final app = AppScope.of(context);
    final cityStop = stop.cityRef == null ? null : app.stop(stop.cityRef!);
    final eta = stop.etaMinutes?.round();
    return Material(
      color: selected ? color.withValues(alpha: 0.15) : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: IntrinsicHeight(
          child: Row(
            children: [
              SizedBox(
                width: 32,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Column(
                      children: [
                        Expanded(child: Container(width: 4, color: first ? Colors.transparent : color)),
                        Expanded(child: Container(width: 4, color: last ? Colors.transparent : color)),
                      ],
                    ),
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: color, width: 3),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stop.name,
                        style: theme.textTheme.bodyLarge?.copyWith(fontWeight: selected ? FontWeight.bold : null),
                      ),
                      if (stop.note != null) Text(stop.note!, style: theme.textTheme.bodySmall),
                      if (stop.position == null)
                        Text(
                          'Location not on the map',
                          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                        ),
                    ],
                  ),
                ),
              ),
              if (eta != null && eta != 0)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Text(eta > 0 ? '+$eta min' : '−${-eta} min', style: theme.textTheme.bodySmall),
                ),
              if (cityStop != null)
                TextButton.icon(
                  style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  onPressed: () => openStop(context, cityStop.ref),
                  icon: const Icon(Icons.sensors, size: 18),
                  label: const Text('Live'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet listing the metropolitan lines at a stop, with next departures.
class MetroStopSheet extends StatelessWidget {
  const MetroStopSheet({super.key, required this.place});

  final MetroStopPlace place;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 12, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(place.name, style: theme.textTheme.titleMedium),
            Text('Metropolitan stop · estimated from the timetable', style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            for (final (line, dir, stop) in place.served)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: LineBadge(line.ref, color: line.color),
                title: Text('To ${dir.to}'),
                subtitle: Text(() {
                  final next = dir.upcoming(now, count: 3, at: stop);
                  if (next.isEmpty) return 'No buses soon';
                  final first = next.first.time.difference(now).inMinutes;
                  return [
                    '≈ ${formatDayClock(next.first.time, now)}${first < 60 ? ' (in $first min)' : ''}',
                    for (final n in next.skip(1)) formatDayClock(n.time, now),
                  ].join(', then ');
                }()),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(context);
                  openMetroLine(context, line, direction: dir, stop: stop);
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// List section with every metropolitan line, for the Lines screen.
class MetroLinesSection extends StatelessWidget {
  const MetroLinesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final lines = AppScope.of(context).metroLines;
    if (lines.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
          child: Text(
            'Metropolitan lines',
            style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
          child: Text('Timetables only, no live times', style: theme.textTheme.bodySmall),
        ),
        for (final l in lines)
          ListTile(
            leading: SizedBox(
              width: 56,
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: LineBadge(l.ref, size: 40, color: l.color),
                ),
              ),
            ),
            title: Text(l.name),
            subtitle: Text(() {
              final now = DateTime.now();
              final next = l.directions.first.upcoming(now, count: 1);
              return next.isEmpty
                  ? 'Avanza · no departures soon'
                  : 'Avanza · next from ${l.directions.first.from.split(' (').first} ${formatDayClock(next.first.time, now)}';
            }()),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => openMetroLine(context, l),
          ),
      ],
    );
  }
}
