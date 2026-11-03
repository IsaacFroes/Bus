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

  test('sorts line refs numerically and removes duplicates', () {
    expect(sortLineRefs(['10', '4', '4', '2', '96']), ['2', '4', '10', '96']);
  });
}
