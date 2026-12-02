import 'package:latlong2/latlong.dart';

import 'format.dart';

double _toDouble(Object? v) => v is num ? v.toDouble() : double.parse('$v');

/// Orders line refs numerically ("2" before "10").
int compareLineRefs(String a, String b) {
  final ia = int.tryParse(a), ib = int.tryParse(b);
  if (ia != null && ib != null) return ia.compareTo(ib);
  return a.compareTo(b);
}

/// Unique line refs, numerically sorted.
List<String> sortLineRefs(Iterable<String> refs) =>
    refs.toSet().toList()..sort(compareLineRefs);

enum LineKind { day, night, special }

class BusLine {
  const BusLine({required this.ref, required this.name});

  final String ref;
  final String name;

  LineKind get kind {
    final n = int.tryParse(ref) ?? 0;
    if (n == 91 || n == 92) return LineKind.night;
    if (n >= 93) return LineKind.special;
    return LineKind.day;
  }

  factory BusLine.fromJson(Map<String, dynamic> j) =>
      BusLine(ref: '${j['lineRef']}', name: '${j['lineName'] ?? ''}');

  Map<String, dynamic> toJson() => {'lineRef': ref, 'lineName': name};
}

class BusStop {
  const BusStop({
    required this.ref,
    required this.name,
    required this.position,
    required this.lines,
  });

  final String ref;
  final String name;
  final LatLng position;

  /// Unique line refs serving this stop, numerically sorted.
  final List<String> lines;

  /// [lines] without special services (fairs, events), which rarely run.
  List<String> get regularLines => lines.where((l) => (int.tryParse(l) ?? 999) < 93).toList();

  factory BusStop.fromJson(Map<String, dynamic> j) => BusStop(
        ref: '${j['stopRef']}',
        name: '${j['stopName'] ?? ''}',
        position: LatLng(_toDouble(j['latitude']), _toDouble(j['longitude'])),
        lines: sortLineRefs(
            ((j['lineRefs'] as List?) ?? const []).map((e) => '$e')),
      );

  Map<String, dynamic> toJson() => {
        'stopRef': ref,
        'stopName': name,
        'latitude': position.latitude,
        'longitude': position.longitude,
        'lineRefs': lines,
      };
}

class Arrival {
  const Arrival({
    required this.lineRef,
    required this.lineName,
    required this.expected,
    required this.vehicleId,
    required this.directionName,
    this.distanceMeters,
    this.delay,
    this.vehiclePosition,
    this.bearing,
    this.aimed,
    this.scheduled = false,
    this.passed = false,
  });

  final String lineRef;
  final String lineName;
  final DateTime expected;
  final String vehicleId;

  /// Raw direction, e.g. "Cementerio (295) > Puente Ladrillo (309)".
  final String directionName;
  final int? distanceMeters;

  /// Positive when the bus runs late, negative when early.
  final Duration? delay;
  final LatLng? vehiclePosition;

  /// The bus's heading in degrees clockwise from north.
  final double? bearing;

  /// The trip's timetabled time at the stop; it identifies the trip in the
  /// official timetable (see BusSchedule).
  final DateTime? aimed;

  /// From the timetable, not a tracked bus: no position, distance or delay.
  final bool scheduled;

  /// Already gone by the stop, lately; [expected] is about when.
  final bool passed;

  /// This trip as one that went by the stop at [at].
  Arrival wentBy(DateTime at) => Arrival(
        lineRef: lineRef,
        lineName: lineName,
        expected: at,
        vehicleId: '',
        directionName: directionName,
        aimed: aimed,
        passed: true,
      );

  /// Same line and destination, whatever the spelling ("Gran Via", "Gran Vía").
  String get directionKey => '$lineRef|${foldText(destination).replaceAll(RegExp(r'[^a-z0-9]'), '')}';

  /// Final destination of the trip, without the stop number.
  String get destination {
    final last = directionName.split('>').last.trim();
    final clean = last.replaceAll(RegExp(r'\s*\(\d+\)\s*$'), '');
    return clean.isEmpty ? lineName : clean;
  }

  static Arrival? tryParse(Map<String, dynamic> j) {
    final expected = DateTime.tryParse('${j['expectedArrival']}');
    if (expected == null) return null;
    final lat = double.tryParse('${j['latitude']}');
    final lon = double.tryParse('${j['longitude']}');
    return Arrival(
      lineRef: '${j['lineCode']}',
      lineName: '${j['lineName'] ?? ''}',
      expected: expected.toLocal(),
      vehicleId: '${j['vehicleId'] ?? ''}',
      directionName: '${j['directionName'] ?? ''}',
      distanceMeters: _parseDistance(j['distance']),
      delay: _parseIsoDuration(j['delay']),
      vehiclePosition:
          (lat != null && lon != null && (lat != 0 || lon != 0)) ? LatLng(lat, lon) : null,
      bearing: double.tryParse('${j['bearing']}'),
      aimed: DateTime.tryParse('${j['aimedArrival']}')?.toLocal(),
    );
  }

  /// Metres from "1033" (the API since late 2026), "1367 m" or "1,4 km";
  /// negative ("-11") just after the bus has gone past the stop.
  static int? _parseDistance(Object? v) {
    final m = RegExp(r'^\s*(-?[\d.,]+)\s*(km|m)?\s*$', caseSensitive: false)
        .firstMatch('${v ?? ''}');
    if (m == null) return null;
    final value = double.tryParse(m.group(1)!.replaceAll(',', '.'));
    if (value == null) return null;
    return (m.group(2)?.toLowerCase() == 'km' ? value * 1000 : value).round();
  }

  /// Parses ISO-8601 durations such as "PT3M", "-PT2M" or "PT1M30S".
  static Duration? _parseIsoDuration(Object? v) {
    final m = RegExp(r'^(-)?P(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)(?:\.\d+)?S)?)?$')
        .firstMatch('${v ?? ''}'.trim());
    if (m == null) return null;
    final d = Duration(
      hours: int.tryParse(m.group(2) ?? '') ?? 0,
      minutes: int.tryParse(m.group(3) ?? '') ?? 0,
      seconds: int.tryParse(m.group(4) ?? '') ?? 0,
    );
    return m.group(1) != null ? -d : d;
  }
}

class Vehicle {
  const Vehicle({required this.id, required this.lineRef, required this.position, this.bearing, this.speed});

  final String id;
  final String lineRef;
  final LatLng position;

  /// Heading in degrees clockwise from north.
  final double? bearing;

  /// Current speed in metres per second.
  final double? speed;

  static Vehicle? tryParse(Map<String, dynamic> j) {
    final lat = double.tryParse('${j['latitude']}');
    final lon = double.tryParse('${j['longitude']}');
    if (lat == null || lon == null) return null;
    return Vehicle(
      id: '${j['vehicleId']}',
      lineRef: '${j['lineCode']}',
      position: LatLng(lat, lon),
      bearing: double.tryParse('${j['bearing']}'),
      speed: double.tryParse('${j['speed']}'),
    );
  }
}

class RouteStop {
  const RouteStop({required this.ref, required this.name, required this.position});

  final String ref;
  final String name;
  final LatLng position;
}

/// One direction of a city line: its stops in travel order.
///
/// Built by tool/build_city_directions.py, because the operator's route
/// files mix both directions' stops together.
class CityDirection {
  const CityDirection({required this.lineRef, required this.name, required this.stops});

  final String lineRef;

  /// "Puente Ladrillo → Vistahermosa"; night lines have a route name instead.
  final String name;
  final List<String> stops;

  /// Where buses in this direction are heading ("Vistahermosa"); for night
  /// routes, the route ("Ruta norte").
  String get destination {
    if (name.contains(' → ')) return name.split(' → ').last;
    return RegExp(r'\(([^)]+)\)').firstMatch(name)?.group(1) ?? name;
  }

  static Map<String, List<CityDirection>> parseAll(Map<String, dynamic> json) => {
        for (final e in (json['lines'] as Map<String, dynamic>).entries)
          e.key: [
            for (final d in e.value as List)
              CityDirection(lineRef: e.key, name: '${d['name']}', stops: [for (final s in d['stops'] as List) '$s']),
          ],
      };
}

class LineRoute {
  const LineRoute({required this.lineRef, required this.path, required this.stops});

  final String lineRef;

  /// Route geometry; empty when the operator publishes no shape for the line.
  final List<LatLng> path;

  /// Stops in travel order (or unordered when [path] is empty).
  final List<RouteStop> stops;

  factory LineRoute.fromJson(String lineRef, Map<String, dynamic> j) {
    final coords = (j['geometry']?['coordinates'] as List?) ?? const [];
    return LineRoute(
      lineRef: lineRef,
      path: [
        for (final c in coords)
          if (c is List && c.length >= 2) LatLng(_toDouble(c[1]), _toDouble(c[0])),
      ],
      stops: [
        for (final s in (j['stops'] as List?) ?? const [])
          RouteStop(
            ref: '${s['stopRef']}',
            name: '${s['stopName'] ?? ''}',
            position: LatLng(_toDouble(s['latitude']), _toDouble(s['longitude'])),
          ),
      ],
    );
  }
}
