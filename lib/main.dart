import 'package:flutter/material.dart';

import 'app_state.dart';
import 'screens/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.loadLocal();
  state.refreshCatalog();
  runApp(SalamancaBusApp(state: state));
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
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: seed, brightness: Brightness.light),
        darkTheme: ThemeData(colorSchemeSeed: seed, brightness: Brightness.dark),
        home: const HomeShell(),
      ),
    );
  }
}
