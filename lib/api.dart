import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'l10n/app_localizations.dart';
import 'models.dart';

enum BusApiError { timeout, offline, server, noData, noStops }

class BusApiException implements Exception {
  BusApiException(this.kind, {this.statusCode});

  final BusApiError kind;
  final int? statusCode;

  /// For people, in the app's language.
  String describe(AppLocalizations t) => switch (kind) {
        BusApiError.timeout => t.errTimeout,
        BusApiError.offline => t.errOffline,
        BusApiError.server => t.errServer(statusCode ?? 0),
        BusApiError.noData => t.errNoData,
        BusApiError.noStops => t.errNoStops,
      };

  @override
  String toString() => 'BusApiException(${kind.name}${statusCode == null ? '' : ', $statusCode'})';
}

/// [error] for people: an API problem in words, anything else as it is.
String describeError(AppLocalizations t, Object error) =>
    error is BusApiException ? error.describe(t) : '$error';

/// Client for the JSON API behind salamancadetransportes.com.
///
/// The endpoints are undocumented; they are the ones the operator's own
/// website uses for its live arrivals and real-time map.
class BusApi {
  BusApi({http.Client? client}) : _client = client ?? http.Client();

  static const baseUrl = 'https://salamancadetransportes.com';

  /// How far ahead arrivals reach, in minutes: buses due later aren't
  /// listed, though they're on the road (about 30 minutes since late 2026;
  /// up to an hour before). The stops' own screens look further ahead.
  static const arrivalsHorizonMinutes = 30;
  static const _timeout = Duration(seconds: 15);

  final http.Client _client;

  Future<dynamic> _get(String path, [Map<String, String>? query]) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final http.Response res;
    try {
      res = await _client.get(uri, headers: const {
        'Accept': 'application/json',
        'User-Agent': 'SalamancaBus/1.0',
      }).timeout(_timeout);
    } on TimeoutException {
      throw BusApiException(BusApiError.timeout);
    } catch (_) {
      throw BusApiException(BusApiError.offline);
    }
    if (res.statusCode != 200) {
      throw BusApiException(BusApiError.server, statusCode: res.statusCode);
    }
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  List<Map<String, dynamic>> _data(dynamic body) =>
      [for (final e in (body is Map ? body['data'] as List? : null) ?? const []) e as Map<String, dynamic>];

  Future<List<BusLine>> fetchLines() async =>
      _data(await _get('/api/siri/lines')).map(BusLine.fromJson).toList();

  Future<List<BusStop>> fetchStops({String? line}) async =>
      _data(await _get('/api/siri/stops', line == null ? null : {'line': line}))
          .map(BusStop.fromJson)
          .toList();

  /// Upcoming arrivals at [stop], soonest first.
  Future<List<Arrival>> fetchArrivals(String stop, {String? line}) async {
    final list = _data(await _get('/api/siri/arrivals', {
      'stop': stop,
      'line': ?line,
    })).map(Arrival.tryParse).whereType<Arrival>().toList();
    list.sort((a, b) => a.expected.compareTo(b.expected));
    return list;
  }

  Future<List<Vehicle>> fetchVehicles({String? line}) async =>
      _data(await _get('/api/siri/positions', line == null ? null : {'line': line}))
          .map(Vehicle.tryParse)
          .whereType<Vehicle>()
          .toList();

  Future<LineRoute> fetchRoute(String line) async {
    final body = await _get('/routes/line-$line.json');
    return LineRoute.fromJson(line, body as Map<String, dynamic>);
  }
}
