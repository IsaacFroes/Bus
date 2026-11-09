import 'package:flutter/material.dart';

import '../api.dart';
import '../app_state.dart';

class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actions = const [],
  });

  final IconData icon;
  final String title;
  final String? message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline),
                textAlign: TextAlign.center,
              ),
            ],
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 20),
              Wrap(spacing: 12, runSpacing: 8, alignment: WrapAlignment.center, children: actions),
            ],
          ],
        ),
      ),
    );
  }
}

/// Keeps lists at a comfortable reading width on desktop windows.
class ReadableWidth extends StatelessWidget {
  const ReadableWidth({super.key, required this.child, this.maxWidth = 760});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return MessageView(
      icon: Icons.cloud_off,
      title: 'Could not load bus data',
      message: '$error',
      actions: [FilledButton.tonal(onPressed: onRetry, child: const Text('Retry'))],
    );
  }
}

/// Shows a spinner or error until the line/stop catalog is available.
class CatalogGate extends StatelessWidget {
  const CatalogGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (app.stops.isNotEmpty) return child;
    if (app.loadingCatalog) return const Center(child: CircularProgressIndicator());
    return ErrorView(
      error: app.catalogError ?? BusApiException('No stops available right now'),
      onRetry: app.refreshCatalog,
    );
  }
}

/// Shown while the bus server sends no data (an outage on its side), so empty
/// arrivals aren't mistaken for "no buses".
class ServerOutageNotice extends StatelessWidget {
  const ServerOutageNotice({super.key});

  @override
  Widget build(BuildContext context) {
    if (!AppScope.of(context).serverEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.errorContainer,
      child: ListTile(
        dense: true,
        leading: Icon(Icons.cloud_off, color: scheme.onErrorContainer),
        title: Text(
          "The bus server isn't sending live data right now",
          style: TextStyle(color: scheme.onErrorContainer, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          'Lines, stops and timetables still work. Arrival times come back when the server does.',
          style: TextStyle(color: scheme.onErrorContainer),
        ),
      ),
    );
  }
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.stopRef});

  final String stopRef;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final fav = app.isFavorite(stopRef);
    return IconButton(
      tooltip: fav ? 'Remove from favorites' : 'Add to favorites',
      icon: Icon(fav ? Icons.star_rounded : Icons.star_outline_rounded,
          color: fav ? Colors.amber.shade600 : null),
      onPressed: () => app.toggleFavorite(stopRef),
    );
  }
}
