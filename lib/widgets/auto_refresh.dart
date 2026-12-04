import 'dart:async';

import 'package:flutter/widgets.dart';

/// Periodically calls [refresh] while [refreshActive] is true, the app is
/// visible and so is the widget: not in a tab that isn't showing, nor under
/// another page (where its tickers are off, see [TickerMode]). Coming back
/// into view, it refreshes at once. Call [syncAutoRefresh] whenever
/// [refreshActive] may have changed.
mixin AutoRefresh<T extends StatefulWidget> on State<T> {
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;
  bool _visible = true;
  bool _shown = true;

  /// Came into view while not active: refresh once it is.
  bool _catchUp = false;

  Duration get refreshInterval;
  bool get refreshActive => true;
  Future<void> refresh();

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (state) {
      final visible = state == AppLifecycleState.resumed || state == AppLifecycleState.inactive;
      if (visible == _visible) return;
      _visible = visible;
      if (visible && _shown && refreshActive) refresh();
      syncAutoRefresh();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (refreshActive) refresh();
      syncAutoRefresh();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shown = TickerMode.valuesOf(context).enabled;
    if (shown == _shown) return;
    _shown = shown;
    _catchUp = shown;
    syncAutoRefresh();
  }

  void syncAutoRefresh() {
    final run = refreshActive && _visible && _shown;
    if (run && _catchUp) {
      _catchUp = false;
      refresh();
    }
    if (run && _timer == null) {
      _timer = Timer.periodic(refreshInterval, (_) => refresh());
    } else if (!run) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }
}
