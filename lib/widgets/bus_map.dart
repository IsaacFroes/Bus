import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'line_badge.dart';

/// Plaza Mayor, used as the default map centre.
const salamancaCenter = LatLng(40.96500, -5.66400);

/// OpenStreetMap serves tiles up to zoom 19; past that they are upscaled.
const _maxTileZoom = 19;

/// How far maps let the user zoom in (every MapOptions should use it).
const maxMapZoom = 20.0;

/// OpenStreetMap base map with attribution; layers go in [children].
class BusMap extends StatelessWidget {
  const BusMap({
    super.key,
    required this.options,
    required this.children,
    this.controller,
  });

  final MapOptions options;
  final List<Widget> children;
  final MapController? controller;

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: controller,
      options: options,
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.isaac.salamanca_bus',
          // Without this, zooming past 19 left a blank (white) map.
          maxNativeZoom: _maxTileZoom,
          tileBuilder: Theme.of(context).brightness == Brightness.dark ? darkModeTileBuilder : null,
        ),
        ...children,
        const SimpleAttributionWidget(source: Text('OpenStreetMap contributors')),
      ],
    );
  }
}

Marker stopMarker(LatLng point, {Color? color, bool selected = false, VoidCallback? onTap}) {
  final size = selected ? 22.0 : 16.0;
  return Marker(
    point: point,
    width: size + 12,
    height: size + 12,
    child: GestureDetector(
      onTap: onTap,
      child: Center(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: selected ? (color ?? Colors.blue) : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: color ?? Colors.blueGrey.shade700, width: 3),
            boxShadow: const [BoxShadow(blurRadius: 3, color: Colors.black26)],
          ),
        ),
      ),
    ),
  );
}

Marker busMarker(LatLng point, String lineRef) {
  return Marker(
    point: point,
    width: 52,
    height: 26,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: LineColors.of(lineRef),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black38)],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.directions_bus, size: 14, color: LineColors.onColor(lineRef)),
          const SizedBox(width: 2),
          Text(
            lineRef,
            style: TextStyle(
              color: LineColors.onColor(lineRef),
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    ),
  );
}

Marker userMarker(LatLng point, {bool manual = false}) {
  final color = manual ? Colors.deepOrange : Colors.blue;
  return Marker(
    point: point,
    width: 40,
    height: 40,
    child: Center(
      child: Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: [BoxShadow(blurRadius: 10, spreadRadius: 4, color: color.withValues(alpha: 0.35))],
        ),
      ),
    ),
  );
}
