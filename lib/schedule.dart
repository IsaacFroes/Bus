import 'dart:convert';

import 'models.dart';

/// The city buses' official timetable: the GTFS from Spain's National Access
/// Point, made compact by tool/build_schedule.py (assets/schedule.json).
///
/// Live arrivals only reach about 30 minutes ahead and leave out buses that
/// aren't tracked yet (often ones about to start their trip), which the
/// stops' own screens still show. Scheduled times fill those gaps.
class BusSchedule {
  BusSchedule._(this._patterns, this._timetables, this._days, this.validFrom, this.validTo);

  factory BusSchedule.parse(String source) {
    final j = jsonDecode(source) as Map<String, dynamic>;
    return BusSchedule._(
      [for (final p in j['patterns'] as List) _Pattern.fromJson(p as Map<String, dynamic>)],
      [
        for (final t in j['timetables'] as List) [for (final x in t as List) x as int],
      ],
      {for (final e in (j['days'] as Map<String, dynamic>).entries) e.key: e.value as int},
      _parseDay('${j['validFrom']}'),
      _parseDay('${j['validTo']}'),
    );
  }

  final List<_Pattern> _patterns;

  /// Per distinct service day: its trips as [pattern, start minute, ...].
  final List<List<int>> _timetables;

  /// "YYYYMMDD" -> index into [_timetables].
  final Map<String, int> _days;

  /// First and last day the timetable covers (each file covers about a month).
  final DateTime validFrom, validTo;

  bool covers(DateTime day) => _days.containsKey(_dayKey(day));

  /// Buses timetabled to call at [stopRef] from [from] to [to], soonest
  /// first; not where a trip ends, since nobody boards there.
  List<Arrival> at(String stopRef, DateTime from, DateTime to) {
    final out = <Arrival>[];
    // The window may run past midnight into the next service day.
    for (var day = DateTime(from.year, from.month, from.day);
        !day.isAfter(to);
        day = DateTime(day.year, day.month, day.day + 1)) {
      final index = _days[_dayKey(day)];
      if (index == null) continue;
      final trips = _timetables[index];
      for (var i = 0; i + 1 < trips.length; i += 2) {
        final pattern = _patterns[trips[i]];
        for (final offset in pattern.offsetsAt[stopRef] ?? const <int>[]) {
          // Wall-clock minutes, so it stays right across a DST change.
          final time = DateTime(day.year, day.month, day.day, 0, trips[i + 1] + offset);
          if (time.isBefore(from) || time.isAfter(to)) continue;
          out.add(Arrival(
            lineRef: pattern.line,
            lineName: '',
            expected: time,
            aimed: time,
            vehicleId: '',
            directionName: pattern.destination,
            scheduled: true,
          ));
        }
      }
    }
    out.sort((a, b) => a.expected.compareTo(b.expected));
    return out;
  }

  static String _dayKey(DateTime d) =>
      '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

  static DateTime _parseDay(String s) =>
      DateTime(int.parse(s.substring(0, 4)), int.parse(s.substring(4, 6)), int.parse(s.substring(6, 8)));
}

/// One trip shape: a line's stops in order and the minutes to each.
class _Pattern {
  _Pattern(this.line, this.destination, this.offsetsAt);

  factory _Pattern.fromJson(Map<String, dynamic> j) {
    final stops = [for (final s in j['s'] as List) '$s'];
    final offsets = [for (final o in j['o'] as List) o as int];
    final at = <String, List<int>>{};
    // Every call but the last; a loop can pass the same stop twice.
    for (var i = 0; i < stops.length - 1; i++) {
      at.putIfAbsent(stops[i], () => []).add(offsets[i]);
    }
    return _Pattern('${j['l']}', '${j['d']}', at);
  }

  final String line;
  final String destination;
  final Map<String, List<int>> offsetsAt;
}

/// How early a bus can run: a scheduled bus further than this from its
/// timetabled time hasn't passed yet, whatever the live buses suggest.
const earlyMargin = Duration(minutes: 10);

/// [live] arrivals plus the [scheduled] buses that aren't among them, keeping
/// at most [perDirection] scheduled ones per line and destination; soonest
/// first.
///
/// A live bus carries its trip's timetabled time ([Arrival.aimed]), which
/// is how a scheduled bus is recognised as already live, or as gone: [seen]
/// are live buses from earlier refreshes, and a scheduled bus timetabled
/// before a live one in the same direction has passed (it would be ahead).
/// Only a bus within [earlyMargin] of its timetabled time ([now] by default
/// the clock) counts as gone; before that it stays, in case the live feed
/// just lost it.
/// A scheduled bus can't overtake a late one ahead of it either, so it
/// inherits the lateness of live buses timetabled before it in the same
/// direction ([Arrival.delay]).
List<Arrival> mergeSchedule(
  List<Arrival> live,
  List<Arrival> scheduled, {
  List<Arrival> seen = const [],
  int perDirection = 2,
  DateTime? now,
}) {
  final cutoff = (now ?? DateTime.now()).add(earlyMargin);
  bool mayHavePassed(Arrival s) => !s.expected.isAfter(cutoff);
  final remaining = [
    for (final s in scheduled)
      if (!(mayHavePassed(s) &&
          live.any((bus) =>
              bus.directionKey == s.directionKey &&
              bus.aimed != null &&
              bus.aimed!.difference(s.expected) > const Duration(minutes: 2))))
        s,
  ];
  void drop(Arrival bus, {required bool gone}) {
    final aimed = bus.aimed;
    if (aimed == null) return;
    final i = remaining.indexWhere((s) =>
        s.lineRef == bus.lineRef && s.expected.difference(aimed).inSeconds.abs() <= 120 && (!gone || mayHavePassed(s)));
    if (i >= 0) remaining.removeAt(i);
  }

  for (final bus in live) {
    drop(bus, gone: false);
  }
  for (final bus in seen) {
    if (!live.any((b) => identical(b, bus))) drop(bus, gone: true);
  }
  final shown = <String, int>{};
  final kept = <Arrival>[];
  for (final s in remaining) {
    if ((shown[s.directionKey] = (shown[s.directionKey] ?? 0) + 1) > perDirection) continue;
    final late = _lateness(live, s);
    kept.add(late == null
        ? s
        : Arrival(
            lineRef: s.lineRef,
            lineName: s.lineName,
            expected: s.expected.add(late),
            aimed: s.aimed,
            vehicleId: s.vehicleId,
            directionName: s.directionName,
            delay: late,
            scheduled: true,
          ));
  }
  return [...live, ...kept]..sort((a, b) => a.expected.compareTo(b.expected));
}

/// How late the live buses timetabled before [s] in its direction run (the
/// most of them), when that's more than a minute.
Duration? _lateness(List<Arrival> live, Arrival s) {
  Duration? most;
  for (final bus in live) {
    final aimed = bus.aimed;
    if (aimed == null || bus.directionKey != s.directionKey || aimed.isAfter(s.expected)) continue;
    final late = bus.expected.difference(aimed);
    if (most == null || late > most) most = late;
  }
  return most != null && most > const Duration(minutes: 1) ? most : null;
}
