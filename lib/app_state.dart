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
import 'themes/app_look.dart';
import 'updates.dart';

/// App-wide state: the line/stop catalog and the user's favorite stops.
class AppState extends ChangeNotifier {
  AppState({BusApi? api, BusFollower? follower, AppUpdates? updates, DateTime Function()? clock})
      : api = api ?? BusApi(),
        follower = follower ?? BusFollower(),
        updates = updates ?? AppUpdates(),
        clock = clock ?? DateTime.now {
    this.follower.addListener(notifyListeners);
    this.updates.addListener(notifyListeners);
  }

  static const _kFavorites = 'favorites';
  static const _kCatalog = 'catalog';
  static const _kNorthLocked = 'northLocked';
  static const _kLanguage = 'language';
  static const _kLook = 'look';
  static const _kShowSchedule = 'showSchedule';
  static const _kAutoUpdate = 'autoUpdate';
  static const _kAnimations = 'animations';
  static const _kUpdateDismissed = 'updateDismissed';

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

  /// The app's look ([AppLook.id]); the app root listens to it.
  final look = ValueNotifier<AppLook>(AppLook.all.first);

  void setLook(AppLook value) {
    look.value = value;
    _prefs?.setString(_kLook, value.id);
    notifyListeners();
  }

  /// New versions of the app (Android installs them itself).
  final AppUpdates updates;

  /// Whether to look for a new version at every start (Settings).
  bool autoUpdate = true;

  void setAutoUpdate(bool value) {
    autoUpdate = value;
    _prefs?.setBool(_kAutoUpdate, value);
    notifyListeners();
    if (value) checkForUpdates();
  }

  /// Looks for a new version, at start when [autoUpdate] is on.
  Future<void> checkForUpdates() async {
    if (updates.supported) await updates.check();
  }

  /// Hides the notice about [AppUpdates.latest] for a day.
  void dismissUpdate() {
    final version = updates.latest?.version;
    if (version == null) return;
    _prefs?.setString(_kUpdateDismissed, '$version|${clock().toIso8601String()}');
    notifyListeners();
  }

  /// Whether to show the update notice above the tabs: while it installs,
  /// and while a new version is available or failed to install (unless put
  /// off for a day).
  bool get showUpdateBanner {
    switch (updates.status) {
      case UpdateStatus.downloading || UpdateStatus.installing:
        return true;
      case UpdateStatus.available || UpdateStatus.failed:
        final dismissed = (_prefs?.getString(_kUpdateDismissed) ?? '').split('|');
        final when = dismissed.length == 2 ? DateTime.tryParse(dismissed[1]) : null;
        return !(dismissed[0] == updates.latest?.version &&
            when != null &&
            clock().difference(when) < const Duration(days: 1));
      default:
        return false;
    }
  }

  /// Whether maps move: snow, leaves, bobbing buses (Settings). The phone's
  /// own "remove animations" stops them too.
  bool animations = true;

  void setAnimations(bool value) {
    animations = value;
    _prefs?.setBool(_kAnimations, value);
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

  /// The time, for the timetable (tests set it).
  final DateTime Function() clock;

  bool get hasScheduleToday => showSchedule && (schedule?.covers(clock()) ?? false);

  /// Trips seen going past each stop lately ("line|timetabled time" -> the
  /// trip, and when it was seen), so they don't come back as scheduled buses
  /// once they leave the live list.
  final Map<String, Map<String, (Arrival, DateTime)>> _passed = {};

  /// Arrivals at stops further along ([checkPassed]) by "stop|line", kept for
  /// 30 seconds and shared by the stops before them.
  final Map<String, (DateTime, Future<List<Arrival>>)> _listsAhead = {};

  Map<String, (Arrival, DateTime)> _passedAt(String stopRef, DateTime now) {
    final passed = _passed.putIfAbsent(stopRef, () => {});
    passed.removeWhere((_, entry) => now.difference(entry.$2) > const Duration(hours: 3));
    return passed;
  }

  /// Whether a live bus is close enough that, once it leaves the list, it
  /// has gone past the stop: the feed lists buses until they reach it (and a
  /// moment after, at a negative distance).
  static bool _reached(Arrival a, DateTime now) {
    final d = a.distanceMeters;
    return d != null ? d <= 300 : !a.expected.isAfter(now.add(const Duration(minutes: 1)));
  }

  /// How far ahead a stop's list reaches, in minutes.
  int get lookAheadMinutes => hasScheduleToday ? scheduleWindow.inMinutes : BusApi.arrivalsHorizonMinutes;

  /// How long a bus that went by stays in its stop's list, as gone.
  static const passedShown = Duration(minutes: 5);

  /// What a stop's list shows, from its [live] arrivals (optionally only
  /// [line]'s): buses that went by in the last [passedShown] (first, as
  /// [Arrival.passed]), the live ones still coming, and timetabled buses that
  /// aren't live: further ahead than the live feed reaches, or not tracked
  /// yet. During a server outage the timetable is all there is.
  List<Arrival> arrivalsAt(String stopRef, List<Arrival> live, {String? line}) {
    final now = clock();
    final passed = _passedAt(stopRef, now);
    for (final a in live) {
      if (a.aimed != null && _reached(a, now)) passed['${a.lineRef}|${a.aimed}'] = (a, now);
    }
    // The feed keeps a bus for a moment after it leaves, behind the stop.
    final coming = [for (final a in live) if ((a.distanceMeters ?? 0) >= -20) a];
    final timetable = schedule;
    final ahead = timetable == null || !showSchedule
        ? coming
        : mergeSchedule(
            coming,
            [
              for (final a in timetable.at(stopRef, now, now.add(scheduleWindow)))
                if (line == null || a.lineRef == line) a,
            ],
            passed: [for (final e in passed.values) e.$1],
            now: now,
          );
    return [..._wentBy(passed, coming, now, line), ...ahead];
  }

  /// The last bus per line and destination that went by in the last
  /// [passedShown], as [Arrival.passed].
  List<Arrival> _wentBy(Map<String, (Arrival, DateTime)> passed, List<Arrival> coming, DateTime now, String? line) {
    final latest = <String, Arrival>{};
    for (final (trip, at) in passed.values) {
      if (now.difference(at) > passedShown || (line != null && trip.lineRef != line)) continue;
      if (_sameTrip(trip, coming)) continue;
      final shown = latest[trip.directionKey];
      if (shown == null || at.isAfter(shown.expected)) latest[trip.directionKey] = trip.wentBy(at);
    }
    return latest.values.toList()..sort((a, b) => a.expected.compareTo(b.expected));
  }

  /// Whether [trips] has [trip]'s line timetabled within 2 minutes of it.
  static bool _sameTrip(Arrival trip, Iterable<Arrival> trips) => trips.any((b) =>
      b.lineRef == trip.lineRef &&
      b.aimed != null &&
      trip.aimed != null &&
      b.aimed!.difference(trip.aimed!).inSeconds.abs() <= 120);

  /// Looks for timetabled buses due at [stopRef] within [earlyMargin] that
  /// aren't in its [live] list because they already went by, early: a stop
  /// up to that far along their route ([BusSchedule.ahead]) lists them
  /// closer to it than [stopRef] is. One request per line (optionally only
  /// [line]), and only while such a bus is due or just was. [arrivalsAt] then
  /// shows them as gone.
  Future<void> checkPassed(String stopRef, List<Arrival> live, {String? line}) async {
    final timetable = schedule;
    if (timetable == null || !hasScheduleToday) return;
    final now = clock();
    final passed = _passedAt(stopRef, now);
    // Also ones timetabled a moment ago, to tell that they went by.
    final lines = {
      for (final s in timetable.at(stopRef, now.subtract(passedShown), now.add(earlyMargin)))
        if ((line == null || s.lineRef == line) &&
            !_sameTrip(s, live) &&
            !_sameTrip(s, [for (final e in passed.values) e.$1]))
          s.lineRef,
    };
    if (lines.isEmpty) return;
    await Future.wait([
      for (final ahead in timetable.ahead(stopRef))
        if (lines.contains(ahead.lineRef)) _checkAhead(timetable, stopRef, ahead, passed, now),
    ]);
  }

  Future<void> _checkAhead(
    BusSchedule timetable,
    String stopRef,
    StopAhead ahead,
    Map<String, (Arrival, DateTime)> passed,
    DateTime now,
  ) async {
    // Straight lines between consecutive stops are never longer than the
    // road, so a bus closer than this to the stop ahead is past [stopRef].
    double? gap;
    for (final path in ahead.paths) {
      var length = 0.0;
      for (var i = 0; i + 1 < path.length; i++) {
        final a = stop(path[i]), b = stop(path[i + 1]);
        if (a == null || b == null) return;
        length += distanceMeters(a.position, b.position);
      }
      if (gap == null || length < gap) gap = length;
    }
    if (gap == null) return;
    final List<Arrival> buses;
    try {
      buses = await _listAhead(ahead.stopRef, ahead.lineRef, now);
    } catch (_) {
      return; // Best effort: the timetable rules still apply without it.
    }
    for (final bus in buses) {
      final d = bus.distanceMeters, aimed = bus.aimed;
      if (d == null || aimed == null || d >= gap) continue;
      final time = timetable.earlierCall(bus.lineRef, stopRef, ahead.stopRef, aimed);
      if (time == null) continue;
      final trip = Arrival(
        lineRef: bus.lineRef,
        lineName: bus.lineName,
        expected: time,
        aimed: time,
        vehicleId: bus.vehicleId,
        directionName: bus.directionName,
      );
      // Seen going by already, at a better known time.
      if (_sameTrip(trip, [for (final e in passed.values) e.$1])) continue;
      // About when it went by: the share of the way to the stop ahead it has
      // covered, of the minutes the timetable gives that stretch.
      final share = (1 - d / gap).clamp(0.0, 1.0);
      passed['${bus.lineRef}|$time'] = (trip, now.subtract(aimed.difference(time) * share));
    }
  }

  Future<List<Arrival>> _listAhead(String stopRef, String line, DateTime now) {
    _listsAhead.removeWhere((_, entry) => now.difference(entry.$1) > const Duration(minutes: 1));
    final key = '$stopRef|$line';
    final cached = _listsAhead[key];
    if (cached != null && now.difference(cached.$1) < const Duration(seconds: 30)) return cached.$2;
    final future = api.fetchArrivals(stopRef, line: line);
    _listsAhead[key] = (now, future);
    future.then((_) {}, onError: (_) {
      if (identical(_listsAhead[key]?.$2, future)) _listsAhead.remove(key);
    });
    return future;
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
    look.value = AppLook.byId(_prefs!.getString(_kLook) ?? '');
    showSchedule = _prefs!.getBool(_kShowSchedule) ?? true;
    autoUpdate = _prefs!.getBool(_kAutoUpdate) ?? true;
    animations = _prefs!.getBool(_kAnimations) ?? true;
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
      String? corrections;
      try {
        corrections = await rootBundle.loadString('assets/schedule_corrections.json');
      } catch (_) {
        // Timetabled times as they are.
      }
      schedule = BusSchedule.parse(await rootBundle.loadString('assets/schedule.json'), corrections: corrections);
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
