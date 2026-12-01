import 'package:flutter/material.dart';

import '../api.dart';
import '../format.dart';
import '../models.dart';
import 'line_badge.dart';

/// Bold ETA text in the accent colour.
class EtaText extends StatelessWidget {
  const EtaText(this.arrival, {super.key, required this.now, this.style});

  final Arrival arrival;
  final DateTime now;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      formatEta(arrival.expected, now),
      style: (style ?? theme.textTheme.titleMedium)?.copyWith(
        fontWeight: arrival.scheduled ? FontWeight.w500 : FontWeight.bold,
        // Timetabled, not tracked: shown muted.
        color: arrival.scheduled ? theme.colorScheme.onSurfaceVariant : theme.colorScheme.primary,
      ),
    );
  }
}

/// "1.4 km away", a highlighted "At the stop", or "Scheduled" for a bus from
/// the timetable.
class BusDistanceText extends StatelessWidget {
  const BusDistanceText(this.arrival, {super.key, this.extra});

  final Arrival arrival;
  final String? extra;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final d = arrival.distanceMeters;
    final atStop = d != null && d <= 30;
    final text = [
      if (arrival.scheduled)
        'Scheduled'
      else if (atStop)
        'At the stop'
      else if (d != null)
        '${formatDistance(d)} away',
      ?extra,
    ].join(' · ');
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: atStop ? theme.colorScheme.error : theme.colorScheme.onSurfaceVariant,
        fontWeight: atStop ? FontWeight.w600 : null,
      ),
    );
  }
}

/// One bus on its way to a stop.
class ArrivalTile extends StatelessWidget {
  const ArrivalTile({
    super.key,
    required this.arrival,
    required this.now,
    this.onTap,
    this.onLongPress,
    this.following = false,
  });

  final Arrival arrival;
  final DateTime now;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Shown in the notification tray (see BusFollower).
  final bool following;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final delay = formatDelay(arrival.delay);
    return ListTile(
      // A scheduled bus has no position to show or vehicle to follow.
      onTap: arrival.scheduled ? null : onTap,
      onLongPress: arrival.scheduled ? null : onLongPress,
      leading: LineBadge(arrival.lineRef, size: 36),
      title: Text(arrival.destination, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: BusDistanceText(arrival, extra: delay),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        if (following)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Tooltip(
              message: 'Following in notifications',
              child: Icon(Icons.notifications_active, size: 20, color: theme.colorScheme.primary),
            ),
          ),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            EtaText(arrival, now: now),
            if (arrival.expected.difference(now).inMinutes < 60)
              Text(formatClock(arrival.expected), style: theme.textTheme.bodySmall),
          ],
        ),
      ]),
    );
  }
}

/// Arrivals at one stop grouped by line and destination.
class LineArrivalsList extends StatelessWidget {
  const LineArrivalsList({
    super.key,
    required this.arrivals,
    required this.servedLines,
    required this.now,
    this.horizon = BusApi.arrivalsHorizon,
  });

  /// Live and scheduled ([Arrival.scheduled]) buses.
  final List<Arrival> arrivals;

  /// Regular lines that serve the stop; ones with no buses coming are listed.
  final List<String> servedLines;
  final DateTime now;

  /// How far ahead [arrivals] reach, e.g. "90 min".
  final String horizon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final groups = <String, List<Arrival>>{};
    for (final a in arrivals) {
      groups.putIfAbsent(a.directionKey, () => []).add(a);
    }
    final withBuses = {for (final a in arrivals) a.lineRef};
    final idle = servedLines.where((l) => !withBuses.contains(l)).toList();
    final muted = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final group in groups.values)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                SizedBox(width: 44, child: Align(alignment: Alignment.centerLeft, child: LineBadge(group.first.lineRef))),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(group.first.destination,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
                    BusDistanceText(group.first),
                  ]),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    EtaText(group.first, now: now),
                    if (group.length > 1)
                      Text(
                        'then ${formatEta(group[1].expected, now)}${group[1].scheduled ? ' (scheduled)' : ''}',
                        style: muted,
                      ),
                  ],
                ),
              ],
            ),
          ),
        if (groups.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text('No buses in the next $horizon', style: muted),
          ),
        if (idle.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Text(groups.isEmpty ? 'Lines: ' : 'Not in the next $horizon: ',
                    style: theme.textTheme.bodySmall),
                Expanded(child: LineBadgeRow(idle, size: 18)),
              ],
            ),
          ),
      ],
    );
  }
}
