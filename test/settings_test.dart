import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:salamanca_bus/api.dart';
import 'package:salamanca_bus/app_state.dart';
import 'package:salamanca_bus/l10n/app_localizations.dart';
import 'package:salamanca_bus/models.dart';
import 'package:salamanca_bus/screens/settings_screen.dart';
import 'package:salamanca_bus/themes/app_look.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// An app state with the bundled catalog and timetable, and no network.
Future<AppState> loadedState() async {
  final state = AppState(api: BusApi(client: MockClient((_) async => http.Response('{"data":[]}', 200))));
  await state.loadLocal();
  return state;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final en = lookupAppLocalizations(const Locale('en'));
  final es = lookupAppLocalizations(const Locale('es'));
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
        appName: 'Buses de Salamanca', packageName: 'x', version: '1.2.3', buildNumber: '1', buildSignature: '');
  });

  test('favorites go out as readable text and come back in', () async {
    final state = await loadedState();
    state.importFavorites(['39', '101'], replace: true);
    final text = state.exportFavorites(en);
    expect(text, 'Buses de Salamanca favorites: 39, 101');

    // Another phone, in Spanish, with a favorite of its own.
    final other = await loadedState();
    other.importFavorites(['16'], replace: true);
    expect(other.parseFavorites(text), ['39', '101']);
    other.importFavorites(other.parseFavorites(text), replace: false);
    expect(other.favoriteRefs, ['16', '39', '101']);
    other.importFavorites(other.parseFavorites(es.favoritesExportText('2, 2, 99999')), replace: true);
    // Repeats and unknown stops are left out.
    expect(other.favoriteRefs, ['2']);
  });

  test('turning timetable times off leaves live buses only', () async {
    final state = await loadedState();
    final now = DateTime.now();
    final live = [
      Arrival(lineRef: '4', lineName: '', expected: now.add(const Duration(minutes: 5)), vehicleId: '1', directionName: 'X'),
    ];
    state.setShowSchedule(false);
    expect(state.arrivalsAt('101', live), live);
    expect(state.hasScheduleToday, isFalse);
    expect((await SharedPreferences.getInstance()).getBool('showSchedule'), isFalse);
  });

  testWidgets('choosing a language in Settings changes the app at once', (tester) async {
    tester.view.physicalSize = const Size(600, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = await tester.runAsync(loadedState);
    await tester.pumpWidget(AppScope(
      state: state!,
      child: ValueListenableBuilder<Locale?>(
        valueListenable: state.locale,
        builder: (context, locale, _) => MaterialApp(
          locale: locale ?? const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SettingsScreen(),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.text('Español'));
    await tester.pumpAndSettle();
    expect(state.language, 'es');
    expect(find.text('Ajustes'), findsOneWidget);
    expect(find.text('Hecha con IA'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getString('language'), 'es');
  });

  testWidgets('choosing a theme in Settings restyles the app and is kept', (tester) async {
    tester.view.physicalSize = const Size(600, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = await tester.runAsync(loadedState);
    await tester.pumpWidget(AppScope(
      state: state!,
      child: ValueListenableBuilder<AppLook>(
        valueListenable: state.look,
        builder: (context, look, _) => MaterialApp(
          locale: const Locale('en'),
          theme: look.theme(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SettingsScreen(),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    AppLook lookOnScreen() => AppLook.of(tester.element(find.text('Theme')));
    expect(lookOnScreen().id, 'classic');

    await tester.scrollUntilVisible(find.text('Western'), 200);
    await tester.tap(find.text('Western'));
    await tester.pumpAndSettle();
    expect(lookOnScreen().id, 'western');
    expect((await SharedPreferences.getInstance()).getString('look'), 'western');

    // The next start picks it up again.
    final again = await tester.runAsync(loadedState);
    expect(again!.look.value.id, 'western');
  });
}
