import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'widgets/bus_map.dart';

class LocationResult {
  const LocationResult(this.position, [this.problem]);

  /// Null when the position is unavailable or far from Salamanca.
  final LatLng? position;

  /// Human-readable reason when [position] is null.
  final String? problem;
}

const _distance = Distance();

/// Gets the device position, asking for permission if needed.
Future<LocationResult> locateUser() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const LocationResult(null, 'Location services are turned off');
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
      return const LocationResult(null, 'Location permission was denied');
    }
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    final point = LatLng(pos.latitude, pos.longitude);
    if (_distance(point, salamancaCenter) > 25000) {
      return const LocationResult(null, 'You seem to be outside Salamanca');
    }
    return LocationResult(point);
  } catch (_) {
    return const LocationResult(null, 'Could not get your location');
  }
}

double distanceMeters(LatLng a, LatLng b) => _distance(a, b);
