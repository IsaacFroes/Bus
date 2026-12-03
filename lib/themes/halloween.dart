import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../l10n/app_localizations.dart';
import '../map/city_map.dart';
import '../map/map_style.dart';
import '../widgets/line_badge.dart';
import 'app_look.dart';
import 'glyphs.dart' as glyphs;
import 'kit.dart';
import 'vector_decor.dart';

const _gloom = Color(0xFF17111F);
const _ghostly = Color(0xFFF1E8F5);
const _orange = Color(0xFFFF8C1A);
const _slime = Color(0xFF9BE15D);
const _witch = Color(0xFFB98CFF);
const _ink = Color(0xFF0D0A12);

/// A haunted town under the full moon: dark streets lit by pumpkin
/// lanterns, graveyards, fog, and buses as pumpkin coaches. Always dark.
class HalloweenLook extends AppLook {
  const HalloweenLook();

  @override
  String get id => 'halloween';

  @override
  String title(AppLocalizations t) => t.lookHalloween;

  @override
  String subtitle(AppLocalizations t) => t.lookHalloweenSub;

  @override
  Brightness? get brightness => Brightness.dark;

  @override
  ThemeData theme(Brightness brightness) => withLook(_theme);

  @override
  MapStyle mapStyle(Brightness brightness) => _mapStyle;

  @override
  Size busSize({required bool heading}) => _CoachPainter.design * 0.8;

  @override
  Widget bus(BuildContext context, String lineRef, double? bearing) =>
      CustomPaint(painter: _CoachPainter(lineRef, facingRight: facesRight(bearing, MapCamera.of(context).rotationRad)));

  @override
  Widget stop(BuildContext context, {Color? color, required bool selected, required double size}) => CustomPaint(
        size: Size.square(size),
        painter: _TombstonePainter(color: color, selected: selected),
      );

  /// A ghost; a jack-o'-lantern for a picked spot.
  @override
  Widget user(BuildContext context, {required bool manual}) => CustomPaint(
        size: const Size.square(34),
        painter: manual
            ? GlyphPainter(glyphs.pumpkin, fill: _orange, ink: _ink, halo: _orange.withValues(alpha: 0.7))
            : GlyphPainter(glyphs.ghost, fill: _ghostly, ink: const Color(0xFF2A1F3A), halo: _slime.withValues(alpha: 0.55)),
      );

  @override
  Widget compass(BuildContext context, {required double rotation, required bool locked}) => Transform.rotate(
        angle: rotation,
        child: CustomPaint(
          size: const Size.square(28),
          painter: NeedlePainter(north: locked ? _slime : _orange, south: _witch, pin: _ink),
        ),
      );

  @override
  Widget? mapOverlay(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          vignette(const Color(0xB0120818), from: 0.5),
          const IgnorePointer(child: CustomPaint(painter: _MoonPainter())),
        ],
      );
}

// ---------------------------------------------------------------------------
// App theme.

final ThemeData _theme = () {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: _orange,
    onPrimary: Color(0xFF2B1300),
    primaryContainer: Color(0xFF5A2E00),
    onPrimaryContainer: Color(0xFFFFDDB8),
    secondary: _slime,
    onSecondary: Color(0xFF102400),
    secondaryContainer: Color(0xFF2D4A12),
    onSecondaryContainer: Color(0xFFDDF8C4),
    tertiary: _witch,
    onTertiary: Color(0xFF250A4D),
    tertiaryContainer: Color(0xFF41286E),
    onTertiaryContainer: Color(0xFFEBDDFF),
    error: Color(0xFFFF6B6B),
    onError: Color(0xFF3D0008),
    errorContainer: Color(0xFF6B1420),
    onErrorContainer: Color(0xFFFFD9DC),
    surface: _gloom,
    onSurface: _ghostly,
    onSurfaceVariant: Color(0xFFB4A6BF),
    surfaceContainerLowest: Color(0xFF120D18),
    surfaceContainerLow: Color(0xFF1C1526),
    surfaceContainer: Color(0xFF211A2C),
    surfaceContainerHigh: Color(0xFF282034),
    surfaceContainerHighest: Color(0xFF30263E),
    outline: Color(0xFF5E4E70),
    outlineVariant: Color(0xFF3A2F48),
    inverseSurface: _ghostly,
    onInverseSurface: Color(0xFF1C1526),
    inversePrimary: Color(0xFF9A4F00),
    surfaceTint: _orange,
  );
  return lookThemeData(
    scheme: scheme,
    font: 'Nunito',
    text: lookTextTheme(
      brightness: Brightness.dark,
      body: 'Nunito',
      title: 'Creepster',
      color: _ghostly,
      titleSpacing: 1.2,
    ),
  );
}();

// ---------------------------------------------------------------------------
// Map.

const _lantern = ZoomCurve([(15, 2.6), (17, 3.6), (22, 5)]);
const _lanternGlow = ZoomCurve([(13, 3), (15, 6), (17, 9), (22, 14)]);

final MapStyle _mapStyle = () {
  const roadFill = {
    MapKind.service: Color(0xFF362D42),
    MapKind.pedestrian: Color(0xFF3A3146),
    MapKind.street: Color(0xFF42374F),
    MapKind.tertiary: Color(0xFF483C56),
    MapKind.secondary: Color(0xFF50425E),
    MapKind.primary: Color(0xFF574766),
    MapKind.trunk: Color(0xFF5E4C6C),
    MapKind.motorway: Color(0xFF5E4C6C),
  };
  const lit = {MapKind.secondary, MapKind.primary, MapKind.trunk, MapKind.motorway};
  const murk = Color(0xFF12302A);
  final layers = <MapLayer>[
    const AreaLayer({MapKind.farmland}, fill: Color(0xFF1A1820)),
    const AreaLayer({MapKind.wood}, fill: Color(0xFF151F1B), pattern: 'deadTrees'),
    const AreaLayer({MapKind.residential}, fill: Color(0xFF1C1623)),
    const AreaLayer({MapKind.commercial}, fill: Color(0xFF211727)),
    const AreaLayer({MapKind.industrial}, fill: Color(0xFF1A1A20)),
    const AreaLayer({MapKind.institution}, fill: Color(0xFF1F1A29)),
    const AreaLayer({MapKind.cemetery}, fill: Color(0xFF1A231D), pattern: 'graves'),
    const AreaLayer({MapKind.park}, fill: Color(0xFF17211B), pattern: 'deadTrees'),
    const AreaLayer({MapKind.sport}, fill: Color(0xFF19231B)),
    const AreaLayer({MapKind.parking}, fill: Color(0xFF1E1A23)),
    const AreaLayer({MapKind.pedestrianArea}, fill: Color(0xFF261E2E), outline: Color(0xFF3E3150), outlineWidth: 0.6),
    // Murky water, its edge glowing.
    AreaLayer(const {MapKind.water}, outline: _slime.withValues(alpha: 0.45), outlineWidth: 2, outlineBlur: 2.5, outlineMinZoom: 11),
    AreaLayer(const {MapKind.water}, fill: murk, outline: _slime.withValues(alpha: 0.55), outlineWidth: 0.7, outlineMinZoom: 12),
    LineLayer(const {MapKind.river}, color: _slime.withValues(alpha: 0.35), width: riverWidth.plus(3), blur: 2.5),
    const LineLayer({MapKind.river}, color: murk, width: riverWidth),
    const LineLayer({MapKind.stream}, color: Color(0xFF2C5A3E), width: streamWidth),
    const AreaLayer({MapKind.bridgeArea}, fill: Color(0xFF2A2233)),
    const AreaLayer({MapKind.building}, fill: Color(0xFF2A2033), outline: Color(0xFF46365A), outlineWidth: 0.6, minZoom: 14),
    // Lit windows, close up.
    const AreaLayer({MapKind.building}, pattern: 'windows', minZoom: 17),
    AreaLayer(const {MapKind.landmark}, outline: _orange.withValues(alpha: 0.6), outlineWidth: 2.5, outlineBlur: 2.5, outlineMinZoom: 14, minZoom: 13),
    AreaLayer(const {MapKind.landmark},
        fill: const Color(0xFF3A2640), pattern: 'windows', outline: _orange.withValues(alpha: 0.9), outlineWidth: 0.9, outlineMinZoom: 14, minZoom: 13),
    for (final (kind, width) in roadKinds)
      LineLayer({kind}, color: const Color(0xFF3A3046), width: width, level: LevelFilter.tunnels, dash: const [4, 3]),
    for (final (kind, width) in roadKinds) LineLayer({kind}, color: _ink, width: width.plus(1.4)),
    const LineLayer({MapKind.path}, color: Color(0xFF6B5A7E), width: pathWidth, dash: [2, 2]),
    for (final (kind, width) in roadKinds) LineLayer({kind}, color: roadFill[kind]!, width: width),
    const LineLayer({MapKind.rail}, color: Color(0xFF5E4E70), width: railWidth, cap: StrokeCap.butt),
    const LineLayer({MapKind.rail}, color: Color(0xFF5E4E70), width: ZoomCurve([(14, 3), (18, 6)]), cap: StrokeCap.butt, dash: [1, 5]),
    const LineLayer({MapKind.path}, color: Color(0xFF6B5A7E), width: pathWidth, level: LevelFilter.bridges, dash: [2, 2]),
    for (final (kind, width) in roadKinds) ...[
      LineLayer({kind}, color: const Color(0xFF5E4E70), width: width.plus(2.2), level: LevelFilter.bridges, cap: StrokeCap.butt),
      LineLayer({kind}, color: roadFill[kind]!, width: width, level: LevelFilter.bridges),
    ],
    // Pumpkin lanterns down the main streets.
    LineLayer(lit, color: _orange.withValues(alpha: 0.28), width: _lanternGlow, blur: 3),
    LineLayer(lit, color: _orange, width: _lantern, dash: const [0.01, 17.99]),
    LineLayer(lit, color: const Color(0xFFFFE08A), width: _lantern.capped(2), dash: const [0.01, 17.99]),
  ];
  final halo = _ink.withValues(alpha: 0.88);
  return MapStyle(
    id: 'halloween',
    background: const Color(0xFF16121C),
    decor: VectorDecor(patterns: _patterns, texture: _fog, textureBlend: BlendMode.screen),
    layers: layers,
    labels: {
      LabelKind.street: LabelLook(
        color: const Color(0xFFD9CCE6),
        halo: halo,
        fontFamily: 'Nunito',
        weight: FontWeight.w600,
        size: const ZoomCurve([(15, 10), (16, 11), (17, 12), (18, 13)]).capped(13),
      ),
      LabelKind.majorRoad: LabelLook(
        color: _ghostly,
        halo: halo,
        fontFamily: 'Nunito',
        weight: FontWeight.w800,
        size: const ZoomCurve([(13, 10), (15, 11), (17, 12.5), (18, 13.5)]).capped(13.5),
      ),
      LabelKind.water: LabelLook(
        color: const Color(0xFFB6E890),
        halo: halo,
        fontFamily: 'Nunito',
        italic: true,
        size: const ZoomCurve([(13, 11), (16, 13)]).capped(14),
      ),
      LabelKind.town: LabelLook(
        color: _orange,
        halo: halo,
        haloWidth: 2.5,
        fontFamily: 'Creepster',
        letterSpacing: 1.5,
        size: const ZoomCurve([(11, 14), (13, 17), (14, 18)]).capped(19),
      ),
      LabelKind.suburb: LabelLook(
        color: _witch,
        halo: halo,
        haloWidth: 2,
        fontFamily: 'Creepster',
        letterSpacing: 1.5,
        size: const ZoomCurve([(13, 12), (15, 13.5), (16, 14.5)]).capped(14.5),
      ),
      LabelKind.neighbourhood: LabelLook(
        color: const Color(0xFFB4A6BF),
        halo: halo,
        haloWidth: 2,
        fontFamily: 'Nunito',
        letterSpacing: 0.6,
        size: const ZoomCurve([(15, 10.5), (17, 12)]).capped(12),
      ),
      LabelKind.area: LabelLook(
        color: _slime,
        halo: halo,
        fontFamily: 'Nunito',
        italic: true,
        size: const ZoomCurve([(15, 10), (17, 11.5)]).capped(12),
      ),
    },
  );
}();

/// Patches of fog drifting over the town.
Uint8List _fog(int side) => lightTexture(side, const Color(0xFFA0B4A8), (x, y) {
      final n = 0.65 * tileNoise(x, y, side, 4, 3) + 0.35 * tileNoise(x, y, side, 10, 4);
      return 0.34 * math.pow(n, 2.2);
    });

final _patterns = <PatternArt>[
  (
    'graves',
    const Size(16, 16),
    (c) {
      final stone = Paint()..color = const Color(0xFF7A7090);
      final mark = Paint()
        ..color = const Color(0xFF2A2233)
        ..strokeWidth = 0.5;
      for (final o in const [Offset(4, 5), Offset(12, 13)]) {
        c
          ..drawRRect(RRect.fromRectAndCorners(Rect.fromCenter(center: o, width: 3.4, height: 4.4), topLeft: const Radius.circular(1.7), topRight: const Radius.circular(1.7)), stone)
          ..drawLine(o + const Offset(0, -1.2), o + const Offset(0, 1), mark)
          ..drawLine(o + const Offset(-0.8, -0.4), o + const Offset(0.8, -0.4), mark);
      }
    },
  ),
  (
    'deadTrees',
    const Size(32, 32),
    (c) {
      final branch = Paint()
        ..color = const Color(0xFF07050B).withValues(alpha: 0.8)
        ..strokeWidth = 0.7
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      for (final o in const [Offset(8, 9), Offset(24, 25)]) {
        c.drawPath(
          Path()
            ..moveTo(o.dx, o.dy + 4)
            ..lineTo(o.dx, o.dy - 1)
            ..lineTo(o.dx - 2.5, o.dy - 3.5)
            ..moveTo(o.dx, o.dy)
            ..lineTo(o.dx + 2.2, o.dy - 2.5)
            ..lineTo(o.dx + 3, o.dy - 2.2)
            ..moveTo(o.dx, o.dy - 1)
            ..lineTo(o.dx + 0.5, o.dy - 4),
          branch,
        );
      }
    },
  ),
  (
    'windows',
    const Size(32, 32),
    (c) {
      for (final (x, y, color) in const [
        (3.0, 4.0, Color(0xCCFFB040)),
        (17.0, 2.0, Color(0x88FFE08A)),
        (11.0, 13.0, Color(0xAAFFB040)),
        (26.0, 11.0, Color(0xCCFFB040)),
        (6.0, 22.0, Color(0x88FFE08A)),
        (21.0, 25.0, Color(0xAAFFB040)),
        (29.0, 29.0, Color(0x66FFE08A)),
      ]) {
        c.drawRect(Rect.fromLTWH(x, y, 1.3, 1.6), Paint()..color = color);
      }
    },
  ),
];

/// The full moon near a corner, glowing, with bats; below the map's top
/// buttons.
class _MoonPainter extends CustomPainter {
  const _MoonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width - 48, 108);
    canvas
      ..drawCircle(c, 150, Paint()..shader = ui.Gradient.radial(c, 150, [const Color(0x33E8F0C0), const Color(0x00E8F0C0)]))
      ..drawCircle(c, 19, glow(const Color(0x99F3EDC8), 8))
      ..drawCircle(c, 17, Paint()..color = const Color(0xFFF3EDC8));
    final crater = Paint()..color = const Color(0xFFD9D0A6);
    canvas
      ..drawCircle(c + const Offset(-5, -4), 3.5, crater)
      ..drawCircle(c + const Offset(6, 5), 2.5, crater)
      ..drawCircle(c + const Offset(-2, 8), 1.6, crater);
    for (final (o, h) in const [(Offset(-62, 22), 11.0), (Offset(-30, 34), 8.0), (Offset(-88, 48), 7.0)]) {
      final w = glyphs.bat.width * h / 100;
      glyphs.bat.paint(canvas, c + o - Offset(w / 2, h / 2), h, fill: _ink, line: _ink);
    }
  }

  @override
  bool shouldRepaint(_MoonPainter old) => false;
}

// ---------------------------------------------------------------------------
// Markers.

/// A pumpkin coach in the line's colour, its number on the side, a lantern
/// out front and magic sparkling behind; facing the way it goes.
class _CoachPainter extends CustomPainter {
  _CoachPainter(this.lineRef, {required this.facingRight});

  final String lineRef;
  final bool facingRight;

  static const design = Size(74, 48);

  @override
  void paint(Canvas canvas, Size size) {
    final w = design.width, h = design.height;
    canvas
      ..save()
      ..scale(size.width / w, size.height / h);
    final color = LineColors.of(lineRef);
    final ink = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Drawn facing left; mirrored to face right.
    canvas.save();
    if (facingRight) {
      canvas
        ..translate(w, 0)
        ..scale(-1, 1);
    }
    canvas.drawOval(Rect.fromLTRB(8, h - 5, w - 6, h), Paint()..color = Colors.black.withValues(alpha: 0.4));

    // Sparkles trailing behind.
    for (final (o, r, c) in const [(Offset(66, 16), 1.8, _slime), (Offset(71, 26), 1.4, _witch), (Offset(64, 33), 1.2, _slime)]) {
      canvas
        ..drawCircle(o, r * 2.4, glow(c.withValues(alpha: 0.7), 2.5))
        ..drawCircle(o, r, Paint()..color = Colors.white);
    }

    // The lantern on its curled pole.
    canvas
      ..drawPath(
        Path()
          ..moveTo(16, 22)
          ..quadraticBezierTo(9, 12, 4, 14),
        ink..strokeWidth = 1.4,
      )
      ..drawCircle(const Offset(5, 18.5), 5, glow(_orange.withValues(alpha: 0.8), 3))
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(2.5, 15.5, 5, 6), const Radius.circular(1.5)), Paint()..color = const Color(0xFFFFC14D))
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(2.5, 15.5, 5, 6), const Radius.circular(1.5)), ink..strokeWidth = 1);

    // The pumpkin: three lobes, the middle in front, under a glow.
    const top = 7.0, bottom = 39.0;
    final lobes = [
      Rect.fromLTRB(13, top + 2, 41, bottom),
      Rect.fromLTRB(33, top + 2, 61, bottom),
      Rect.fromLTRB(23, top, 51, bottom + 1),
    ];
    canvas.drawOval(Rect.fromLTRB(13, top, 61, bottom), glow(color.withValues(alpha: 0.5), 6));
    for (final lobe in lobes) {
      canvas
        ..drawOval(
          lobe,
          Paint()
            ..shader = ui.Gradient.linear(lobe.topCenter, lobe.bottomCenter, [shade(color, 0.12), color, shade(color, -0.18)], [0, 0.5, 1]),
        )
        ..drawOval(lobe, ink..strokeWidth = 1.1);
    }
    // The stem and a curl of vine.
    canvas
      ..drawPath(
        Path()
          ..moveTo(36, top + 1)
          ..quadraticBezierTo(36, top - 4, 40, top - 5),
        Paint()
          ..color = const Color(0xFF4C7A2A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
      )
      ..drawArc(
        Rect.fromCircle(center: const Offset(31, top - 1), radius: 2.6),
        0,
        1.6 * math.pi,
        false,
        Paint()
          ..color = const Color(0xFF6FA040)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );

    for (final cx in [22.0, 53.0]) {
      _wheel(canvas, Offset(cx, h - 9), 7);
    }
    canvas.restore();

    // The number, never mirrored.
    paintCentredText(
      canvas,
      lineRef,
      Offset(w / 2, (top + bottom) / 2 + 1),
      TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900, fontSize: 13.5, color: LineColors.onColor(lineRef)),
      maxWidth: 24,
    );
    canvas.restore();
  }

  /// A wheel with curling spokes.
  static void _wheel(Canvas canvas, Offset c, double r) {
    final iron = Paint()
      ..color = const Color(0xFF1E1726)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF3A2E46));
    for (var k = 0; k < 4; k++) {
      final a = k * math.pi / 2;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy)
          ..quadraticBezierTo(
            c.dx + math.cos(a + 0.6) * r * 0.7,
            c.dy + math.sin(a + 0.6) * r * 0.7,
            c.dx + math.cos(a) * r,
            c.dy + math.sin(a) * r,
          ),
        iron..strokeWidth = 1.1,
      );
    }
    canvas
      ..drawCircle(c, r, iron..strokeWidth = 1.8)
      ..drawCircle(c, 1.6, Paint()..color = _orange);
  }

  @override
  bool shouldRepaint(_CoachPainter old) => old.lineRef != lineRef || old.facingRight != facingRight;
}

/// A tombstone: grey stone edged in the line's colour, or in that colour
/// when selected; a cross carved on it.
class _TombstonePainter extends CustomPainter {
  _TombstonePainter({required this.color, required this.selected});

  final Color? color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final tint = color ?? _orange;
    final w = s * 0.74, h = s * 0.92;
    final rect = Rect.fromCenter(center: size.center(Offset.zero), width: w, height: h);
    final stone = RRect.fromRectAndCorners(rect, topLeft: Radius.circular(w / 2), topRight: Radius.circular(w / 2), bottomLeft: const Radius.circular(1), bottomRight: const Radius.circular(1));
    canvas
      ..drawRRect(stone.inflate(1), glow(tint.withValues(alpha: 0.55), 3))
      ..drawRRect(stone, Paint()..color = selected ? tint : const Color(0xFFBDB5CA))
      ..drawRRect(
        stone,
        Paint()
          ..color = selected ? _ghostly : tint
          ..style = PaintingStyle.stroke
          ..strokeWidth = s > 18 ? 2 : 1.6,
      );
    final mark = Paint()
      ..color = selected ? _ghostly : const Color(0xFF3A3046)
      ..strokeWidth = s * 0.09
      ..strokeCap = StrokeCap.round;
    final c = rect.center + Offset(0, -h * 0.02);
    canvas
      ..drawLine(c + Offset(0, -h * 0.2), c + Offset(0, h * 0.22), mark)
      ..drawLine(c + Offset(-w * 0.2, -h * 0.06), c + Offset(w * 0.2, -h * 0.06), mark);
  }

  @override
  bool shouldRepaint(_TombstonePainter old) => old.color != color || old.selected != selected;
}
