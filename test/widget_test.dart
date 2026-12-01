import 'package:flutter_test/flutter_test.dart';
import 'package:salamanca_bus/models.dart';

void main() {
  test('parses an arrival from the live API', () {
    final a = Arrival.tryParse({
      'lineCode': '4',
      'lineName': 'Cementerio - Puente Ladrillo',
      'distance': '1367 m',
      'expectedArrival': '2026-11-03T08:16:07+01:00',
      'vehicleId': '158',
      'longitude': '-5.66560983657837',
      'latitude': '40.9589881896973',
      'directionName': 'Cementerio (295) > Puente Ladrillo (309)',
      'delay': '-PT3M',
    })!;
    expect(a.destination, 'Puente Ladrillo');
    expect(a.distanceMeters, 1367);
    expect(a.delay, const Duration(minutes: -3));
    expect(a.expected.toUtc(), DateTime.utc(2026, 11, 3, 7, 16, 7));
  });

  test('parses the API format used since late 2026', () {
    // Distance in bare metres, UTC times, direction without stop numbers.
    final a = Arrival.tryParse({
      'lineCode': '4',
      'lineName': 'Cementerio - Puente Ladrillo',
      'distance': '1033',
      'expectedArrival': '2026-12-01T06:48:31.356Z',
      'aimedArrival': '2026-12-01T06:48:00Z',
      'vehicleId': '198',
      'bearing': '132',
      'speed': '1.94',
      'longitude': '-5.6711933',
      'latitude': '40.9660533',
      'directionName': 'Puente Ladrillo',
      'delay': 'PT0M',
    })!;
    expect(a.destination, 'Puente Ladrillo');
    expect(a.distanceMeters, 1033);
    expect(a.delay, Duration.zero);
    expect(a.expected.toUtc(), DateTime.utc(2026, 12, 1, 6, 48, 31, 356));
    expect(a.bearing, 132);
  });

  test('reads distances with or without a unit', () {
    int? distance(String d) =>
        Arrival.tryParse({'expectedArrival': '2026-12-01T06:48:00Z', 'distance': d})!.distanceMeters;
    expect(distance('1033'), 1033);
    expect(distance('1367 m'), 1367);
    expect(distance('1,4 km'), 1400);
    expect(distance(''), isNull);
  });

  test('sorts line refs numerically and removes duplicates', () {
    expect(sortLineRefs(['10', '4', '4', '2', '96']), ['2', '4', '10', '96']);
  });
}
