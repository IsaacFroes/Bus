import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:salamanca_bus/api.dart';
import 'package:salamanca_bus/app_state.dart';
import 'package:salamanca_bus/l10n/app_localizations.dart';
import 'package:salamanca_bus/screens/lines_screen.dart';

void main() {
  testWidgets('pulling the lines list down reloads the catalog', (tester) async {
    var lineRequests = 0;
    final client = MockClient((request) async {
      if (request.url.path == '/api/siri/lines') {
        lineRequests++;
        return http.Response(jsonEncode({'data': [{'lineRef': '1', 'lineName': 'Line one'}]}), 200);
      }
      return http.Response(
        jsonEncode({
          'data': [
            {'stopRef': '1', 'stopName': 'Stop', 'latitude': '40.96', 'longitude': '-5.66', 'lineRefs': ['1']},
          ],
        }),
        200,
      );
    });
    final state = AppState(api: BusApi(client: client));
    await state.refreshCatalog();
    expect(lineRequests, 1);

    await tester.pumpWidget(AppScope(
      state: state,
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: LinesScreen(),
      ),
    ));
    expect(find.text('Line one'), findsOneWidget);

    await tester.fling(find.text('Line one'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(lineRequests, 2);
  });
}
