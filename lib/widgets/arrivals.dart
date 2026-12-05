import 'package:flutter/material.dart';

import '../api.dart';
import '../format.dart';
import '../i18n.dart';
import '../models.dart';
import 'line_badge.dart';

/// Bold ETA text in the accent colour; "2 min ago" for a bus that went by.
class EtaText extends StatelessWidget {
  const EtaText(this.arrival, {super.key, required this.now, this.style});

  final Arrival arrival;
  final DateTime now;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Timetabled, not tracked, or gone: shown muted.
    final muted = arrival.scheduled || arrival.passed;
    return Text(
      arrival.passed ? formatAgo(context.t, arrival.expected, now) : formatEta(context.t, arrival.expected, now),
      style: (style ?? theme.textTheme.titleMedium)?.copyWith(
        fontWeight: muted ? FontWeight.w500 : FontWeight.bold,
        color: muted ? theme.colorScheme.onSurfaceVariant : theme.colorScheme.primary,
      ),
    );
  }
}

/// "1.4 km away", a highlighted "At the stop", "Scheduled" for a bus from
/// the timetable, or "Gone by".
class BusDistanceText extends StatelessWidget {
  const BusDistanceText(this.arrival, {super.key, this.extra});

  final Arrival arrival;
  final String? extra;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = context.t;
    final d = arrival.distanceMeters;
    final atStop = !arrival.passed && d != null && d <= 30;
    final text = [
      if (arrival.passed)
        t.passed
      else if (arrival.scheduled)
        t.scheduled
      else if (atStop)
        t.atTheStop
      else if (d != null)
        t.away(formatDistance(d)),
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
    final delay = formatDelay(context.t, arrival.delay) ?? _usually(context.t, arrival);
    return ListTile(
      // A scheduled bus or one gone by has no position to show or vehicle
      // to follow.
      onTap: arrival.scheduled || arrival.passed ? null : onTap,
      onLongPress: arrival.scheduled || arrival.passed ? null : onLongPress,
      leading: LineBadge(arrival.lineRef, size: 36),
      title: Text(arrival.destination, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: BusDistanceText(arrival, extra: delay),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        if (following)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Tooltip(
              message: context.t.followingInNotifications,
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

/// "usually 7 min early": a scheduled bus shown at the time it usually
/// comes rather than its timetabled one (see ScheduleCorrections).
String? _usually(AppLocalizations t, Arrival arrival) {
  final aimed = arrival.aimed;
  if (!arrival.scheduled || aimed == null) return null;
  final m = arrival.expected.difference(aimed).inMinutes;
  return m == 0 ? null : (m > 0 ? t.usuallyLate(m) : t.usuallyEarly(-m));
}

/// Arrivals at one stop grouped by line and destination.
class LineArrivalsList extends StatelessWidget {
  const LineArrivalsList({
    super.key,
    required this.arrivals,
    required this.servedLines,
    required this.now,
    this.horizonMinutes = BusApi.arrivalsHorizonMinutes,
  });

  /// Live, scheduled ([Arrival.scheduled]) and gone ([Arrival.passed]) buses.
  final List<Arrival> arrivals;

  /// Regular lines that serve the stop; ones with no buses coming are listed.
  final List<String> servedLines;
  final DateTime now;

  /// How far ahead [arrivals] reach.
  final int horizonMinutes;

  /// One line and destination: the next bus, then the one after it or, if
  /// one just went by, when.
  Widget _group(BuildContext context, List<Arrival> group, TextStyle? muted) {
    final theme = Theme.of(context);
    final t = context.t;
    final gone = group.where((a) => a.passed).lastOrNull;
    final coming = group.where((a) => !a.passed).toList();
    final next = coming.firstOrNull ?? gone!;
    final String? below;
    if (gone != null && coming.isNotEmpty) {
      final minutes = now.difference(gone.expected).inMinutes;
      below = minutes < 1 ? t.oneWentByNow : t.oneWentByAgo(minutes);
    } else if (coming.length > 1) {
      final then = formatEta(t, coming[1].expected, now);
      below = coming[1].scheduled ? t.thenEtaScheduled(then) : t.thenEta(then);
    } else {
      below = null;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 44, child: Align(alignment: Alignment.centerLeft, child: LineBadge(next.lineRef))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(next.destination, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
              BusDistanceText(next),
            ]),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              EtaText(next, now: now),
              if (below != null) Text(below, style: muted),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = context.t;
    final horizon = t.minutesSpan(horizonMinutes);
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
        for (final group in groups.values) _group(context, group, muted),
        if (groups.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(t.noBusesIn(horizon), style: muted),
          ),
        if (idle.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Text(groups.isEmpty ? t.linesLabel : t.notInNext(horizon),
                    style: theme.textTheme.bodySmall),
                Expanded(child: LineBadgeRow(idle, size: 18)),
              ],
            ),
          ),
      ],
    );
  }
}
