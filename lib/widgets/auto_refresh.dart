import 'dart:async';

import 'package:flutter/widgets.dart';

/// Periodically calls [refresh] while [refreshActive] is true and the app is
/// visible. Call [syncAutoRefresh] whenever [refreshActive] may have changed.
mixin AutoRefresh<T extends StatefulWidget> on State<T> {
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;
  bool _visible = true;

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
      if (visible && refreshActive) refresh();
      syncAutoRefresh();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (refreshActive) refresh();
      syncAutoRefresh();
    });
  }

  void syncAutoRefresh() {
    final run = refreshActive && _visible;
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
