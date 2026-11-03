import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import 'models.dart';

/// Estimates where each bus is between live position updates, so maps can
/// show them moving instead of jumping every few seconds.
///
/// Each new GPS fix gives a speed estimate (the speed the feed reports,
/// mixed with the distance travelled since the previous fix, measured along
/// the line's route when known). Between fixes
/// the bus is moved forward along its route at that speed, for no longer
/// than updates usually take, and never past its next stop, where it
/// probably waits. When a new fix arrives the bus eases into it instead of
/// jumping.
class BusTracker {
  BusTracker({LineRoute? Function(String lineRef)? routeOf}) : _routeOf = routeOf ?? ((_) => null);

  /// The line's route if it's already loaded (may start loading it).
  final LineRoute? Function(String lineRef) _routeOf;

  final Map<String, _Track> _tracks = {};
  final Map<LineRoute, _RouteGeometry> _geometries = Map.identity();

  /// Moves shorter than this are GPS noise, not a new fix.
  static const _minMove = 8.0;

  /// Faster than any city bus (55 km/h); estimates are clamped to it.
  static const _maxSpeed = 15.0;

  /// A fix this far from the route means the bus is off it (a detour).
  static const _maxSnap = 45.0;

  /// How long a bus eases into a new fix.
  static const blendTime = Duration(milliseconds: 1200);

  /// Records live positions observed at [now].
  void observe(Iterable<Vehicle> vehicles, DateTime now) {
    for (final v in vehicles) {
      _observe(v, now);
    }
    _tracks.removeWhere((_, t) => now.difference(t.lastSeen) > const Duration(minutes: 5));
  }

  void _observe(Vehicle v, DateTime now) {
    final p = _Plane.project(v.position);
    final route = _routeOf(v.lineRef);
    final geometry = route == null || route.path.length < 2 ? null : _geometry(route);
    final track = _tracks[v.id];
    if (track == null || track.lineRef != v.lineRef) {
      _tracks[v.id] = _Track(v.lineRef, p, now, v.bearing)
        ..reported = v.speed
        ..speed = v.speed?.clamp(0.0, _maxSpeed)
        ..geometry = geometry
        ..at = geometry?.snap(p, v.bearing);
      return;
    }
    track
      ..lastSeen = now
      ..bearing = v.bearing ?? track.bearing;
    if ((p - track.fix).distance < _minMove) {
      // Same place again: not updated yet, or the bus is waiting. A new
      // speed means a fresh report (e.g. 0 at a stop): start again from here.
      if (v.speed != null && v.speed != track.reported) {
        track
          ..blendFrom = _estimate(track, now).point
          ..blendStart = now
          ..fixTime = now
          ..speed = v.speed!.clamp(0.0, _maxSpeed);
      }
      track.reported = v.speed ?? track.reported;
      if (track.geometry == null && geometry != null) {
        track
          ..geometry = geometry
          ..at = geometry.snap(p, track.heading);
      }
      return;
    }
    track.reported = v.speed ?? track.reported;

    final shown = _estimate(track, now);
    final dt = now.difference(track.fixTime).inMilliseconds / 1000;
    final direction = (p - track.fix) / (p - track.fix).distance;
    final at = geometry?.snap(p, v.bearing ?? _Vec.headingOf(direction));
    // Along the route when that's plausible (it bends), else straight.
    final straight = (p - track.fix).distance;
    final along = at != null && track.at != null && identical(geometry, track.geometry)
        ? (at.s - track.at!.s).abs()
        : null;
    final travelled = along != null && along >= 0.9 * straight && along <= 1.5 * straight + 20 ? along : straight;

    // Too long since the last fix to say anything about speed.
    final measured = dt >= 2 && dt <= 120 ? (travelled / dt).clamp(0.0, _maxSpeed) : null;
    if (measured != null) track.interval = track.interval == null ? dt : 0.7 * track.interval! + 0.3 * dt;
    final reported = v.speed?.clamp(0.0, _maxSpeed);
    // The reported speed is the bus's speed right now; the measured one
    // averages in time spent at stops and lights since the last fix.
    track.speed = switch ((reported, measured)) {
      (final r?, final m?) => 0.6 * r + 0.4 * m,
      (final r?, null) => r,
      (null, final m?) => track.speed == null ? m : 0.5 * track.speed! + 0.5 * m,
      (null, null) => null,
    };
    track
      ..direction = direction
      ..fix = p
      ..fixTime = now
      ..geometry = geometry
      ..at = at
      // Ease from where the bus was shown, unless that was far off.
      ..blendFrom = (shown.point - p).distance < 250 ? shown.point : null
      ..blendStart = now;
  }

  /// Where bus [id] should be drawn at [now], with its heading in degrees
  /// clockwise from north; null when it hasn't been seen.
  ({LatLng position, double? bearing})? positionAt(String id, DateTime now) {
    final track = _tracks[id];
    if (track == null) return null;
    var (:point, :bearing) = _estimate(track, now);
    final from = track.blendFrom;
    if (from != null) {
      final t = now.difference(track.blendStart).inMilliseconds / blendTime.inMilliseconds;
      if (t >= 1) {
        track.blendFrom = null;
      } else {
        final eased = 1 - math.pow(1 - t.clamp(0.0, 1.0), 3);
        point = from + (point - from) * eased.toDouble();
      }
    }
    return (position: _Plane.unproject(point), bearing: bearing);
  }

  /// Whether bus [id] is drawn somewhere else at [now] than a moment before.
  bool isMoving(String id, DateTime now) {
    final track = _tracks[id];
    if (track == null) return false;
    if (track.blendFrom != null) return true;
    final speed = track.speed ?? 0;
    return speed > 0.2 && now.difference(track.fixTime).inMilliseconds / 1000 < _horizon(track);
  }

  /// Seconds after a fix that the bus keeps being moved forward: about as
  /// long as updates take to arrive, so it doesn't run ahead much if it
  /// actually stopped.
  /// Live updates come every 5 to 30 seconds, depending on the bus.
  double _horizon(_Track track) => (1.2 * (track.interval ?? 15)).clamp(8.0, 36.0);

  /// Position from the last fix, speed and route, without easing.
  ({_Vec point, double? bearing}) _estimate(_Track track, DateTime now) {
    final speed = track.speed ?? 0;
    final elapsed = (now.difference(track.fixTime).inMilliseconds / 1000).clamp(0.0, _horizon(track));
    final ahead = speed * elapsed;
    final geometry = track.geometry, at = track.at;
    if (geometry != null && at != null) {
      final stop = geometry.nextStop(at);
      final s = at.forward ? math.min(at.s + ahead, stop) : math.max(at.s - ahead, stop);
      final (point, heading) = geometry.pointAt(s);
      return (point: point, bearing: at.forward ? heading : (heading + 180) % 360);
    }
    // Off the route (or none known): straight on.
    final heading = track.heading;
    final direction = heading == null ? _Vec.zero : _Vec.ofHeading(heading);
    return (point: track.fix + direction * ahead, bearing: heading);
  }

  _RouteGeometry _geometry(LineRoute route) {
    if (_geometries.length > 40) _geometries.clear();
    return _geometries[route] ??= _RouteGeometry(route);
  }
}

class _Track {
  _Track(this.lineRef, this.fix, this.fixTime, this.bearing)
      : lastSeen = fixTime,
        blendStart = fixTime;

  final String lineRef;

  /// Last distinct GPS fix (metres on [_Plane]) and when it was first seen.
  _Vec fix;
  DateTime fixTime;
  DateTime lastSeen;
  double? bearing;

  /// Route the fix was matched to, and where on it the fix is.
  _RouteGeometry? geometry;
  _OnRoute? at;

  /// Estimated metres per second; null while unknown.
  double? speed;

  /// Speed the feed last reported.
  double? reported;

  /// Typical seconds between fixes for this bus.
  double? interval;

  /// Unit vector of the last move.
  _Vec direction = _Vec.zero;

  /// Degrees clockwise from north: as reported, else from the last move.
  double? get heading => bearing ?? (direction == _Vec.zero ? null : _Vec.headingOf(direction));

  _Vec? blendFrom;
  DateTime blendStart;
}

/// A 2D point or vector in metres.
extension type const _Vec._((double, double) _xy) {
  const _Vec(double x, double y) : this._((x, y));

  static const zero = _Vec(0, 0);

  double get x => _xy.$1;
  double get y => _xy.$2;
  double get distance => math.sqrt(x * x + y * y);

  _Vec operator +(_Vec o) => _Vec(x + o.x, y + o.y);
  _Vec operator -(_Vec o) => _Vec(x - o.x, y - o.y);
  _Vec operator *(double k) => _Vec(x * k, y * k);
  _Vec operator /(double k) => _Vec(x / k, y / k);
  double dot(_Vec o) => x * o.x + y * o.y;

  /// Degrees clockwise from north (y points north).
  static double headingOf(_Vec v) => (math.atan2(v.x, v.y) * 180 / math.pi + 360) % 360;
  static _Vec ofHeading(double degrees) =>
      _Vec(math.sin(degrees * math.pi / 180), math.cos(degrees * math.pi / 180));
}

/// A bus's place on a route: [s] metres along its shape, travelling
/// [forward] (towards the shape's end) or back.
typedef _OnRoute = ({double s, bool forward});

/// Flat metres around Salamanca: accurate enough over a city.
abstract final class _Plane {
  static const _lat0 = 40.965, _lon0 = -5.664;
  static const _mPerLat = 111132.0;
  static final _mPerLon = 111320.0 * math.cos(_lat0 * math.pi / 180);

  static _Vec project(LatLng p) => _Vec((p.longitude - _lon0) * _mPerLon, (p.latitude - _lat0) * _mPerLat);
  static LatLng unproject(_Vec o) => LatLng(o.y / _mPerLat + _lat0, o.x / _mPerLon + _lon0);
}

/// A route's shape in metres, with distances along it and where its stops are.
class _RouteGeometry {
  _RouteGeometry(LineRoute route) {
    for (final p in route.path) {
      final o = _Plane.project(p);
      if (_points.isNotEmpty) {
        final step = (o - _points.last).distance;
        if (step < 0.01) continue;
        _cum.add(_cum.last + step);
      } else {
        _cum.add(0);
      }
      _points.add(o);
    }
    // A stop belongs to every pass of the route that runs right by it.
    final stops = <double>[];
    for (final stop in route.stops) {
      final p = _Plane.project(stop.position);
      for (var i = 0; i < _points.length - 1; i++) {
        final (d, s) = _project(p, i);
        if (d <= 20) stops.add(s);
      }
    }
    _stops = stops..sort();
  }

  final List<_Vec> _points = [];
  final List<double> _cum = [];
  late final List<double> _stops;

  double get length => _cum.last;

  /// Distance from [p] to segment [i], and how far along the route the
  /// closest point is.
  (double, double) _project(_Vec p, int i) {
    final a = _points[i], b = _points[i + 1];
    final ab = b - a;
    final t = ((p - a).dot(ab) / ab.dot(ab)).clamp(0.0, 1.0);
    return ((a + ab * t - p).distance, _cum[i] + t * (_cum[i + 1] - _cum[i]));
  }

  /// Where on the route a bus at [p] heading [bearing] is, or null when it's
  /// off the route (or its heading is unknown).
  ///
  /// The operator's shapes aren't drawn in travel order (buses often run
  /// "backwards" along them), so the heading alone says which way along the
  /// shape the bus goes.
  _OnRoute? snap(_Vec p, double? bearing) {
    if (bearing == null) return null;
    _OnRoute? best;
    double? bestScore;
    for (var i = 0; i < _points.length - 1; i++) {
      final (d, s) = _project(p, i);
      if (d > BusTracker._maxSnap) continue;
      final diff = ((_Vec.headingOf(_points[i + 1] - _points[i]) - bearing) % 360 + 360) % 360;
      final angle = math.min(diff, 360 - diff);
      // A street crossing the bus's way (reported bearings come in 45° steps).
      final score = d + (angle > 70 && angle < 110 ? 60 : 0);
      if (bestScore == null || score < bestScore) {
        bestScore = score;
        best = (s: s, forward: angle <= 90);
      }
    }
    return best;
  }

  /// The first stop more than a few metres ahead (or the route's end).
  double nextStop(_OnRoute at) {
    if (at.forward) {
      for (final stop in _stops) {
        if (stop > at.s + 15) return stop;
      }
      return length;
    }
    for (final stop in _stops.reversed) {
      if (stop < at.s - 15) return stop;
    }
    return 0;
  }

  /// The point [s] metres along the route and the heading there.
  (_Vec, double) pointAt(double s) {
    s = s.clamp(0.0, length);
    var lo = 0, hi = _cum.length - 1;
    while (hi - lo > 1) {
      final mid = (lo + hi) >> 1;
      if (_cum[mid] <= s) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    final a = _points[lo], b = _points[hi];
    final span = _cum[hi] - _cum[lo];
    final t = span == 0 ? 0.0 : (s - _cum[lo]) / span;
    return (a + (b - a) * t, _Vec.headingOf(b - a));
  }
}
