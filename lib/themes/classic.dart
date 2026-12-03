import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../l10n/app_localizations.dart';
import '../map/map_style.dart';
import '../widgets/line_badge.dart';
import 'app_look.dart';

/// The app's own look: Material blue, OpenStreetMap's colours on the map,
/// light or dark as the phone is.
class ClassicLook extends AppLook {
  const ClassicLook();

  static const _seed = Color(0xFF1565C0);

  @override
  String get id => 'classic';

  @override
  String title(AppLocalizations t) => t.lookClassic;

  @override
  String subtitle(AppLocalizations t) => t.lookClassicSub;

  @override
  ThemeData theme(Brightness brightness) => withLook(ThemeData(colorSchemeSeed: _seed, brightness: brightness));

  @override
  MapStyle mapStyle(Brightness brightness) => MapStyle.classic(brightness);

  @override
  Size busSize({required bool heading}) => Size(heading ? 64 : 52, 26);

  /// The line number on the line's colour, with an arrow for the heading.
  @override
  Widget bus(BuildContext context, String lineRef, double? bearing) {
    final fg = LineColors.onColor(lineRef);
    return Container(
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
            Transform.rotate(
              angle: bearing * math.pi / 180 + MapCamera.of(context).rotationRad,
              child: Icon(Icons.navigation, size: 12, color: fg),
            ),
        ],
      ),
    );
  }

  @override
  Widget stop(BuildContext context, {Color? color, required bool selected, required double size}) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: selected ? (color ?? Colors.blue) : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: color ?? Colors.blueGrey.shade700, width: 3),
          boxShadow: const [BoxShadow(blurRadius: 3, color: Colors.black26)],
        ),
      );

  @override
  Widget user(BuildContext context, {required bool manual}) {
    final color = manual ? Colors.deepOrange : Colors.blue;
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [BoxShadow(blurRadius: 10, spreadRadius: 4, color: color.withValues(alpha: 0.35))],
      ),
    );
  }

  /// A navigation arrow pointing north: red while it may turn, the theme's
  /// colour when locked.
  @override
  Widget compass(BuildContext context, {required double rotation, required bool locked}) => Transform.rotate(
        angle: rotation,
        child: Icon(
          Icons.navigation,
          size: 22,
          color: locked ? Theme.of(context).colorScheme.primary : Colors.red.shade400,
        ),
      );
}
