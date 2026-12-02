import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_state.dart';
import 'i18n.dart';
import 'screens/home_shell.dart';
import 'screens/stop_page.dart';

final _navigator = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.loadLocal();
  state.refreshCatalog();
  if (state.autoUpdate) state.checkForUpdates();
  runApp(SalamancaBusApp(state: state));

  // A followed bus's notification opens its stop, unless it's already showing.
  void open(String stopRef) {
    final navigator = _navigator.currentState;
    if (navigator == null) return;
    var showing = false;
    // Looks at the top route without popping anything.
    navigator.popUntil((route) {
      showing = StopPage.isRouteFor(route, stopRef);
      return true;
    });
    if (!showing) navigator.push(StopPage.route(stopRef));
  }
  state.follower.onOpenStop = open;
  final launchStop = await state.follower.takeLaunchStop();
  if (launchStop != null) WidgetsBinding.instance.addPostFrameCallback((_) => open(launchStop));
}

class SalamancaBusApp extends StatelessWidget {
  const SalamancaBusApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF1565C0);
    return AppScope(
      state: state,
      // Only a language change rebuilds the app root.
      child: ValueListenableBuilder<Locale?>(
        valueListenable: state.locale,
        builder: (context, locale, _) => MaterialApp(
          title: 'Buses de Salamanca',
          navigatorKey: _navigator,
          debugShowCheckedModeBanner: false,
          theme: ThemeData(colorSchemeSeed: seed, brightness: Brightness.light),
          darkTheme: ThemeData(colorSchemeSeed: seed, brightness: Brightness.dark),
          // Null follows the phone, falling back to English.
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const HomeShell(),
        ),
      ),
    );
  }
}
