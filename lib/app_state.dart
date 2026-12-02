import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'l10n/app_localizations.dart';
import 'bus_tracker.dart';
import 'follow.dart';
import 'location.dart';
import 'metro.dart';
import 'models.dart';
import 'schedule.dart';

/// App-wide state: the line/stop catalog and the user's favorite stops.
class AppState extends ChangeNotifier {
  AppState({BusApi? api, BusFollower? follower})
      : api = api ?? BusApi(),
        follower = follower ?? BusFollower() {
    this.follower.addListener(notifyListeners);
  }

  static const _kFavorites = 'favorites';
  static const _kCatalog = 'catalog';
  static const _kNorthLocked = 'northLocked';
  static const _kLanguage = 'language';
  static const _kShowSchedule = 'showSchedule';

  /// Languages the app speaks, besides following the phone ('system').
  static const languages = ['en', 'es', 'pt'];

  final BusApi api;
  SharedPreferences? _prefs;

  /// Buses followed in the notification tray (Android).
  final BusFollower follower;

  List<BusLine> lines = const [];
  List<BusStop> stops = const [];
  Map<String, BusStop> _stopsByRef = const {};
  Map<String, BusLine> _linesByRef = const {};
  bool loadingCatalog = true;
  Object? catalogError;

  /// The server answered but sent no lines or stops: an outage on its side,
  /// so live arrivals and positions are probably empty too.
  bool serverEmpty = false;
  Future<void>? _refreshingCatalog;

  List<String> _favorites = [];
  final Map<String, Future<LineRoute>> _routes = {};
  final Map<String, LineRoute> _loadedRoutes = {};

  /// Where buses are between live updates, shared by every map.
  late final buses = BusTracker(routeOf: (line) {
    final loaded = _loadedRoutes[line];
    if (loaded == null) route(line).ignore();
    return loaded;
  });

  /// Keeps every map north-up (rotation gestures off).
  bool northLocked = true;

  void setNorthLocked(bool value) {
    northLocked = value;
    _prefs?.setBool(_kNorthLocked, value);
    notifyListeners();
  }

  /// 'system' to follow the phone, or one of [languages].
  String language = 'system';

  /// The chosen language, or null to follow the phone; the app root listens
  /// to just this.
  final locale = ValueNotifier<Locale?>(null);

  void setLanguage(String value) {
    language = value;
    locale.value = value == 'system' ? null : Locale(value);
    _prefs?.setString(_kLanguage, value);
    notifyListeners();
  }

  /// Whether stop lists add timetabled buses (Settings).
  bool showSchedule = true;

  void setShowSchedule(bool value) {
    showSchedule = value;
    _prefs?.setBool(_kShowSchedule, value);
    notifyListeners();
  }

  /// The city buses' official timetable, bundled with the app; null if it's
  /// missing or unreadable.
  BusSchedule? schedule;

  /// How far ahead scheduled times are added to a stop's live arrivals.
  static const scheduleWindow = Duration(minutes: 90);

  bool get hasScheduleToday => showSchedule && (schedule?.covers(DateTime.now()) ?? false);

  /// Live buses seen at each stop lately, so a trip that has passed doesn't
  /// come back as a scheduled one once it drops out of the live list.
  final Map<String, Map<String, (Arrival, DateTime)>> _seenLive = {};

  /// How far ahead a stop's list reaches, in minutes.
  int get lookAheadMinutes => hasScheduleToday ? scheduleWindow.inMinutes : BusApi.arrivalsHorizonMinutes;

  /// [live] arrivals at [stopRef] (optionally only [line]'s) plus timetabled
  /// buses that aren't live: further ahead than the live feed reaches, or not
  /// tracked yet. During a server outage these are all there is.
  List<Arrival> withSchedule(String stopRef, List<Arrival> live, {String? line}) {
    final timetable = schedule;
    if (timetable == null || !showSchedule) return live;
    final now = DateTime.now();
    final seen = _seenLive.putIfAbsent(stopRef, () => {});
    seen.removeWhere((_, entry) => now.difference(entry.$2) > const Duration(hours: 3));
    for (final a in live) {
      if (a.aimed != null) seen['${a.lineRef}|${a.aimed}'] = (a, now);
    }
    final scheduled = [
      for (final a in timetable.at(stopRef, now, now.add(scheduleWindow)))
        if (line == null || a.lineRef == line) a,
    ];
    return mergeSchedule(live, scheduled, seen: [for (final e in seen.values) e.$1], now: now);
  }

  /// Metropolitan lines (scheduled only), bundled with the app.
  List<MetroLine> metroLines = const [];
  List<MetroStopPlace> metroStops = const [];
  MetroLine? metroLine(String id) => metroLines.where((l) => l.id == id).firstOrNull;

  /// City line directions, bundled with the app.
  Map<String, List<CityDirection>> _directions = const {};
  Map<String, List<CityDirection>> _directionsAtStop = const {};

  List<CityDirection> directions(String lineRef) => _directions[lineRef] ?? const [];

  /// Each line serving [stopRef] with where it's heading from there, e.g.
  /// (10, "Vistahermosa"); null when the direction isn't known.
  List<(String, String?)> destinationsAt(String stopRef) {
    final stop = this.stop(stopRef);
    if (stop == null) return const [];
    final known = _directionsAtStop[stopRef] ?? const [];
    return [
      for (final line in stop.regularLines)
        if (known.where((d) => d.lineRef == line).toList() case final dirs when dirs.isNotEmpty)
          for (final dest in {for (final d in dirs) d.destination}) (line, dest)
        else
          (line, null),
    ];
  }

  /// Last known device position (GPS only, never a point picked on a map).
  LatLng? userLocation;
  Future<LocationResult>? _locating;

  Future<LocationResult> locate() {
    return _locating ??= locateUser().then((result) {
      _locating = null;
      if (result.position != null) {
        userLocation = result.position;
        notifyListeners();
      }
      return result;
    });
  }

  List<String> get favoriteRefs => List.unmodifiable(_favorites);
  bool isFavorite(String stopRef) => _favorites.contains(stopRef);
  BusStop? stop(String ref) => _stopsByRef[ref];
  BusLine? line(String ref) => _linesByRef[ref];

  /// Loads favorites and the cached catalog so the UI can start offline.
  Future<void> loadLocal() async {
    _prefs = await SharedPreferences.getInstance();
    _favorites = _prefs!.getStringList(_kFavorites) ?? [];
    northLocked = _prefs!.getBool(_kNorthLocked) ?? true;
    language = _prefs!.getString(_kLanguage) ?? 'system';
    if (language != 'system') locale.value = Locale(language);
    showSchedule = _prefs!.getBool(_kShowSchedule) ?? true;
    metroLines = MetroLine.parseAll(await rootBundle.loadString('assets/metro.json'));
    metroStops = MetroStopPlace.index(metroLines);
    _directions = CityDirection.parseAll(
        jsonDecode(await rootBundle.loadString('assets/city_directions.json')) as Map<String, dynamic>);
    final atStop = <String, List<CityDirection>>{};
    for (final dirs in _directions.values) {
      for (final d in dirs) {
        for (final s in d.stops) {
          atStop.putIfAbsent(s, () => []).add(d);
        }
      }
    }
    _directionsAtStop = atStop;
    try {
      schedule = BusSchedule.parse(await rootBundle.loadString('assets/schedule.json'));
    } catch (_) {
      // No timetable: stops show live arrivals only.
    }
    // The catalog bundled with the app, so it starts even when the server has
    // nothing, then the last one downloaded.
    _loadCatalog(await rootBundle.loadString('assets/catalog.json'));
    final cached = _prefs!.getString(_kCatalog);
    if (cached != null) _loadCatalog(cached);
    loadingCatalog = stops.isEmpty;
  }

  /// Uses the catalog in [json] unless it's unreadable or empty.
  void _loadCatalog(String json) {
    try {
      final j = jsonDecode(json) as Map<String, dynamic>;
      final newLines = [for (final l in j['lines'] as List) BusLine.fromJson(l)];
      final newStops = [for (final s in j['stops'] as List) BusStop.fromJson(s)];
      if (newLines.isNotEmpty && newStops.isNotEmpty) _setCatalog(newLines, newStops);
    } catch (_) {
      // Corrupt: keep what we have; the network refresh will replace it.
    }
  }

  /// Downloads the line and stop catalog. Calls made while one is running
  /// share it.
  Future<void> refreshCatalog() => _refreshingCatalog ??= _refreshCatalog().whenComplete(() => _refreshingCatalog = null);

  Future<void> _refreshCatalog() async {
    if (stops.isEmpty) {
      loadingCatalog = true;
      catalogError = null;
      notifyListeners();
    }
    try {
      final (newLines, newStops) = await (api.fetchLines(), api.fetchStops()).wait;
      if (newLines.isEmpty || newStops.isEmpty) {
        // An outage on the server's side, not a city without buses: keep the
        // catalog we have rather than replacing it with nothing.
        serverEmpty = true;
        if (stops.isEmpty) catalogError = BusApiException(BusApiError.noData);
      } else {
        serverEmpty = false;
        _setCatalog(newLines, newStops);
        catalogError = null;
        await _prefs?.setString(
          _kCatalog,
          jsonEncode({
            'lines': [for (final l in newLines) l.toJson()],
            'stops': [for (final s in newStops) s.toJson()],
          }),
        );
      }
    } catch (e) {
      // Keep showing cached data if we have it.
      if (stops.isEmpty) catalogError = e is ParallelWaitError ? e.errors.$1 ?? e.errors.$2 : e;
    }
    loadingCatalog = false;
    notifyListeners();
  }

  /// While the server sends nothing, checks whether it's back; screens call
  /// this when they refresh.
  void recheckServer() {
    if (serverEmpty) refreshCatalog();
  }

  void _setCatalog(List<BusLine> newLines, List<BusStop> newStops) {
    newLines.sort((a, b) => compareLineRefs(a.ref, b.ref));
    lines = newLines;
    stops = newStops;
    _linesByRef = {for (final l in newLines) l.ref: l};
    _stopsByRef = {for (final s in newStops) s.ref: s};
  }

  void toggleFavorite(String stopRef) {
    if (!_favorites.remove(stopRef)) _favorites.add(stopRef);
    _saveFavorites();
  }

  void insertFavorite(int index, String stopRef) {
    _favorites.remove(stopRef);
    _favorites.insert(index.clamp(0, _favorites.length), stopRef);
    _saveFavorites();
  }

  /// [newIndex] is the position after removing the item at [oldIndex].
  void reorderFavorite(int oldIndex, int newIndex) {
    _favorites.insert(newIndex, _favorites.removeAt(oldIndex));
    _saveFavorites();
  }

  /// Favorites as text to share, e.g. "Buses de Salamanca favorites: 39, 101".
  String exportFavorites(AppLocalizations t) => t.favoritesExportText(_favorites.join(', '));

  /// The known stop numbers in [text], in order and without repeats; reads
  /// what [exportFavorites] writes, or any list of numbers.
  List<String> parseFavorites(String text) => {
        for (final m in RegExp(r'\d+').allMatches(text))
          if (_stopsByRef.containsKey(m[0])) m[0]!,
      }.toList();

  /// Adds [refs] after the current favorites, or replaces them.
  void importFavorites(List<String> refs, {required bool replace}) {
    if (replace) _favorites.clear();
    for (final ref in refs) {
      if (!_favorites.contains(ref)) _favorites.add(ref);
    }
    _saveFavorites();
  }

  void _saveFavorites() {
    _prefs?.setStringList(_kFavorites, _favorites);
    notifyListeners();
  }

  /// Route shape and ordered stops for a line, cached for the session.
  ///
  /// Falls back to the unordered stop list when no shape is published.
  Future<LineRoute> route(String lineRef) {
    final cached = _routes[lineRef];
    if (cached != null) return cached;
    final future = _loadRoute(lineRef);
    _routes[lineRef] = future;
    // Don't cache failures, so a retry hits the network again.
    future.then<void>((r) => _loadedRoutes[lineRef] = r, onError: (Object _) {
      _routes.remove(lineRef);
    });
    return future;
  }

  Future<LineRoute> _loadRoute(String lineRef) async {
    try {
      return await api.fetchRoute(lineRef);
    } on BusApiException catch (e) {
      if (e.statusCode != 404) rethrow;
      final lineStops = await api.fetchStops(line: lineRef);
      return LineRoute(lineRef: lineRef, path: const [], stops: [
        for (final s in lineStops) RouteStop(ref: s.ref, name: s.name, position: s.position),
      ]);
    }
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context, {bool listen = true}) {
    final scope = listen
        ? context.dependOnInheritedWidgetOfExactType<AppScope>()
        : context.getInheritedWidgetOfExactType<AppScope>();
    return scope!.notifier!;
  }
}
