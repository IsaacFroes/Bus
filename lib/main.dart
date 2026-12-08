import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_state.dart';
import 'favorites_widget.dart';
import 'i18n.dart';
import 'screens/home_shell.dart';
import 'screens/stop_page.dart';

final _navigator = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(bundledLicenses);
  final state = AppState();
  await state.loadLocal();
  state.refreshCatalog();
  if (state.autoUpdate) state.checkForUpdates();
  runApp(SalamancaBusApp(state: state));

  // A followed bus's notification opens its stop, unless it's already showing:
  // in the tab showing, or over a dialog or sheet if one is open.
  void open(String stopRef) {
    final root = _navigator.currentState;
    if (root == null) return;
    final navigator = root.canPop() ? root : HomeShell.tabNavigator ?? root;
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

/// Licences of what the app bundles besides packages: fonts, drawings and
/// map data.
Stream<LicenseEntry> bundledLicenses() async* {
  for (final (packages, file) in [
    (['Rye font'], 'Rye-OFL.txt'),
    (['IM FELL English font'], 'IMFellEnglish-OFL.txt'),
    (['Orbitron font'], 'Orbitron-OFL.txt'),
    (['Exo 2 font'], 'Exo2-OFL.txt'),
    (['Pixelify Sans font'], 'PixelifySans-OFL.txt'),
    (['Press Start 2P font'], 'PressStart2P-OFL.txt'),
    (['VT323 font'], 'VT323-OFL.txt'),
    (['Chakra Petch font'], 'ChakraPetch-OFL.txt'),
    (['Share Tech Mono font'], 'ShareTechMono-OFL.txt'),
    (['Nunito font'], 'Nunito-OFL.txt'),
    (['Fredoka font'], 'Fredoka-OFL.txt'),
    (['Cinzel font'], 'Cinzel-OFL.txt'),
    (['Mountains of Christmas font'], 'MountainsOfChristmas-Apache.txt'),
    (['Creepster font'], 'Creepster-OFL.txt'),
    (['Almendra font'], 'Almendra-OFL.txt'),
    (['Noto Emoji drawings'], 'NotoEmoji-OFL.txt'),
  ]) {
    yield LicenseEntryWithLineBreaks(packages, await rootBundle.loadString('assets/licenses/$file'));
  }
  yield const LicenseEntryWithLineBreaks(
    ['OpenStreetMap map data'],
    'Map data © OpenStreetMap contributors, available under the Open Database Licence '
    '(https://opendatacommons.org/licenses/odbl/). https://www.openstreetmap.org/copyright',
  );
}

class SalamancaBusApp extends StatelessWidget {
  const SalamancaBusApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      // Only a language or look change rebuilds the app root.
      child: ListenableBuilder(
        listenable: Listenable.merge([state.locale, state.look]),
        builder: (context, _) => MaterialApp(
          title: 'Buses de Salamanca',
          navigatorKey: _navigator,
          debugShowCheckedModeBanner: false,
          theme: state.look.value.theme(Brightness.light),
          darkTheme: state.look.value.theme(Brightness.dark),
          themeMode: switch (state.look.value.brightness) {
            null => ThemeMode.system,
            Brightness.light => ThemeMode.light,
            Brightness.dark => ThemeMode.dark,
          },
          // Null follows the phone, falling back to English.
          locale: state.locale.value,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          // Keeps the home screen widget's favorites and texts up to date.
          builder: (context, child) => FavoritesWidgetSync(child: child!),
          home: const HomeShell(),
        ),
      ),
    );
  }
}
