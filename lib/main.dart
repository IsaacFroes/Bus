import 'package:flutter/material.dart';

import 'app_state.dart';
import 'screens/home_shell.dart';
import 'screens/stop_page.dart';

final _navigator = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.loadLocal();
  state.refreshCatalog();
  runApp(SalamancaBusApp(state: state));

  // A followed bus's notification opens its stop.
  void open(String stopRef) =>
      _navigator.currentState?.push(MaterialPageRoute<void>(builder: (_) => StopPage(stopRef: stopRef)));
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
      child: MaterialApp(
        title: 'Buses de Salamanca',
        navigatorKey: _navigator,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: seed, brightness: Brightness.light),
        darkTheme: ThemeData(colorSchemeSeed: seed, brightness: Brightness.dark),
        home: const HomeShell(),
      ),
    );
  }
}
