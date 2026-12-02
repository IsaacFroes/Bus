import 'package:flutter/material.dart';

import '../app_state.dart';
import '../i18n.dart';
import '../updates.dart';

/// A strip above the tabs about a new version of the app: available (Later,
/// Update), downloading, installing, or failed (Later, Update to try again).
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final updates = app.updates;
    final t = context.t;
    final colors = Theme.of(context).colorScheme;
    final busy = updates.status == UpdateStatus.downloading || updates.status == UpdateStatus.installing;
    final text = switch (updates.status) {
      UpdateStatus.downloading => t.updateDownloading((updates.progress * 100).round()),
      UpdateStatus.installing => t.updateInstalling,
      UpdateStatus.failed => t.updateFailed,
      _ => updates.needsPermission ? t.updateAllowInstalls : t.updateAvailable(updates.latest?.version ?? ''),
    };
    return Material(
      color: colors.secondaryContainer,
      child: SafeArea(
        bottom: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
            child: Row(children: [
              Icon(Icons.system_update, color: colors.onSecondaryContainer),
              const SizedBox(width: 12),
              Expanded(child: Text(text, style: TextStyle(color: colors.onSecondaryContainer))),
              if (!busy) ...[
                TextButton(onPressed: app.dismissUpdate, child: Text(t.updateLater)),
                FilledButton(onPressed: () => updates.install(t), child: Text(t.updateInstall)),
              ],
            ]),
          ),
          if (busy)
            LinearProgressIndicator(value: updates.status == UpdateStatus.downloading ? updates.progress : null),
        ]),
      ),
    );
  }
}

/// [child] with the [UpdateBanner] above it when there's news. The tree keeps
/// its shape either way, so the tabs below keep their state.
class WithUpdateBanner extends StatelessWidget {
  const WithUpdateBanner({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final show = AppScope.of(context).showUpdateBanner;
    return Column(children: [
      if (show) const UpdateBanner() else const SizedBox.shrink(),
      Expanded(child: MediaQuery.removePadding(context: context, removeTop: show, child: child)),
    ]);
  }
}
