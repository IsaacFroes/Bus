import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

class BusApiException implements Exception {
  BusApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Client for the JSON API behind salamancadetransportes.com.
///
/// The endpoints are undocumented; they are the ones the operator's own
/// website uses for its live arrivals and real-time map.
class BusApi {
  BusApi({http.Client? client}) : _client = client ?? http.Client();

  static const baseUrl = 'https://salamancadetransportes.com';

  /// How far ahead arrivals reach: buses due later aren't listed, though
  /// they're on the road (about 30 minutes since late 2026; up to an hour
  /// before). The stops' own screens look further ahead.
  static const arrivalsHorizon = '30 min';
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
      throw BusApiException('The server took too long to respond');
    } catch (_) {
      throw BusApiException('No connection to the bus server');
    }
    if (res.statusCode != 200) {
      throw BusApiException('Server error (${res.statusCode})', statusCode: res.statusCode);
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
