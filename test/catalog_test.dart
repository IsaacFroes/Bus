import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:salamanca_bus/api.dart';
import 'package:salamanca_bus/app_state.dart';
import 'package:salamanca_bus/l10n/app_localizations.dart';
import 'package:salamanca_bus/widgets/common.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A server that answers every request with [data], like the real one does
/// during outages when [data] is empty.
BusApi serverWith({List<Object> lines = const [], List<Object> stops = const []}) =>
    BusApi(client: MockClient((request) async {
      final data = switch (request.url.path) {
        '/api/siri/lines' => lines,
        '/api/siri/stops' => stops,
        _ => const <Object>[],
      };
      return http.Response(jsonEncode({'data': data}), 200);
    }));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('starts with the bundled catalog, even with nothing saved', () async {
    final state = AppState(api: serverWith());
    await state.loadLocal();
    expect(state.loadingCatalog, isFalse);
    expect(state.stops.length, greaterThan(300));
    expect(state.line('4'), isNotNull);
  });

  test('ignores an empty catalog saved by older versions during an outage', () async {
    await (await SharedPreferences.getInstance()).setString('catalog', '{"lines":[],"stops":[]}');
    final state = AppState(api: serverWith());
    await state.loadLocal();
    expect(state.stops.length, greaterThan(300));
  });

  test('an empty answer from the server keeps the catalog it has', () async {
    final state = AppState(api: serverWith());
    await state.loadLocal();
    final before = state.stops.length;

    await state.refreshCatalog();

    expect(state.stops.length, before);
    expect(state.serverEmpty, isTrue);
    expect(state.catalogError, isNull);
    // Nothing was saved over the last good catalog.
    expect((await SharedPreferences.getInstance()).getString('catalog'), isNull);
  });

  test('a real answer replaces the catalog and ends the outage', () async {
    final state = AppState(
      api: serverWith(
        lines: [{'lineRef': '1', 'lineName': 'One'}],
        stops: [{'stopRef': '9', 'stopName': 'Nine', 'latitude': '40.96', 'longitude': '-5.66', 'lineRefs': ['1']}],
      ),
    );
    await state.loadLocal();
    state.serverEmpty = true;

    await state.refreshCatalog();

    expect(state.serverEmpty, isFalse);
    expect(state.stops.single.name, 'Nine');
    expect((await SharedPreferences.getInstance()).getString('catalog'), contains('Nine'));
  });

  testWidgets('with no stops at all, shows an error to retry instead of spinning forever', (tester) async {
    // No loadLocal: neither the bundled nor a saved catalog.
    final state = AppState(api: serverWith());
    await tester.runAsync(state.refreshCatalog);
    await tester.pumpWidget(AppScope(
      state: state,
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: CatalogGate(child: Text('content'))),
      ),
    ));

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('sending no data'), findsOneWidget);
    expect(find.text('content'), findsNothing);
  });
}
