import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:salamanca_bus/api.dart';
import 'package:salamanca_bus/app_state.dart';
import 'package:salamanca_bus/l10n/app_localizations.dart';
import 'package:salamanca_bus/models.dart';
import 'package:salamanca_bus/widgets/arrivals.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Map<String, Object> bus(String distance, DateTime aimed, {String direction = 'Puente Ladrillo'}) => {
        'lineCode': '10',
        'lineName': 'Vistahermosa - Puente Ladrillo',
        'distance': distance,
        'expectedArrival': aimed.toUtc().toIso8601String(),
        'aimedArrival': aimed.toUtc().toIso8601String(),
        'vehicleId': '167',
        'directionName': direction,
      };

  test('a bus seen past the stop further along is not shown as scheduled', () async {
    // Line 10's 14:03 trip at stop 39 on 2 Dec 2026, which went by early.
    final trip = DateTime(2026, 12, 2, 14, 3);
    var now = DateTime(2026, 12, 2, 13, 58);
    var requests = 0;
    var distance = '5000';
    String? ahead;
    DateTime? aimedAhead;
    final state = AppState(
      clock: () => now,
      api: BusApi(client: MockClient((request) async {
        final q = request.url.queryParameters;
        if (request.url.path == '/api/siri/arrivals' && q['stop'] == ahead && q['line'] == '10') {
          requests++;
          return http.Response(jsonEncode({'data': [bus(distance, aimedAhead!)]}), 200);
        }
        return http.Response('{"data":[]}', 200);
      })),
    );
    await state.loadLocal();
    final timetable = state.schedule!;
    ahead = timetable.ahead('39').firstWhere((a) => a.lineRef == '10').stopRef;
    aimedAhead = [for (var m = 1; m <= 15; m++) trip.add(Duration(minutes: m))]
        .firstWhere((t) => timetable.earlierCall('10', '39', ahead!, t) == trip);

    bool shown() => state.arrivalsAt('39', const []).any((a) => a.scheduled && a.lineRef == '10' && a.expected == trip);
    expect(shown(), isTrue);

    // Listed at the stop ahead, but further from it than stop 39 is: it
    // hasn't reached stop 39 yet.
    await state.checkPassed('39', const []);
    expect(requests, 1);
    expect(shown(), isTrue);

    // Closer to the stop ahead than stop 39 is: it has gone by.
    distance = '300';
    now = now.add(const Duration(seconds: 30));
    await state.checkPassed('39', const []);
    expect(requests, 2);
    expect(shown(), isFalse);

    // And it's listed as gone: 300 m before the stop ahead, so a while ago.
    final gone = state.arrivalsAt('39', const []).firstWhere((a) => a.passed);
    expect((gone.lineRef, gone.aimed, gone.vehicleId), ('10', trip, ''));
    expect(gone.expected.isBefore(now), isTrue);

    // Known now, so no more requests for it.
    now = now.add(const Duration(seconds: 30));
    await state.checkPassed('39', const []);
    expect(requests, 2);
  });

  testWidgets('a bus that went by shows as gone, in Spanish', (tester) async {
    final now = DateTime(2026, 12, 2, 14, 5);
    final trip = Arrival.tryParse(bus('100', DateTime(2026, 12, 2, 14, 3)))!;
    final gone = trip.wentBy(DateTime(2026, 12, 2, 14, 2, 30));
    final next = Arrival.tryParse(bus('3000', DateTime(2026, 12, 2, 14, 23)))!;
    Widget app(Widget child) => MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: child),
        );

    // On a stop page.
    await tester.pumpWidget(app(ArrivalTile(arrival: gone, now: now)));
    expect(find.text('Ya pasó'), findsOneWidget);
    expect(find.text('hace 2 min'), findsOneWidget);

    // In Favorites: the next bus first, and that one went by.
    await tester.pumpWidget(app(LineArrivalsList(arrivals: [gone, next], servedLines: const ['10'], now: now)));
    expect(find.text('Puente Ladrillo'), findsOneWidget);
    expect(find.text('pasó uno hace 2 min'), findsOneWidget);
    expect(find.text('Ya pasó'), findsNothing);
  });

  test('a bus that went by is listed as gone for 5 minutes', () async {
    final trip = DateTime(2026, 12, 2, 14, 3);
    var now = DateTime(2026, 12, 2, 13, 59);
    final state = AppState(clock: () => now, api: BusApi(client: MockClient((_) async => http.Response('{"data":[]}', 200))));
    await state.loadLocal();
    List<Arrival> gone(List<Arrival> live) => [for (final a in state.arrivalsAt('39', live)) if (a.passed) a];

    // At the stop: still coming.
    expect(gone([Arrival.tryParse(bus('8', trip))!]), isEmpty);
    // The feed lists it behind the stop for a moment: it has gone by.
    now = now.add(const Duration(seconds: 15));
    final behind = Arrival.tryParse(bus('-45', trip))!;
    expect(state.arrivalsAt('39', [behind]).where((a) => !a.passed && a.lineRef == '10' && a.aimed == trip), isEmpty);
    expect(gone([behind]).single.expected, now);
    // Out of the list, it stays there, as gone at that time.
    final left = now;
    now = now.add(const Duration(minutes: 4));
    expect(gone([]).single.expected, left);
    now = now.add(const Duration(minutes: 2));
    expect(gone([]), isEmpty);
  });

  test('a live bus that reached the stop is gone once it leaves the list', () async {
    final trip = DateTime(2026, 12, 2, 14, 3);
    final now = DateTime(2026, 12, 2, 13, 56);
    final state = AppState(clock: () => now, api: BusApi(client: MockClient((_) async => http.Response('{"data":[]}', 200))));
    await state.loadLocal();
    bool shown(List<Arrival> live) => state.arrivalsAt('39', live).any((a) => a.scheduled && a.lineRef == '10' && a.expected == trip);

    // Lost far from the stop: maybe the feed's fault, so the timetable shows it.
    final far = Arrival.tryParse(bus('2500', trip))!;
    expect(shown([far]), isFalse); // live, so not twice
    expect(shown([]), isTrue);
    // At the stop (the feed even lists it a few metres past it), then gone.
    final there = Arrival.tryParse(bus('-11', trip))!;
    expect(there.distanceMeters, -11);
    expect(shown([there]), isFalse);
    expect(shown([]), isFalse);
  });
}
