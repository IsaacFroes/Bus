import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app_state.dart';
import 'i18n.dart';
import 'widgets/line_badge.dart';

/// Keeps the Android home screen widget (FavoritesWidget on the Android
/// side) in step with the app: the favorite stops in order, their names,
/// the lines' colours and the texts in the app's language. The widget
/// fetches the arrivals itself.
class FavoritesWidgetSync extends StatefulWidget {
  const FavoritesWidgetSync({super.key, required this.child, this.channel});

  final Widget child;

  /// For tests; otherwise only on Android.
  final MethodChannel? channel;

  /// What the widget gets, as JSON.
  static String payload(AppState state, AppLocalizations t) {
    const n = 987654; // a number no text contains, swapped for the marker
    String number(String s) => s.replaceAll('$n', '§1');
    return jsonEncode({
      'stops': [
        for (final ref in state.favoriteRefs) {'ref': ref, 'name': state.stop(ref)?.name ?? ''},
      ],
      'colors': {for (final line in LineColors.lines) line: LineColors.of(line).toARGB32()},
      'labels': {
        'title': t.tabFavorites,
        'refresh': t.refresh,
        'updated': t.widgetUpdated('§1'),
        'offline': t.errOffline,
        'noFavorites': t.noFavoritesBody,
        'noBuses': t.noBusesIn(number(t.minutesSpan(n))),
        'stop': t.stopNumber('§1'),
        'atStop': t.atTheStop,
        'arriving': t.etaArriving,
        'inMin': number(t.etaIn(n)),
        'atTime': t.etaAt('§1'),
        'then': t.thenEta('§1'),
        'away': t.away('§1'),
        'pickTitle': t.widgetPickTitle,
        'allFavorites': t.widgetAllFavorites,
        'ok': t.ok,
        'cancel': t.cancel,
        'oftenNote': t.widgetOftenNote,
        'allow': t.widgetAllow,
      },
    });
  }

  @override
  State<FavoritesWidgetSync> createState() => _FavoritesWidgetSyncState();
}

class _FavoritesWidgetSyncState extends State<FavoritesWidgetSync> {
  String? _sent;

  MethodChannel? get _channel =>
      widget.channel ?? (!kIsWeb && Platform.isAndroid ? const MethodChannel('salamanca_bus/widget') : null);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Favorites, stop names (the catalog) or the language changed.
    final channel = _channel;
    if (channel == null) return;
    final data = FavoritesWidgetSync.payload(AppScope.of(context), context.t);
    if (data == _sent) return;
    _sent = data;
    channel.invokeMethod<void>('save', data).catchError((Object _) {});
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
