import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../l10n/app_localizations.dart';
import '../map/map_style.dart';
import '../widgets/line_badge.dart';
import 'app_look.dart';
import 'glyphs.dart' as glyphs;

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

  /// A frog on a lily pad, for the one hidden on the University's façade.
  @override
  Widget? plazaMayor(BuildContext context) => const CustomPaint(painter: _FrogPainter(), child: SizedBox.expand());
}

/// The frog in Plaza Mayor, 100 units square: on a lily pad in a pond, a
/// water lily beside it.
class _FrogPainter extends CustomPainter {
  const _FrogPainter();

  static const _ink = Color(0xFF1B3A1B);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 100, size.height / 100);
    const pond = Rect.fromLTRB(6, 70, 94, 96);
    canvas
      ..drawOval(pond, Paint()..color = const Color(0xFF90CAF9))
      ..drawOval(
        pond.deflate(7),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
    // The pad, notched.
    const centre = Offset(50, 85);
    final pad = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCenter(center: centre, width: 62, height: 18)),
      Path()..addPolygon(const [centre, Offset(84, 87), Offset(84, 97)], true),
    );
    canvas
      ..drawPath(pad, Paint()..color = const Color(0xFF66BB6A))
      ..drawPath(
        pad,
        Paint()
          ..color = const Color(0xFF2E7D32)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    // A water lily.
    const lily = Offset(19, 81);
    for (var k = 0; k < 5; k++) {
      final a = k * 2 * math.pi / 5 - math.pi / 2;
      canvas.drawOval(
        Rect.fromCenter(center: lily + Offset(math.cos(a) * 3, math.sin(a) * 1.6), width: 4.6, height: 3),
        Paint()..color = const Color(0xFFF8BBD0),
      );
    }
    canvas.drawCircle(lily, 1.3, Paint()..color = const Color(0xFFFFD54F));
    final frog = glyphs.frog;
    const height = 44.0;
    final width = frog.width * height / frog.height;
    frog.paint(canvas, Offset(50 - width / 2, 86 - height), height, fill: const Color(0xFF9CCC65), line: _ink);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FrogPainter old) => false;
}
