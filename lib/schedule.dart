import 'dart:convert';

import 'models.dart';

/// The city buses' official timetable: the GTFS from Spain's National Access
/// Point, made compact by tool/build_schedule.py (assets/schedule.json).
///
/// Live arrivals only reach about 30 minutes ahead and leave out buses that
/// aren't tracked yet (often ones about to start their trip), which the
/// stops' own screens still show. Scheduled times fill those gaps.
class BusSchedule {
  BusSchedule._(this._patterns, this._timetables, this._days, this.validFrom, this.validTo, this._corrections)
      : _fullDay = _fullTimetables(_timetables);

  /// [corrections]: how early or late the buses really run, from
  /// assets/schedule_corrections.json ([ScheduleCorrections]).
  factory BusSchedule.parse(String source, {String? corrections}) {
    final j = jsonDecode(source) as Map<String, dynamic>;
    return BusSchedule._(
      [for (final p in j['patterns'] as List) _Pattern.fromJson(p as Map<String, dynamic>)],
      [
        for (final t in j['timetables'] as List) [for (final x in t as List) x as int],
      ],
      {for (final e in (j['days'] as Map<String, dynamic>).entries) e.key: e.value as int},
      _parseDay('${j['validFrom']}'),
      _parseDay('${j['validTo']}'),
      corrections == null ? null : ScheduleCorrections.parse(corrections),
    );
  }

  final List<_Pattern> _patterns;

  /// Per distinct service day: its trips as [pattern, start minute, ...].
  final List<List<int>> _timetables;

  /// "YYYYMMDD" -> index into [_timetables].
  final Map<String, int> _days;

  /// First and last day the timetable covers (each file covers about a month).
  final DateTime validFrom, validTo;

  final ScheduleCorrections? _corrections;

  /// Which of [_timetables] are a full day's service, like the weekdays
  /// the corrections were measured on: not the shorter Saturday, Sunday,
  /// holiday or Christmas Eve ones.
  final List<bool> _fullDay;

  static List<bool> _fullTimetables(List<List<int>> timetables) {
    final most = timetables.fold(0, (m, t) => t.length > m ? t.length : m);
    return [for (final t in timetables) t.length >= most * 0.9];
  }

  bool covers(DateTime day) => _days.containsKey(_dayKey(day));

  /// Buses timetabled to call at [stopRef] from [from] to [to], soonest
  /// first; not where a trip ends, since nobody boards there.
  ///
  /// [Arrival.aimed] is the timetabled time, which identifies the trip;
  /// [Arrival.expected] is when it usually comes, on weekdays with the
  /// corrections ([ScheduleCorrections]), and the window is of those.
  List<Arrival> at(String stopRef, DateTime from, DateTime to) {
    final out = <Arrival>[];
    // The window may run past midnight into the next service day, and a
    // correction may move a call into it from the day before.
    for (var day = DateTime(from.year, from.month, from.day - 1);
        !day.isAfter(to);
        day = DateTime(day.year, day.month, day.day + 1)) {
      final index = _days[_dayKey(day)];
      if (index == null) continue;
      final corrections = day.weekday <= DateTime.friday && _fullDay[index] ? _corrections : null;
      final trips = _timetables[index];
      for (var i = 0; i + 1 < trips.length; i += 2) {
        final pattern = _patterns[trips[i]];
        for (final offset in pattern.offsetsAt[stopRef] ?? const <int>[]) {
          // Wall-clock minutes, so it stays right across a DST change.
          final minute = trips[i + 1] + offset;
          final time = DateTime(day.year, day.month, day.day, 0, minute);
          final usually = corrections?.minutes(pattern.line, pattern.destination, stopRef, minute) ?? 0;
          final expected = usually == 0 ? time : DateTime(day.year, day.month, day.day, 0, minute + usually);
          if (expected.isBefore(from) || expected.isAfter(to)) continue;
          out.add(Arrival(
            lineRef: pattern.line,
            lineName: '',
            expected: expected,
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

  /// For each line through [stopRef], a stop at most [within] further along
  /// that all its trips from there pass: one stop per line where they can,
  /// else one per destination, else one per trip shape.
  List<StopAhead> ahead(String stopRef, {Duration within = earlyMargin}) {
    final ways = <String, Map<String, List<List<String>>>>{}; // line -> destination -> paths
    for (final p in _patterns) {
      for (var i = 0; i < p.stops.length - 1; i++) {
        if (p.stops[i] != stopRef) continue;
        var j = i + 1;
        while (j + 1 < p.stops.length && p.offsets[j + 1] - p.offsets[i] <= within.inMinutes) {
          j++;
        }
        final paths = ways.putIfAbsent(p.line, () => {}).putIfAbsent(p.destination, () => []);
        final path = p.stops.sublist(i, j + 1);
        if (!paths.any((q) => q.join(' ') == path.join(' '))) paths.add(path);
      }
    }
    final out = <StopAhead>[];
    for (final MapEntry(key: line, value: byDestination) in ways.entries) {
      final shared = _shared(line, [for (final paths in byDestination.values) ...paths]);
      if (shared != null) {
        out.add(shared);
        continue;
      }
      for (final paths in byDestination.values) {
        final perDestination = _shared(line, paths);
        if (perDestination != null) {
          out.add(perDestination);
        } else {
          out.addAll([for (final path in paths) StopAhead(line, path.last, [path])]);
        }
      }
    }
    return out;
  }

  /// The furthest stop on the first of [paths] that all of them reach.
  static StopAhead? _shared(String line, List<List<String>> paths) {
    final first = paths.first;
    for (var k = first.length - 1; k > 0; k--) {
      final stop = first[k];
      if (paths.every((p) => p.indexOf(stop) > 0)) {
        return StopAhead(line, stop, [for (final p in paths) p.sublist(0, p.indexOf(stop) + 1)]);
      }
    }
    return null;
  }

  /// When [lineRef]'s trip timetabled at [laterStop] at [laterTime] is
  /// timetabled at [stopRef], which it calls at before; null if no trip
  /// does both.
  DateTime? earlierCall(String lineRef, String stopRef, String laterStop, DateTime laterTime) {
    final today = DateTime(laterTime.year, laterTime.month, laterTime.day);
    // A trip started the service day before may run past midnight.
    for (final day in [today, DateTime(today.year, today.month, today.day - 1)]) {
      final index = _days[_dayKey(day)];
      if (index == null) continue;
      final trips = _timetables[index];
      for (var i = 0; i + 1 < trips.length; i += 2) {
        final p = _patterns[trips[i]];
        if (p.line != lineRef) continue;
        DateTime time(int k) => DateTime(day.year, day.month, day.day, 0, trips[i + 1] + p.offsets[k]);
        for (var j = 1; j < p.stops.length; j++) {
          if (p.stops[j] != laterStop || time(j).difference(laterTime).inSeconds.abs() > 60) continue;
          for (var k = j - 1; k >= 0; k--) {
            if (p.stops[k] == stopRef) return time(k);
          }
        }
      }
    }
    return null;
  }

  static String _dayKey(DateTime d) =>
      '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

  static DateTime _parseDay(String s) =>
      DateTime(int.parse(s.substring(0, 4)), int.parse(s.substring(4, 6)), int.parse(s.substring(6, 8)));
}

/// One trip shape: a line's stops in order and the minutes to each.
class _Pattern {
  _Pattern(this.line, this.destination, this.stops, this.offsets, this.offsetsAt);

  factory _Pattern.fromJson(Map<String, dynamic> j) {
    final stops = [for (final s in j['s'] as List) '$s'];
    final offsets = [for (final o in j['o'] as List) o as int];
    final at = <String, List<int>>{};
    // Every call but the last; a loop can pass the same stop twice.
    for (var i = 0; i < stops.length - 1; i++) {
      at.putIfAbsent(stops[i], () => []).add(offsets[i]);
    }
    return _Pattern('${j['l']}', '${j['d']}', stops, offsets, at);
  }

  final String line;
  final String destination;

  /// The stops in travel order, and the minutes from the start to each.
  final List<String> stops;
  final List<int> offsets;
  final Map<String, List<int>> offsetsAt;
}

/// How early or late the city buses really run against the timetable, per
/// line, destination, stop and hour: measured from their positions on
/// weekdays by tool/build_corrections.py (assets/schedule_corrections.json).
/// Line 10, for one, passes Pº. San Vicente 101 some 7 minutes before its
/// timetabled time in the morning.
class ScheduleCorrections {
  ScheduleCorrections._(this._byStop);

  factory ScheduleCorrections.parse(String source) {
    final j = jsonDecode(source) as Map<String, dynamic>;
    final byStop = <String, (int, List<int?>)>{};
    for (final MapEntry(key: line, value: destinations) in (j['lines'] as Map<String, dynamic>).entries) {
      for (final MapEntry(key: destination, value: stops) in (destinations as Map<String, dynamic>).entries) {
        for (final MapEntry(key: stop, value: hours) in (stops as Map<String, dynamic>).entries) {
          final list = hours as List;
          byStop['$line|$destination|$stop'] = (list.first as int, [for (final m in list.skip(1)) m as int?]);
        }
      }
    }
    return ScheduleCorrections._(byStop);
  }

  /// "line|destination|stop" -> (first hour, minutes per hour from it; null
  /// where not known).
  final Map<String, (int, List<int?>)> _byStop;

  /// Minutes to add to [line]'s timetabled time at [stop], [minute] minutes
  /// past the service day's midnight: negative when it usually comes early.
  /// Each hour's value holds at its middle, with straight lines between
  /// them, and the first or last one before or after them all.
  int minutes(String line, String destination, String stop, int minute) {
    final entry = _byStop['$line|$destination|$stop'];
    if (entry == null) return 0;
    final (first, values) = entry;
    final known = [
      for (var i = 0; i < values.length; i++)
        if (values[i] != null) (first + i, values[i]!),
    ];
    if (known.isEmpty) return 0;
    final x = minute / 60 - 0.5;
    if (x <= known.first.$1) return known.first.$2;
    if (x >= known.last.$1) return known.last.$2;
    final hi = known.indexWhere((k) => k.$1 >= x);
    final (h1, m1) = known[hi - 1];
    final (h2, m2) = known[hi];
    if (h2 - h1 > 2) return x - h1 <= h2 - x ? m1 : m2;
    return (m1 + (m2 - m1) * (x - h1) / (h2 - h1)).round();
  }
}

/// A stop further along the routes through another one: the place to see
/// which of a line's buses have already gone past that one.
class StopAhead {
  const StopAhead(this.lineRef, this.stopRef, this.paths);

  final String lineRef;
  final String stopRef;

  /// The stops from the first stop to [stopRef], one list per way the line's
  /// trips go between them.
  final List<List<String>> paths;
}

/// How early a bus can run: a scheduled bus further than this from its
/// timetabled time hasn't passed yet unless it was seen to.
const earlyMargin = Duration(minutes: 10);

/// [live] arrivals plus the [scheduled] buses that aren't among them, keeping
/// at most [perDirection] scheduled ones per line and destination; soonest
/// first.
///
/// A live bus carries its trip's timetabled time ([Arrival.aimed]), which
/// is how a scheduled bus is recognised as already live, or as gone:
/// [passed] are trips seen going past the stop, early or not. A scheduled
/// bus timetabled before a live one in the same direction has most likely
/// gone too (it would be ahead), but only once it's within [earlyMargin] of
/// its time ([now] by default the clock); before that it stays, in case the
/// live feed just doesn't track it.
/// A scheduled bus can't overtake a late one ahead of it either, so it
/// inherits the lateness of live buses timetabled before it in the same
/// direction ([Arrival.delay]).
///
/// Trips are told apart by their timetabled times ([Arrival.aimed]); a
/// scheduled bus's [Arrival.expected] is when it usually comes
/// ([ScheduleCorrections]).
List<Arrival> mergeSchedule(
  List<Arrival> live,
  List<Arrival> scheduled, {
  List<Arrival> passed = const [],
  int perDirection = 2,
  DateTime? now,
}) {
  final cutoff = (now ?? DateTime.now()).add(earlyMargin);
  final remaining = [
    for (final s in scheduled)
      if (s.expected.isAfter(cutoff) ||
          !live.any((bus) =>
              bus.directionKey == s.directionKey &&
              bus.aimed != null &&
              bus.aimed!.difference(s.aimed ?? s.expected) > const Duration(minutes: 2)))
        s,
  ];
  // A trip still live can be among [passed] too, when it's at the stop.
  for (final bus in [...live, ...passed.where((p) => !live.any((b) => identical(b, p)))]) {
    final aimed = bus.aimed;
    if (aimed == null) continue;
    final i = remaining.indexWhere(
        (s) => s.lineRef == bus.lineRef && (s.aimed ?? s.expected).difference(aimed).inSeconds.abs() <= 120);
    if (i >= 0) remaining.removeAt(i);
  }
  final shown = <String, int>{};
  final kept = <Arrival>[];
  for (final s in remaining) {
    if ((shown[s.directionKey] = (shown[s.directionKey] ?? 0) + 1) > perDirection) continue;
    final late = _lateness(live, s, scheduled);
    final expected = late == null ? s.expected : s.expected.add(late);
    kept.add(late == null
        ? s
        : Arrival(
            lineRef: s.lineRef,
            lineName: s.lineName,
            expected: expected,
            aimed: s.aimed,
            vehicleId: s.vehicleId,
            directionName: s.directionName,
            // Against the timetable, like a live bus's.
            delay: expected.difference(s.aimed ?? s.expected),
            scheduled: true,
          ));
  }
  return [...live, ...kept]..sort((a, b) => a.expected.compareTo(b.expected));
}

/// How late the live buses timetabled before [s] in its direction run (the
/// most of them), when that's more than a minute: against when they usually
/// come, their trip's time among [scheduled], or else the timetabled one.
Duration? _lateness(List<Arrival> live, Arrival s, List<Arrival> scheduled) {
  Duration? most;
  for (final bus in live) {
    final aimed = bus.aimed;
    if (aimed == null || bus.directionKey != s.directionKey || aimed.isAfter(s.aimed ?? s.expected)) continue;
    var usually = aimed;
    for (final trip in scheduled) {
      if (trip.lineRef == bus.lineRef && trip.aimed != null && trip.aimed!.difference(aimed).inSeconds.abs() <= 120) {
        usually = trip.expected;
        break;
      }
    }
    final late = bus.expected.difference(usually);
    if (most == null || late > most) most = late;
  }
  return most != null && most > const Duration(minutes: 1) ? most : null;
}
