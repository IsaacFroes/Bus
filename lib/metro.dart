import 'dart:convert';
import 'dart:ui' show Color;

import 'package:latlong2/latlong.dart';

import 'l10n/app_localizations.dart';

/// Metropolitan (Avanza) lines: published timetables, not live data.
///
/// Built by tool/build_metro.py into assets/metro.json. Timetables only list
/// departures from each end of the line, never per-stop times.

/// Which timetable column applies on a given day.
enum ServiceDay {
  weekday,
  weekdaySchool,
  weekdayNoSchool,
  saturday,
  sunday;

  /// For people, in the app's language.
  String label(AppLocalizations t) => switch (this) {
        weekday => t.serviceWeekdays,
        weekdaySchool => t.serviceSchoolDays,
        weekdayNoSchool => t.serviceNoSchool,
        saturday => t.serviceSaturdays,
        sunday => t.serviceSundays,
      };

  static ServiceDay? fromKey(String key) => switch (key) {
        'weekday' => weekday,
        'weekday_school' => weekdaySchool,
        'weekday_noschool' => weekdayNoSchool,
        'saturday' => saturday,
        'sunday' => sunday,
        _ => null,
      };
}

/// Public holidays and school terms in Salamanca, approximately.
///
/// Covers national and Castilla y León holidays plus Salamanca city's two
/// local ones, not the local holidays of each town, nor holidays moved from
/// a Sunday to the Monday. The school calendar follows the usual Castilla y
/// León pattern (mid-September to late June, minus Christmas, Carnival and
/// Easter). The UI lets the user pick another timetable when this is wrong.
class ServiceCalendar {
  const ServiceCalendar();

  static DateTime _easter(int year) {
    final a = year % 19, b = year ~/ 100, c = year % 100;
    final d = b ~/ 4, e = b % 4, f = (b + 8) ~/ 25, g = (b - f + 1) ~/ 3;
    final h = (19 * a + b - d - g + 15) % 30;
    final i = c ~/ 4, k = c % 4;
    final l = (32 + 2 * e + 2 * i - h - k) % 7;
    final m = (a + 11 * h + 22 * l) ~/ 451;
    final month = (h + l - 7 * m + 114) ~/ 31;
    final day = (h + l - 7 * m + 114) % 31 + 1;
    return DateTime(year, month, day);
  }

  static bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  bool isHoliday(DateTime day) {
    const fixed = [
      (1, 1), (1, 6), (4, 23), (5, 1), (6, 12), (8, 15), (9, 8), (10, 12), (11, 1), (12, 6), (12, 8), (12, 25),
    ];
    if (fixed.any((f) => f.$1 == day.month && f.$2 == day.day)) return true;
    final easter = _easter(day.year);
    return _sameDay(day, easter.subtract(const Duration(days: 3))) || // Holy Thursday
        _sameDay(day, easter.subtract(const Duration(days: 2))); // Good Friday
  }

  bool isSchoolDay(DateTime day) {
    if (day.weekday > DateTime.friday || isHoliday(day)) return false;
    final md = day.month * 100 + day.day;
    if (md > 623 && md < 910) return false; // summer
    if (md >= 1223 || md <= 107) return false; // Christmas
    final easter = _easter(day.year);
    final d = DateTime(day.year, day.month, day.day);
    if (!d.isBefore(easter.subtract(const Duration(days: 6))) && !d.isAfter(easter.add(const Duration(days: 1)))) {
      return false; // Holy Week through Easter Monday
    }
    final carnival = easter.subtract(const Duration(days: 48));
    if (_sameDay(d, carnival) || _sameDay(d, carnival.add(const Duration(days: 1)))) return false;
    return true;
  }

  /// The timetable column for [day], among the [available] ones.
  ServiceDay? serviceDay(DateTime day, Iterable<ServiceDay> available) {
    final set = available.toSet();
    ServiceDay? pick(ServiceDay d) => set.contains(d) ? d : null;
    if (day.weekday == DateTime.sunday || isHoliday(day)) return pick(ServiceDay.sunday);
    if (day.weekday == DateTime.saturday) return pick(ServiceDay.saturday);
    if (set.contains(ServiceDay.weekdaySchool) || set.contains(ServiceDay.weekdayNoSchool)) {
      return pick(isSchoolDay(day) ? ServiceDay.weekdaySchool : ServiceDay.weekdayNoSchool);
    }
    return pick(ServiceDay.weekday);
  }
}

class MetroMarker {
  const MetroMarker({required this.text, this.schoolOnly = false, this.days, this.august = false});

  final String text;

  /// Runs on school days only.
  final bool schoolOnly;

  /// ISO weekdays (1 = Monday) of the service day it runs on, if restricted.
  final Set<int>? days;

  /// In August, only departures with this marker run.
  final bool august;

  factory MetroMarker.fromJson(Map<String, dynamic> j) => MetroMarker(
        text: '${j['text'] ?? ''}',
        schoolOnly: j['only'] == 'school',
        days: (j['days'] as List?)?.map((e) => e as int).toSet(),
        august: j['august'] == true,
      );
}

class MetroDeparture {
  const MetroDeparture(this.minutes, this.markers);

  /// Minutes after midnight at the start of the service day; values of 1440
  /// and more are after midnight, on the night after that day.
  final int minutes;

  /// Marker keys, e.g. "r*".
  final String markers;

  String get clock {
    final m = minutes % 1440;
    return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  }

  bool get afterMidnight => minutes >= 1440;

  /// Parses "07:35", "24:05" or "00:30n". Times before 04:00 count as after
  /// midnight, since no service starts that early.
  static MetroDeparture parse(String token) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})(.*)$').firstMatch(token)!;
    var minutes = int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!);
    if (minutes < 4 * 60) minutes += 1440;
    return MetroDeparture(minutes, m.group(3)!);
  }
}

class MetroStop {
  const MetroStop({required this.name, this.position, this.note, this.cityRef, this.etaMinutes});

  final String name;

  /// Null when the stop couldn't be located on OpenStreetMap.
  final LatLng? position;
  final String? note;

  /// City (Salamanca de Transportes) stop at the same place, for live times.
  final String? cityRef;

  /// Estimated minutes after the timetabled departure that the bus gets here,
  /// from the distance along the route at an average speed. Negative for
  /// stops before the one the timetable refers to.
  final double? etaMinutes;

  Duration get eta => Duration(seconds: ((etaMinutes ?? 0) * 60).round());

  factory MetroStop.fromJson(Map<String, dynamic> j) => MetroStop(
        name: '${j['name']}',
        position: j['lat'] == null ? null : LatLng((j['lat'] as num).toDouble(), (j['lon'] as num).toDouble()),
        note: j['note'] as String?,
        cityRef: j['cityRef'] as String?,
        etaMinutes: (j['etaMin'] as num?)?.toDouble(),
      );
}

/// A departure on a particular date.
class ScheduledDeparture {
  const ScheduledDeparture(this.time, this.departure);

  final DateTime time;
  final MetroDeparture departure;
}

class MetroDirection {
  const MetroDirection({
    required this.from,
    required this.to,
    required this.stops,
    required this.path,
    required this.markers,
    required this.notes,
    required this.timetable,
  });

  final String from;
  final String to;
  final List<MetroStop> stops;
  final List<LatLng> path;
  final Map<String, MetroMarker> markers;
  final List<String> notes;
  final Map<ServiceDay, List<MetroDeparture>> timetable;

  factory MetroDirection.fromJson(Map<String, dynamic> j) => MetroDirection(
        from: '${j['from']}',
        to: '${j['to']}',
        stops: [for (final s in j['stops'] as List) MetroStop.fromJson(s)],
        path: [for (final p in j['path'] as List) LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble())],
        markers: {
          for (final e in ((j['markers'] as Map?) ?? const {}).entries)
            e.key as String: MetroMarker.fromJson(e.value as Map<String, dynamic>),
        },
        notes: [for (final n in (j['notes'] as List?) ?? const []) '$n'],
        timetable: {
          for (final e in (j['departures'] as Map).entries)
            ?ServiceDay.fromKey(e.key as String): [
              for (final t in '${e.value}'.split(RegExp(r'\s+')))
                if (t.isNotEmpty) MetroDeparture.parse(t),
            ],
        },
      );

  /// Departures actually running on the service day [day], with the marker
  /// rules applied (school-only, specific nights, August service).
  List<MetroDeparture> runningOn(DateTime day, {ServiceCalendar calendar = const ServiceCalendar()}) {
    final column = calendar.serviceDay(day, timetable.keys);
    if (column == null) return const [];
    final school = calendar.isSchoolDay(day);
    final augustKeys = [for (final e in markers.entries) if (e.value.august) e.key];
    return timetable[column]!.where((d) {
      if (day.month == DateTime.august && augustKeys.isNotEmpty) {
        return augustKeys.any(d.markers.contains);
      }
      for (final key in d.markers.split('')) {
        final m = markers[key];
        if (m == null) continue;
        if (m.schoolOnly && !school) return false;
        if (m.days != null && !m.days!.contains(day.weekday)) return false;
      }
      return true;
    }).toList();
  }

  /// The next [count] departures from now, including after-midnight ones of
  /// the previous service day. With [at], times are the estimated arrivals
  /// at that stop instead of the timetabled departures.
  List<ScheduledDeparture> upcoming(DateTime now, {int count = 4, MetroStop? at}) {
    final offset = at?.eta ?? Duration.zero;
    final today = DateTime(now.year, now.month, now.day);
    final result = <ScheduledDeparture>[];
    for (var dayOffset = -1; dayOffset <= 7 && result.length < count; dayOffset++) {
      final day = DateTime(today.year, today.month, today.day + dayOffset);
      for (final d in runningOn(day)) {
        final time = DateTime(day.year, day.month, day.day, 0, d.minutes).add(offset);
        if (!time.isBefore(now)) result.add(ScheduledDeparture(time, d));
        if (result.length >= count) break;
      }
    }
    return result;
  }
}

class MetroLine {
  const MetroLine({
    required this.id,
    required this.ref,
    required this.name,
    required this.color,
    required this.operator,
    required this.source,
    required this.published,
    required this.notes,
    required this.directions,
  });

  final String id;
  final String ref;
  final String name;
  final Color color;
  final String operator;
  final String source;

  /// When the operator published the timetable this data was taken from.
  final DateTime? published;
  final List<String> notes;
  final List<MetroDirection> directions;

  factory MetroLine.fromJson(Map<String, dynamic> j) => MetroLine(
        id: '${j['id']}',
        ref: '${j['ref']}',
        name: '${j['name']}',
        color: Color(int.parse('FF${'${j['color']}'.substring(1)}', radix: 16)),
        operator: '${j['operator']}',
        source: '${j['source']}',
        published: DateTime.tryParse('${j['published']}'),
        notes: [for (final n in (j['notes'] as List?) ?? const []) '$n'],
        directions: [for (final d in j['directions'] as List) MetroDirection.fromJson(d)],
      );

  static List<MetroLine> parseAll(String json) =>
      [for (final l in (jsonDecode(json) as Map)['lines'] as List) MetroLine.fromJson(l)];
}

/// A located metropolitan stop and the line directions serving it.
class MetroStopPlace {
  MetroStopPlace(this.name, this.position);

  final String name;
  final LatLng position;
  /// Each line direction serving the place, with its stop there.
  final List<(MetroLine, MetroDirection, MetroStop)> served = [];

  /// Groups located stops across lines; stops within 40 m with the same
  /// name are the same place.
  static List<MetroStopPlace> index(List<MetroLine> lines) {
    const distance = Distance();
    final places = <MetroStopPlace>[];
    for (final line in lines) {
      for (final dir in line.directions) {
        for (final s in dir.stops) {
          final pos = s.position;
          if (pos == null) continue;
          final place = places.firstWhere(
            (p) => p.name == s.name && distance(p.position, pos) < 40,
            orElse: () {
              final p = MetroStopPlace(s.name, pos);
              places.add(p);
              return p;
            },
          );
          if (!place.served.any((e) => e.$2 == dir)) place.served.add((line, dir, s));
        }
      }
    }
    return places;
  }
}
