import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salamanca_bus/l10n/app_localizations.dart';
import 'package:salamanca_bus/models.dart';
import 'package:salamanca_bus/schedule.dart';
import 'package:salamanca_bus/widgets/arrivals.dart';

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

  group('corrections', () {
    // Line 4 at "b": 6 min early at 7:00-8:00, unknown at 8:00, 2 early from 9:00.
    final corrections = jsonEncode({
      'lines': {
        '4': {
          'Gran Vía': {
            'b': [7, -6, null, -2],
          },
        },
      },
    });

    test('hold at the middle of their hour, in a straight line between', () {
      final c = ScheduleCorrections.parse(corrections);
      int at(int h, int m) => c.minutes('4', 'Gran Vía', 'b', h * 60 + m);
      expect(at(5, 0), -6); // before the first hour: the first
      expect(at(7, 30), -6);
      expect(at(8, 30), -4); // halfway from 7:30 to 9:30
      expect(at(9, 0), -3);
      expect(at(23, 0), -2); // after the last: the last
      expect(c.minutes('4', 'Gran Vía', 'c', 7 * 60), 0);
      expect(c.minutes('4', 'Cementerio', 'b', 7 * 60), 0);
    });

    BusSchedule corrected(Map<String, int> days) => BusSchedule.parse(
          jsonEncode({
            'validFrom': '20261201',
            'validTo': '20261205',
            'patterns': [
              {'l': '4', 'd': 'Gran Vía', 's': ['a', 'b', 'c'], 'o': [0, 5, 10]},
            ],
            'timetables': [
              [0, 7 * 60, 0, 8 * 60, 0, 9 * 60],
              [0, 7 * 60],
            ],
            'days': days,
          }),
          corrections: corrections,
        );

    test('move scheduled buses on full weekdays, keeping their timetabled time', () {
      // Tuesday 1 Dec, with the full timetable.
      final at = corrected({'20261201': 0}).at('b', DateTime(2026, 12, 1, 6), DateTime(2026, 12, 1, 10));
      expect(at.map((a) => (a.expected.hour, a.expected.minute)), [(6, 59), (8, 0), (9, 2)]);
      expect(at.map((a) => (a.aimed!.hour, a.aimed!.minute)), [(7, 5), (8, 5), (9, 5)]);
      // The window is of when they usually come: 07:05 usually comes at 06:59.
      expect(corrected({'20261201': 0}).at('b', DateTime(2026, 12, 1, 7), DateTime(2026, 12, 1, 7, 30)), isEmpty);
      // Not on a Saturday (5 Dec), nor on a day with a shorter timetable, like
      // a holiday (2 Dec here).
      final saturday = corrected({'20261205': 0});
      expect(saturday.at('b', DateTime(2026, 12, 5, 6), DateTime(2026, 12, 5, 8)).first.expected,
          DateTime(2026, 12, 5, 7, 5));
      final holiday = corrected({'20261201': 0, '20261202': 1});
      expect(holiday.at('b', DateTime(2026, 12, 2, 6), DateTime(2026, 12, 2, 8)).single.expected,
          DateTime(2026, 12, 2, 7, 5));
    });

    test('a live bus still replaces its trip, and lateness counts from when it usually comes', () {
      // 06:59, 08:00 and 09:02, timetabled at 07:05, 08:05 and 09:05.
      final scheduled = corrected({'20261201': 0}).at('b', DateTime(2026, 12, 1, 6), DateTime(2026, 12, 1, 10));
      // The 07:05 trip live, due 07:03: 4 minutes later than it usually comes.
      final bus = Arrival(
        lineRef: '4',
        lineName: '',
        expected: DateTime(2026, 12, 1, 7, 3),
        aimed: DateTime(2026, 12, 1, 7, 5),
        vehicleId: '7',
        directionName: 'Gran Via',
      );
      final merged = mergeSchedule([bus], scheduled, now: DateTime(2026, 12, 1, 6, 50));
      expect(merged.map((a) => (a.expected.hour, a.expected.minute, a.scheduled)), [
        (7, 3, false),
        (8, 4, true), // usually 08:00, 4 minutes later
        (9, 6, true),
      ]);
      // Against the timetable (08:05), like a live bus's.
      expect(merged[1].delay, const Duration(minutes: -1));
      expect(merged[1].aimed, DateTime(2026, 12, 1, 8, 5));
    });

    testWidgets('a scheduled bus that usually comes early says so', (tester) async {
      final arrival = Arrival(
        lineRef: '10',
        lineName: '',
        expected: DateTime(2026, 12, 4, 10, 1),
        aimed: DateTime(2026, 12, 4, 10, 10),
        vehicleId: '',
        directionName: 'Puente Ladrillo',
        scheduled: true,
      );
      for (final (locale, text) in [
        ('en', 'Scheduled · usually 9 min early'),
        ('es', 'Programado · suele pasar 9 min antes'),
      ]) {
        await tester.pumpWidget(MaterialApp(
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: ArrivalTile(arrival: arrival, now: DateTime(2026, 12, 4, 9, 50))),
        ));
        expect(find.text(text), findsOneWidget);
        // At the time it usually comes.
        expect(find.text('10:01'), findsOneWidget);
      }
    });
  });

  test('the bundled corrections: line 10 comes early at Pº. San Vicente 101 on weekday mornings', () {
    final s = BusSchedule.parse(File('assets/schedule.json').readAsStringSync(),
        corrections: File('assets/schedule_corrections.json').readAsStringSync());
    List<Arrival> line10(DateTime from) => [
          for (final a in s.at('39', from, from.add(const Duration(minutes: 30))))
            if (a.lineRef == '10' && a.destination == 'Puente Ladrillo') a,
        ];
    // Friday 4 Dec: timetabled at 10:10, it passed at 10:01-10:02 all three days recorded.
    final friday = line10(DateTime(2026, 12, 4, 9, 55)).firstWhere((a) => a.aimed == DateTime(2026, 12, 4, 10, 10));
    expect(friday.expected.difference(friday.aimed!).inMinutes, inInclusiveRange(-10, -6));
    // Saturday's timetable wasn't measured: as it is.
    expect(line10(DateTime(2026, 12, 5, 9, 55)).every((a) => a.expected == a.aimed), isTrue);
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
