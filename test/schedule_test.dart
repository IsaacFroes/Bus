import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:salamanca_bus/models.dart';
import 'package:salamanca_bus/schedule.dart';

/// A timetable with one line: stops a → b → c → a (a loop), trips leaving
/// at 07:00 and 23:50 on 1 Dec, and at 00:05 on 2 Dec.
BusSchedule tiny() => BusSchedule.parse(jsonEncode({
      'validFrom': '20261201',
      'validTo': '20261202',
      'patterns': [
        {'l': '4', 'd': 'Gran Vía', 's': ['a', 'b', 'c', 'a'], 'o': [0, 5, 10, 20]},
      ],
      'timetables': [
        [0, 7 * 60, 0, 23 * 60 + 50],
        [0, 5],
      ],
      'days': {'20261201': 0, '20261202': 1},
    }));

Arrival live(String line, DateTime aimed, {String to = 'Gran Via'}) => Arrival(
      lineRef: line,
      lineName: '',
      expected: aimed.add(const Duration(minutes: 1)),
      aimed: aimed,
      vehicleId: 'v$line${aimed.minute}',
      directionName: to,
    );

void main() {
  test('lists timetabled buses at a stop, not where the trip ends', () {
    final s = tiny();
    final at = s.at('c', DateTime(2026, 12, 1, 6), DateTime(2026, 12, 1, 8));
    expect(at.map((a) => a.expected), [DateTime(2026, 12, 1, 7, 10)]);
    expect(at.single.scheduled, isTrue);
    expect(at.single.destination, 'Gran Vía');
    // "a" is both the start and the end of the loop: only the start counts.
    expect(s.at('a', DateTime(2026, 12, 1, 6), DateTime(2026, 12, 1, 8)).map((a) => a.expected),
        [DateTime(2026, 12, 1, 7)]);
  });

  test('a window across midnight takes trips from both days', () {
    final at = tiny().at('b', DateTime(2026, 12, 1, 23, 30), DateTime(2026, 12, 2, 0, 30));
    expect(at.map((a) => a.expected), [DateTime(2026, 12, 1, 23, 55), DateTime(2026, 12, 2, 0, 10)]);
  });

  test('outside the days it covers there is nothing', () {
    final s = tiny();
    expect(s.covers(DateTime(2026, 12, 3)), isFalse);
    expect(s.at('b', DateTime(2026, 12, 3, 6), DateTime(2026, 12, 3, 9)), isEmpty);
  });

  test('a live bus replaces its scheduled trip; later untracked ones stay', () {
    final scheduled = [
      for (final m in [10, 20, 30, 40, 50])
        Arrival(
          lineRef: '4',
          lineName: '',
          expected: DateTime(2026, 12, 1, 7, m),
          aimed: DateTime(2026, 12, 1, 7, m),
          vehicleId: '',
          directionName: 'Gran Vía',
          scheduled: true,
        ),
    ];
    // The 07:20 trip is live (running a minute late), so the untracked 07:10
    // one, which would be ahead of it, has passed; later ones are to come.
    final merged = mergeSchedule([live('4', DateTime(2026, 12, 1, 7, 20))], scheduled, now: DateTime(2026, 12, 1, 7, 5));
    expect(merged.map((a) => (a.expected.minute, a.scheduled)), [
      (21, false),
      (30, true),
      (40, true), // the cap of 2 scheduled per direction ("Gran Via" = "Gran Vía")
    ]);
  });

  test('a bus that has passed does not come back as a scheduled one', () {
    Arrival scheduledAt(int m) => Arrival(
          lineRef: '10',
          lineName: '',
          expected: DateTime(2026, 12, 1, 7, m),
          aimed: DateTime(2026, 12, 1, 7, m),
          vehicleId: '',
          directionName: 'Puente Ladrillo',
          scheduled: true,
        );
    // The 07:40 trip went by early and left the live list; the 08:00 one is
    // live, so the 07:40 one can't still be on its way.
    final next = Arrival(
      lineRef: '10',
      lineName: '',
      expected: DateTime(2026, 12, 1, 7, 58),
      aimed: DateTime(2026, 12, 1, 8),
      vehicleId: '9',
      directionName: 'Puente Ladrillo',
    );
    final at = DateTime(2026, 12, 1, 7, 35);
    expect(mergeSchedule([next], [scheduledAt(40)], now: at), [next]);
    // With no later bus live, having seen the 07:40 one go by is enough.
    final passed = live('10', DateTime(2026, 12, 1, 7, 40), to: 'Puente Ladrillo');
    expect(mergeSchedule([], [scheduledAt(40), scheduledAt(50)], passed: [passed], now: at).map((a) => a.expected.minute),
        [50]);
  });

  test('a later live bus hides an earlier scheduled one only in its last 10 minutes', () {
    final scheduled = Arrival(
      lineRef: '10',
      lineName: '',
      expected: DateTime(2026, 12, 1, 7, 40),
      aimed: DateTime(2026, 12, 1, 7, 40),
      vehicleId: '',
      directionName: 'Puente Ladrillo',
      scheduled: true,
    );
    final next = live('10', DateTime(2026, 12, 1, 8), to: 'Puente Ladrillo');
    // At 07:20 the 07:40 bus may just not be tracked: buses don't run
    // 20 minutes early.
    final early = DateTime(2026, 12, 1, 7, 20);
    expect(mergeSchedule([next], [scheduled], now: early), [scheduled, next]);
    // From 07:30 it has most likely gone by, ahead of the 08:00 one.
    expect(mergeSchedule([next], [scheduled], now: DateTime(2026, 12, 1, 7, 30)), [next]);
    // Seen going by, it goes whatever the time.
    final gone = live('10', DateTime(2026, 12, 1, 7, 40), to: 'Puente Ladrillo');
    expect(mergeSchedule([], [scheduled], passed: [gone], now: early), isEmpty);
  });

  test('the stop ahead and the trip found there', () {
    final s = tiny();
    // From "a", "c" is the furthest stop within 10 minutes.
    final ahead = s.ahead('a').single;
    expect((ahead.lineRef, ahead.stopRef), ('4', 'c'));
    expect(ahead.paths, [
      ['a', 'b', 'c'],
    ]);
    // The trip timetabled at "c" at 07:10 was at "a" at 07:00 and at "b" at 07:05.
    expect(s.earlierCall('4', 'a', 'c', DateTime(2026, 12, 1, 7, 10)), DateTime(2026, 12, 1, 7));
    expect(s.earlierCall('4', 'b', 'c', DateTime(2026, 12, 1, 7, 10)), DateTime(2026, 12, 1, 7, 5));
    // The 23:50 trip reaches "c" after midnight.
    expect(s.earlierCall('4', 'b', 'c', DateTime(2026, 12, 2)), DateTime(2026, 12, 1, 23, 55));
    expect(s.earlierCall('4', 'b', 'c', DateTime(2026, 12, 1, 9)), isNull);
  });

  test('a scheduled bus behind a late live one runs late too', () {
    Arrival scheduledAt(int m) => Arrival(
          lineRef: '4',
          lineName: '',
          expected: DateTime(2026, 12, 1, 16, m),
          aimed: DateTime(2026, 12, 1, 16, m),
          vehicleId: '',
          directionName: 'Puente Ladrillo',
          scheduled: true,
        );
    // The 16:00 trip is live, 18 minutes late (due 16:18).
    final late = Arrival(
      lineRef: '4',
      lineName: '',
      expected: DateTime(2026, 12, 1, 16, 18),
      aimed: DateTime(2026, 12, 1, 16),
      vehicleId: '7',
      directionName: 'Puente Ladrillo',
    );
    final merged = mergeSchedule([late], [scheduledAt(12), scheduledAt(22)]);
    expect(merged.map((a) => (a.expected.hour, a.expected.minute, a.scheduled)), [
      (16, 18, false),
      (16, 30, true),
      (16, 40, true),
    ]);
    expect(merged[1].delay, const Duration(minutes: 18));
    expect(merged[1].aimed, DateTime(2026, 12, 1, 16, 12));
  });

  test('the bundled timetable matches buses seen live on 1 Dec 2026', () {
    final s = BusSchedule.parse(File('assets/schedule.json').readAsStringSync());
    expect(s.covers(DateTime(2026, 12, 1)), isTrue);
    final at = s.at('101', DateTime(2026, 12, 1, 7, 40), DateTime(2026, 12, 1, 8, 5));
    // Live arrivals at stop 101 that morning said line 4 was timetabled at
    // 07:48 (exactly as here) and line 8 at 07:58, which the timetable has
    // at 07:56: within the 2 minutes that still recognise it as live.
    expect(at.any((a) => a.lineRef == '4' && a.expected == DateTime(2026, 12, 1, 7, 48)), isTrue);
    expect(at.any((a) => a.lineRef == '8' && a.expected == DateTime(2026, 12, 1, 7, 56)), isTrue);
    final merged = mergeSchedule(
      [live('4', DateTime(2026, 12, 1, 7, 48), to: 'Puente Ladrillo'), live('8', DateTime(2026, 12, 1, 7, 58), to: 'Aldehuela')],
      at,
    );
    expect(merged.where((a) => a.scheduled && (a.expected.minute == 48 || a.expected.minute == 56)), isEmpty);
  });
}
