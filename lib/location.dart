import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'l10n/app_localizations.dart';
import 'widgets/bus_map.dart';

enum LocationProblem {
  servicesOff,
  denied,
  outside,
  failed;

  /// For people, in the app's language.
  String describe(AppLocalizations t) => switch (this) {
        servicesOff => t.locServicesOff,
        denied => t.locDenied,
        outside => t.locOutside,
        failed => t.locFailed,
      };
}

class LocationResult {
  const LocationResult(this.position, [this.problem]);

  /// Null when the position is unavailable or far from Salamanca.
  final LatLng? position;

  /// Why [position] is null.
  final LocationProblem? problem;
}

const _distance = Distance();

/// Gets the device position, asking for permission if needed.
Future<LocationResult> locateUser() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const LocationResult(null, LocationProblem.servicesOff);
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
      return const LocationResult(null, LocationProblem.denied);
    }
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    final point = LatLng(pos.latitude, pos.longitude);
    if (_distance(point, salamancaCenter) > 25000) {
      return const LocationResult(null, LocationProblem.outside);
    }
    return LocationResult(point);
  } catch (_) {
    return const LocationResult(null, LocationProblem.failed);
  }
}

double distanceMeters(LatLng a, LatLng b) => _distance(a, b);
