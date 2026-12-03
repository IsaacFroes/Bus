import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../app_state.dart';
import '../i18n.dart';
import '../map/city_tiles.dart';
import '../themes/app_look.dart';

/// Plaza Mayor, used as the default map centre.
const salamancaCenter = LatLng(40.96500, -5.66400);

/// How far maps let the user zoom in (every MapOptions should use it).
const maxMapZoom = 20.0;

/// The offline base map (drawn on the device from OpenStreetMap data, see
/// lib/map) with attribution and a north button; layers go in [children].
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
  static MapOptions _withRotation(MapOptions o, {required bool allowed, required Color background}) => MapOptions(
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
        // Around the mapped area, the map's own background.
        backgroundColor: background,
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
    final look = AppLook.of(context);
    final style = look.mapStyle(Theme.of(context).brightness);
    final pixelRatio = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 3.0);
    final overlay = look.mapOverlay(context);
    return FlutterMap(
      mapController: controller,
      options: _withRotation(options, allowed: !locked, background: style.background),
      children: [
        TileLayer(
          tileProvider: CityTileProvider(style: style, pixelRatio: pixelRatio),
          // Drawn at every zoom, so never upscaled.
          maxNativeZoom: maxMapZoom.toInt(),
          tileBounds: cityMapBounds,
          // Fewer tiles drawn ahead of panning: they're drawn on the device.
          panBuffer: 0,
          // A different style or sharpness redraws the tiles.
          additionalOptions: {'style': style.id, 'ratio': '$pixelRatio'},
        ),
        ?overlay,
        ...children,
        const _NorthButton(),
        SimpleAttributionWidget(source: Text(context.t.osmContributors)),
      ],
    );
  }
}

/// Compass: it shows where north is. Tapping turns the map north-up and
/// locks it there; tapping again allows rotating it.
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
          message: locked ? context.t.northLocked : context.t.northLock,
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
                  AppLook.of(context).compass(context, rotation: camera.rotationRad, locked: locked),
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

/// A stop, drawn by the app's look.
Marker stopMarker(LatLng point, {Color? color, bool selected = false, VoidCallback? onTap}) {
  final size = selected ? 22.0 : 16.0;
  return Marker(
    point: point,
    width: size + 12,
    height: size + 12,
    child: GestureDetector(
      onTap: onTap,
      child: Center(
        child: Builder(
          builder: (context) => AppLook.of(context).stop(context, color: color, selected: selected, size: size),
        ),
      ),
    ),
  );
}

/// A bus of line [lineRef] heading [bearing] (degrees clockwise from north)
/// when known, drawn by [look].
Marker busMarker(AppLook look, LatLng point, String lineRef, {double? bearing, VoidCallback? onTap}) {
  final size = look.busSize(heading: bearing != null);
  return Marker(
    point: point,
    width: size.width,
    height: size.height,
    rotate: true,
    child: GestureDetector(
      onTap: onTap,
      child: Builder(builder: (context) => look.bus(context, lineRef, bearing)),
    ),
  );
}

/// The user's position, or a spot they picked on the map ([manual]).
Marker userMarker(LatLng point, {bool manual = false}) => Marker(
      point: point,
      width: 40,
      height: 40,
      child: Center(child: Builder(builder: (context) => AppLook.of(context).user(context, manual: manual))),
    );
