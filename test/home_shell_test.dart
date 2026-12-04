import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:salamanca_bus/api.dart';
import 'package:salamanca_bus/app_state.dart';
import 'package:salamanca_bus/l10n/app_localizations.dart';
import 'package:salamanca_bus/screens/home_shell.dart';
import 'package:salamanca_bus/screens/line_page.dart';
import 'package:salamanca_bus/screens/lines_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
        appName: 'Buses de Salamanca', packageName: 'x', version: '1.2.3', buildNumber: '1', buildSignature: '');
  });

  testWidgets('pages open inside their tab, under the navigation bar, and rest while it is hidden', (tester) async {
    // Narrow enough for the tabs along the bottom (under 720), wide enough
    // for the test font's square letters.
    tester.view.physicalSize = const Size(700, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var positions = 0;
    final client = MockClient((request) async {
      if (request.url.path == '/api/siri/positions') positions++;
      return http.Response('{"data":[]}', 200);
    });
    final state = AppState(api: BusApi(client: client));
    // Real file reads: outside the test's fake clock.
    await tester.runAsync(state.loadLocal);
    // With a favorite, it starts on Favorites.
    state.importFavorites(['39'], replace: true);
    await tester.pumpWidget(AppScope(
      state: state,
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: HomeShell(),
      ),
    ));
    await tester.pump();

    Finder tab(String label) => find.descendant(of: find.byType(NavigationBar), matching: find.text(label));
    int selected() => tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;
    Future<void> settle() async {
      // Page transitions; spinners keep pumpAndSettle from ever settling.
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    // A line, opened from Lines: in the tab, with the bar still there.
    await tester.tap(tab('Lines'));
    await settle();
    await tester.tap(find.text('Chinchibarra - Buenos Aires (Por centro)'));
    await settle();
    expect(find.byType(LinePage), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.ancestor(of: find.byType(LinePage), matching: find.byType(IndexedStack)), findsOneWidget);
    expect(positions, greaterThan(0));

    // Another tab: the line's page waits there, without refreshing.
    await tester.tap(tab('Settings'));
    await settle();
    expect(find.byType(LinePage), findsNothing);
    final before = positions;
    await tester.pump(const Duration(seconds: 35));
    expect(positions, before);

    // Back on Lines it's still open, and catches up at once.
    await tester.tap(tab('Lines'));
    await tester.pump();
    expect(positions, before + 1);
    await settle();
    expect(find.byType(LinePage), findsOneWidget);

    // Back goes back within the tab.
    await tester.binding.handlePopRoute();
    await settle();
    expect(find.byType(LinePage), findsNothing);
    expect(find.byType(LinesScreen), findsOneWidget);
    expect(selected(), 2);

    // Tapping the tab showing goes back to its start.
    await tester.tap(find.text('Chinchibarra - Buenos Aires (Por centro)'));
    await settle();
    expect(find.byType(LinePage), findsOneWidget);
    await tester.tap(tab('Lines'));
    await settle();
    expect(find.byType(LinePage), findsNothing);
    expect(find.byType(LinesScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });
}
