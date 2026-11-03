import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:salamanca_bus/metro.dart';

void main() {
  final lines = MetroLine.parseAll(File('assets/metro.json').readAsStringSync());
  MetroLine line(String id) => lines.firstWhere((l) => l.id == id);
  const calendar = ServiceCalendar();

  test('parses after-midnight departures onto the previous service day', () {
    expect(MetroDeparture.parse('00:30n').minutes, 24 * 60 + 30);
    expect(MetroDeparture.parse('24:05').minutes, 24 * 60 + 5);
    expect(MetroDeparture.parse('24:05').clock, '00:05');
    expect(MetroDeparture.parse('07:35').markers, '');
  });

  test('knows Easter-based and fixed holidays', () {
    expect(calendar.isHoliday(DateTime(2027, 3, 26)), isTrue); // Good Friday 2027
    expect(calendar.isHoliday(DateTime(2026, 9, 8)), isTrue); // Virgen de la Vega
    expect(calendar.isHoliday(DateTime(2026, 11, 4)), isFalse);
  });

  test('school calendar excludes summer, Christmas and Easter week', () {
    expect(calendar.isSchoolDay(DateTime(2026, 11, 4)), isTrue); // Wednesday
    expect(calendar.isSchoolDay(DateTime(2026, 7, 15)), isFalse);
    expect(calendar.isSchoolDay(DateTime(2026, 12, 28)), isFalse);
    expect(calendar.isSchoolDay(DateTime(2027, 3, 23)), isFalse); // Holy Week Tuesday
  });

  test('line 29 drops school-only trips on non-school days and runs only red ones in August', () {
    final fromSantaMarta = line('m29').directions.first;
    final school = fromSantaMarta.runningOn(DateTime(2026, 11, 4)).map((d) => d.clock);
    expect(school, contains('07:50')); // starred: school days only
    final summer = fromSantaMarta.runningOn(DateTime(2026, 7, 15)).map((d) => d.clock);
    expect(summer, isNot(contains('07:50')));
    expect(summer, contains('10:30'));
    final august = fromSantaMarta.runningOn(DateTime(2026, 8, 12)).map((d) => d.clock).toList();
    expect(august, ['07:05', '08:10', '09:20', '14:45', '22:10']);
    expect(fromSantaMarta.runningOn(DateTime(2026, 11, 7)), isEmpty); // Saturday
  });

  test('line 20 night trips run only after Thursdays and Saturdays', () {
    final fromSantaMarta = line('m20').directions.first;
    bool hasNight(DateTime day) => fromSantaMarta.runningOn(day).any((d) => d.afterMidnight);
    expect(hasNight(DateTime(2026, 11, 5)), isTrue); // Thursday
    expect(hasNight(DateTime(2026, 11, 4)), isFalse); // Wednesday
    expect(hasNight(DateTime(2026, 11, 7)), isTrue); // Saturday
  });

  test('every stop has an arrival estimate that grows along the route', () {
    for (final l in lines) {
      for (final d in l.directions) {
        final etas = [for (final s in d.stops) s.etaMinutes];
        expect(etas, everyElement(isNotNull), reason: '${l.ref} from ${d.from}');
        for (var i = 1; i < etas.length; i++) {
          expect(etas[i]!, greaterThanOrEqualTo(etas[i - 1]!), reason: '${l.ref} ${d.stops[i].name}');
        }
      }
    }
  });

  test('estimated arrivals at a stop are offset from the departure', () {
    final fromSantaMarta = line('m20').directions.first;
    final granVia = fromSantaMarta.stops.last;
    // Before the first bus of the day, so both lookups find the same trip.
    final now = DateTime(2026, 11, 4, 5, 0);
    final departure = fromSantaMarta.upcoming(now, count: 1).single.time;
    final arrival = fromSantaMarta.upcoming(now, count: 1, at: granVia).single.time;
    expect(departure, DateTime(2026, 11, 4, 7, 0));
    expect(arrival.difference(departure), granVia.eta);
    expect(granVia.eta.inMinutes, inInclusiveRange(15, 40));
  });

  test('upcoming includes the previous night after midnight', () {
    final fromSalamanca = line('mN34').directions.first;
    // Sunday 00:20, the night after Saturday: the 01:00 bus is next.
    final next = fromSalamanca.upcoming(DateTime(2026, 11, 8, 0, 20), count: 1);
    expect(next.single.time, DateTime(2026, 11, 8, 1, 0));
  });
}
