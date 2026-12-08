import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:salamanca_bus/api.dart';
import 'package:salamanca_bus/app_state.dart';
import 'package:salamanca_bus/favorites_widget.dart';
import 'package:salamanca_bus/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('the home screen widget gets the favorites, their names and texts in the app\'s language',
      (tester) async {
    const channel = MethodChannel('test/widget');
    final sent = <Map<String, dynamic>>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'save');
      sent.add(jsonDecode(call.arguments as String) as Map<String, dynamic>);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));

    final state = AppState(api: BusApi(client: MockClient((_) async => http.Response('{"data":[]}', 200))));
    await tester.runAsync(state.loadLocal);
    state.importFavorites(['39', '222'], replace: true);
    await tester.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => FavoritesWidgetSync(channel: channel, child: child!),
        home: const SizedBox(),
      ),
    ));
    await tester.pump();

    expect(sent, hasLength(1));
    final data = sent.single;
    // In the user's order, with names from the bundled catalog.
    expect([for (final s in data['stops'] as List) s['ref']], ['39', '222']);
    expect((data['stops'] as List).first['name'], 'Pº. San Vicente, 101');
    expect((data['colors'] as Map)['10'], 0xFF43A047);
    final labels = data['labels'] as Map;
    expect(labels['title'], 'Favoritos');
    // "§1" marks where the widget puts its values.
    expect(labels['inMin'], contains('§1'));
    expect(labels['noBuses'], contains('§1'));
    expect(labels['updated'], 'Actualizado §1');

    // Unchanged: nothing more to send.
    state.setShowSchedule(false);
    await tester.pump();
    expect(sent, hasLength(1));

    // A favorite removed: sent again.
    state.toggleFavorite('39');
    await tester.pump();
    expect(sent, hasLength(2));
    expect([for (final s in sent.last['stops'] as List) s['ref']], ['222']);
  });
}
