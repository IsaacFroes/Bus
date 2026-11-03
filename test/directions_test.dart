import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:salamanca_bus/models.dart';

void main() {
  final dirs = CityDirection.parseAll(
      jsonDecode(File('assets/city_directions.json').readAsStringSync()) as Map<String, dynamic>);

  test('regular city lines have two named directions', () {
    for (final line in ['1', '4', '10', '13', '26', '28']) {
      final d = dirs[line]!;
      expect(d, hasLength(2), reason: 'line $line');
      expect(d.map((x) => x.name), everyElement(contains(' → ')), reason: 'line $line');
    }
  });

  test('stops on opposite sides of the street get opposite directions', () {
    // Line 1: stop 15 and stop 17 face each other on Avda. Juan Pablo II.
    String destinationAt(String stop) => dirs['1']!.firstWhere((d) => d.stops.contains(stop)).destination;
    expect(destinationAt('15'), 'Buenos Aires');
    expect(destinationAt('17'), 'Chinchibarra');
  });

  test('each direction lists a stop at most once (circular routes end where they start)', () {
    for (final entry in dirs.entries) {
      for (final d in entry.value) {
        final stops = d.stops.length > 1 && d.stops.first == d.stops.last ? d.stops.skip(1).toList() : d.stops;
        expect(stops.toSet(), hasLength(stops.length), reason: '${entry.key} ${d.name}');
      }
    }
  });
}
