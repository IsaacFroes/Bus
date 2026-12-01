import 'package:flutter/material.dart';

import '../app_state.dart';
import '../format.dart';
import '../location.dart';
import '../models.dart';
import '../widgets/arrivals.dart';
import '../widgets/auto_refresh.dart';
import '../widgets/common.dart';
import 'stop_page.dart';
import 'stop_search.dart';

/// Favorite stops with the next buses of every line.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key, required this.active, required this.onBrowse});

  /// Whether this tab is visible; refreshing pauses otherwise.
  final bool active;

  /// Switches to another tab (1 = Nearby, 2 = Lines).
  final ValueChanged<int> onBrowse;

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> with AutoRefresh {
  final Map<String, List<Arrival>> _arrivals = {};
  final Map<String, Object> _errors = {};
  DateTime? _updated;
  bool _loading = false;

  @override
  Duration get refreshInterval => const Duration(seconds: 20);

  @override
  bool get refreshActive => widget.active;

  @override
  void didUpdateWidget(FavoritesScreen old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) refresh();
    syncAutoRefresh();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A stop was just added: fetch its arrivals without waiting for the timer.
    final refs = AppScope.of(context).favoriteRefs;
    if (refs.any((r) => !_arrivals.containsKey(r) && !_errors.containsKey(r))) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) refresh();
      });
    }
  }

  @override
  Future<void> refresh() async {
    final app = AppScope.of(context, listen: false);
    final refs = app.favoriteRefs;
    if (_loading || refs.isEmpty) return;
    app.recheckServer();
    // Best effort, for the distance to each stop; failures are silent here.
    if (app.userLocation == null) app.locate();
    setState(() => _loading = true);
    await Future.wait(refs.map((ref) async {
      try {
        _arrivals[ref] = await app.api.fetchArrivals(ref);
        _errors.remove(ref);
      } catch (e) {
        _errors[ref] = e;
      }
    }));
    if (!mounted) return;
    setState(() {
      _loading = false;
      _updated = DateTime.now();
    });
  }

  void _remove(AppState app, String ref) {
    final index = app.favoriteRefs.indexOf(ref);
    app.toggleFavorite(ref);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Removed ${app.stop(ref)?.name ?? 'stop $ref'}'),
        action: SnackBarAction(label: 'Undo', onPressed: () => app.insertFavorite(index, ref)),
        // Messages with an action stay until dismissed unless told otherwise.
        persist: false,
      ));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final refs = app.favoriteRefs;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Favorites'),
        actions: [
          const StopSearchButton(),
          if (refs.isNotEmpty)
            IconButton(tooltip: 'Refresh', onPressed: _loading ? null : refresh, icon: const Icon(Icons.refresh)),
        ],
        bottom: _loading
            ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator(minHeight: 2))
            : null,
      ),
      body: CatalogGate(
        child: refs.isEmpty
            ? MessageView(
                icon: Icons.star_outline_rounded,
                title: 'No favorite stops yet',
                message: 'Tap the star on any stop to see its next buses here.',
                actions: [
                  FilledButton.tonalIcon(
                    onPressed: () => widget.onBrowse(1),
                    icon: const Icon(Icons.near_me),
                    label: const Text('Stops nearby'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => widget.onBrowse(2),
                    icon: const Icon(Icons.route),
                    label: const Text('Browse lines'),
                  ),
                ],
              )
            : RefreshIndicator(
                onRefresh: refresh,
                child: ReadableWidth(child: ReorderableListView.builder(
                  buildDefaultDragHandles: false,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                  header: const ServerOutageNotice(),
                  itemCount: refs.length,
                  onReorderItem: app.reorderFavorite,
                  footer: _updated == null
                      ? null
                      : Padding(
                          key: const ValueKey('footer'),
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            'Updated ${formatClockSeconds(_updated!)} · refreshes every 20 s',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                          ),
                        ),
                  itemBuilder: (context, i) {
                    final ref = refs[i];
                    final stop = app.stop(ref);
                    final here = app.userLocation;
                    return _FavoriteCard(
                      key: ValueKey(ref),
                      index: i,
                      stop: stop,
                      distance: (stop != null && here != null) ? distanceMeters(here, stop.position) : null,
                      stopRef: ref,
                      arrivals: _arrivals[ref],
                      error: _errors[ref],
                      onRemove: () => _remove(app, ref),
                    );
                  },
                )),
              ),
      ),
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  const _FavoriteCard({
    super.key,
    required this.index,
    required this.stop,
    required this.distance,
    required this.stopRef,
    required this.arrivals,
    required this.error,
    required this.onRemove,
  });

  final int index;
  final BusStop? stop;

  /// Metres from the user to the stop, when the location is known.
  final double? distance;
  final String stopRef;
  final List<Arrival>? arrivals;
  final Object? error;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final regularLines = stop?.regularLines ?? const <String>[];

    Widget body;
    if (arrivals != null) {
      final app = AppScope.of(context);
      body = LineArrivalsList(
        // Live buses, plus timetabled ones the live feed doesn't list.
        arrivals: app.withSchedule(stopRef, arrivals!),
        servedLines: regularLines,
        now: DateTime.now(),
        horizon: app.lookAhead,
      );
    } else if (error != null) {
      body = Text('$error', style: TextStyle(color: theme.colorScheme.error));
    } else {
      body = const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator());
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openStop(context, stopRef),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 4, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(stop?.name ?? 'Stop $stopRef', style: theme.textTheme.titleMedium),
                    Text('Stop $stopRef', style: theme.textTheme.bodySmall),
                  ]),
                ),
                if (distance != null)
                  Text(formatDistance(distance!), style: theme.textTheme.bodyMedium),
                IconButton(
                  tooltip: 'Remove from favorites',
                  onPressed: onRemove,
                  icon: Icon(Icons.star_rounded, color: Colors.amber.shade600),
                ),
                ReorderableDragStartListener(
                  index: index,
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(Icons.drag_indicator),
                  ),
                ),
              ]),
              if (error != null && arrivals != null)
                Text('Update failed, showing older data',
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
              Padding(padding: const EdgeInsets.only(right: 12, top: 4), child: body),
            ],
          ),
        ),
      ),
    );
  }
}
