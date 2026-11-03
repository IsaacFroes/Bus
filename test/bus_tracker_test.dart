import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:salamanca_bus/bus_tracker.dart';
import 'package:salamanca_bus/models.dart';

/// A point [m] metres north of the route's start.
LatLng north(double m) => LatLng(40.95 + m / 111132, -5.66);

/// Metres north of the route's start.
double metres(LatLng p) => (p.latitude - 40.95) * 111132;

void main() {
  // 2 km north and back along the same street, with stops at 500 m and
  // 1500 m (one on each side of the street, so on both passes).
  final route = LineRoute(
    lineRef: '1',
    path: [
      for (var k = 0; k <= 20; k++) north(k * 100.0),
      for (var k = 19; k >= 0; k--) north(k * 100.0),
    ],
    stops: [
      RouteStop(ref: 'a', name: 'A', position: north(500)),
      RouteStop(ref: 'b', name: 'B', position: north(1500)),
    ],
  );
  final t0 = DateTime(2026, 11, 3, 12);
  DateTime at(double s) => t0.add(Duration(milliseconds: (s * 1000).round()));
  Vehicle bus(double m, double bearing) => Vehicle(id: 'v', lineRef: '1', position: north(m), bearing: bearing);

  late BusTracker tracker;
  setUp(() => tracker = BusTracker(routeOf: (_) => route));

  double shownAt(double s) => metres(tracker.positionAt('v', at(s))!.position);

  test('a single fix stays put: speed is still unknown', () {
    tracker.observe([bus(100, 0)], at(0));
    expect(shownAt(8), closeTo(100, 0.5));
  });

  test('moves on along the route at the measured speed', () {
    tracker.observe([bus(100, 0)], at(0));
    tracker.observe([bus(160, 0)], at(10)); // 6 m/s
    expect(shownAt(15), closeTo(190, 1));
    expect(tracker.positionAt('v', at(15))!.bearing, closeTo(0, 0.1));
  });

  test('eases into a new fix instead of jumping', () {
    tracker.observe([bus(100, 0)], at(0));
    tracker.observe([bus(160, 0)], at(10));
    expect(shownAt(10), closeTo(100, 1));
    expect(shownAt(10.6), inExclusiveRange(100, 190));
  });

  test('waits at the next stop rather than running past it', () {
    tracker.observe([bus(440, 0)], at(0));
    tracker.observe([bus(480, 0)], at(10)); // 4 m/s
    expect(shownAt(20), closeTo(500, 1));
  });

  test('stops extrapolating after about one update interval', () {
    tracker.observe([bus(100, 0)], at(0));
    tracker.observe([bus(160, 0)], at(10));
    // 1.2 × 10 s at 6 m/s.
    expect(shownAt(60), closeTo(160 + 72, 1));
  });

  test('on a street used both ways, follows the pass matching its heading', () {
    tracker.observe([bus(1000, 180)], at(0));
    tracker.observe([bus(940, 180)], at(10)); // southbound, 6 m/s
    expect(shownAt(15), closeTo(910, 1));
    expect(tracker.positionAt('v', at(15))!.bearing, closeTo(180, 0.1));
  });

  test('uses the reported speed from the first fix', () {
    tracker.observe([Vehicle(id: 'v', lineRef: '1', position: north(100), bearing: 0, speed: 5)], at(0));
    expect(shownAt(4), closeTo(120, 1));
  });

  test('a bus reported stopped at the same place goes back to it', () {
    tracker.observe([Vehicle(id: 'v', lineRef: '1', position: north(100), bearing: 0, speed: 5)], at(0));
    tracker.observe([Vehicle(id: 'v', lineRef: '1', position: north(100), bearing: 0, speed: 0)], at(4));
    expect(shownAt(10), closeTo(100, 0.5));
  });

  test('an unchanged fix is not a new measurement', () {
    tracker.observe([bus(100, 0)], at(0));
    tracker.observe([bus(100, 0)], at(10));
    tracker.observe([bus(160, 0)], at(20)); // moved 60 m in 20 s: 3 m/s
    expect(shownAt(25), closeTo(175, 1));
  });
}
