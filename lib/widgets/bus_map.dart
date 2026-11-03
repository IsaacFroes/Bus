import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../app_state.dart';
import 'line_badge.dart';

/// Plaza Mayor, used as the default map centre.
const salamancaCenter = LatLng(40.96500, -5.66400);

/// OpenStreetMap serves tiles up to zoom 19; past that they are upscaled.
const _maxTileZoom = 19;

/// How far maps let the user zoom in (every MapOptions should use it).
const maxMapZoom = 20.0;

/// OpenStreetMap base map with attribution and a north button; layers go in
/// [children].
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

  /// [options] with rotation gestures switched off when the user has locked
  /// maps north-up.
  static MapOptions _withRotation(MapOptions o, {required bool allowed}) => MapOptions(
        initialCenter: o.initialCenter,
        initialZoom: o.initialZoom,
        initialRotation: allowed ? o.initialRotation : 0,
        initialCameraFit: o.initialCameraFit,
        cameraConstraint: o.cameraConstraint,
        interactionOptions: InteractionOptions(
          flags: allowed ? o.interactionOptions.flags : o.interactionOptions.flags & ~InteractiveFlag.rotate,
        ),
        minZoom: o.minZoom,
        maxZoom: o.maxZoom,
        backgroundColor: o.backgroundColor,
        onTap: o.onTap,
        onLongPress: o.onLongPress,
        onPositionChanged: o.onPositionChanged,
        onMapEvent: o.onMapEvent,
        onMapReady: o.onMapReady,
        keepAlive: o.keepAlive,
      );

  @override
  Widget build(BuildContext context) {
    final locked = AppScope.of(context).northLocked;
    return FlutterMap(
      mapController: controller,
      options: _withRotation(options, allowed: !locked),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.isaac.salamanca_bus',
          // Without this, zooming past 19 left a blank (white) map.
          maxNativeZoom: _maxTileZoom,
          tileBuilder: Theme.of(context).brightness == Brightness.dark ? darkModeTileBuilder : null,
        ),
        ...children,
        const _NorthButton(),
        const SimpleAttributionWidget(source: Text('OpenStreetMap contributors')),
      ],
    );
  }
}

/// Compass: the needle shows where north is. Tapping turns the map north-up
/// and locks it there; tapping again allows rotating it.
class _NorthButton extends StatelessWidget {
  const _NorthButton();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final camera = MapCamera.of(context);
    final scheme = Theme.of(context).colorScheme;
    final locked = app.northLocked;
    // Above the home indicator when the map reaches the screen's bottom.
    final safe = MediaQuery.paddingOf(context);
    return Align(
      alignment: Alignment.bottomLeft,
      child: Padding(
        padding: EdgeInsets.fromLTRB(10 + safe.left, 10, 10, 10 + safe.bottom),
        child: Tooltip(
          message: locked ? 'North locked · tap to allow rotating' : 'Turn north up and lock',
          child: Material(
            color: locked ? scheme.primaryContainer : scheme.surfaceContainerHigh,
            shape: const CircleBorder(),
            elevation: 2,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () {
                if (!locked) MapController.of(context).rotate(0);
                app.setNorthLocked(!locked);
              },
              child: SizedBox(
                width: 40,
                height: 40,
                child: Stack(alignment: Alignment.center, children: [
                  Transform.rotate(
                    angle: camera.rotationRad,
                    child: Icon(Icons.navigation, size: 22, color: locked ? scheme.primary : Colors.red.shade400),
                  ),
                  if (locked)
                    Positioned(
                      right: 4,
                      bottom: 4,
                      child: Icon(Icons.lock, size: 11, color: scheme.onPrimaryContainer),
                    ),
                ]),
              ),
            ),
          ),
        ),
      ),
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

/// A bus: line number on the line's colour, with an arrow for its heading
/// ([bearing] in degrees clockwise from north) when known.
Marker busMarker(LatLng point, String lineRef, {double? bearing, VoidCallback? onTap}) {
  final fg = LineColors.onColor(lineRef);
  return Marker(
    point: point,
    width: bearing == null ? 52 : 64,
    height: 26,
    rotate: true,
    child: GestureDetector(
      onTap: onTap,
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
            Icon(Icons.directions_bus, size: 14, color: fg),
            const SizedBox(width: 2),
            Text(lineRef, style: TextStyle(color: fg, fontWeight: FontWeight.bold, fontSize: 12)),
            if (bearing != null)
              // The marker stays upright, so add the map's own rotation.
              Builder(builder: (context) {
                final angle = bearing * math.pi / 180 + MapCamera.of(context).rotationRad;
                return Transform.rotate(angle: angle, child: Icon(Icons.navigation, size: 12, color: fg));
              }),
          ],
        ),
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
