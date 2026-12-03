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
import 'drift.dart';
import 'glyphs.dart' as glyphs;
import 'kit.dart';
import 'vector_decor.dart';

const _deep = Color(0xFF062430);
const _foam = Color(0xFFDDF6F4);
const _aqua = Color(0xFF4FE3C1);
const _coral = Color(0xFFFF8A7A);
const _gold = Color(0xFFE8C46A);
const _ink = Color(0xFF04161D);

/// A sunken city on the sea floor: sandy roads, ruins edged in sea light,
/// kelp forests, golden temples, light rippling down through the water and
/// bubbles rising; buses as submarines. Always dark.
class AtlantisLook extends AppLook {
  const AtlantisLook();

  @override
  String get id => 'atlantis';

  @override
  String title(AppLocalizations t) => t.lookAtlantis;

  @override
  String subtitle(AppLocalizations t) => t.lookAtlantisSub;

  @override
  Brightness? get brightness => Brightness.dark;

  @override
  ThemeData theme(Brightness brightness) => withLook(_theme);

  @override
  MapStyle mapStyle(Brightness brightness) => _mapStyle;

  @override
  Size busSize({required bool heading}) => _SubmarinePainter.design * 0.8;

  @override
  Widget bus(BuildContext context, String lineRef, double? bearing) => CustomPaint(
        painter: _SubmarinePainter(lineRef, facingRight: facesRight(bearing, MapCamera.of(context).rotationRad)),
      );

  @override
  Widget stop(BuildContext context, {Color? color, required bool selected, required double size}) => CustomPaint(
        size: Size.square(size),
        painter: _PortholePainter(color: color, selected: selected),
      );

  /// A glowing jellyfish; an anchor for a picked spot.
  @override
  Widget user(BuildContext context, {required bool manual}) => CustomPaint(
        size: const Size.square(34),
        painter: manual
            ? GlyphPainter(glyphs.anchor, fill: _gold, ink: _ink, halo: _gold.withValues(alpha: 0.6))
            : GlyphPainter(glyphs.jellyfish, fill: const Color(0xFFFFA6E3), ink: const Color(0xFF2A0A30), halo: const Color(0xCCFF7AD9)),
      );

  @override
  Widget compass(BuildContext context, {required double rotation, required bool locked}) => Transform.rotate(
        angle: rotation,
        child: CustomPaint(size: const Size.square(30), painter: _TridentPainter(locked: locked)),
      );

  @override
  Widget? mapOverlay(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          const IgnorePointer(child: CustomPaint(painter: _RaysPainter())),
          vignette(const Color(0xA0021018), from: 0.5),
          const Drift(bit: _bubble, density: 0.3, minSize: 2, maxSize: 6.5, speed: -24, sway: 6),
        ],
      );
}

/// A bubble: a thin ring with a glint.
void _bubble(Canvas canvas, double size, double seed) {
  final r = size / 2;
  canvas
    ..drawCircle(
      Offset.zero,
      r,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35 + 0.3 * seed)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    )
    ..drawCircle(Offset(-r * 0.35, -r * 0.35), r * 0.22, Paint()..color = Colors.white.withValues(alpha: 0.7));
}

// ---------------------------------------------------------------------------
// App theme.

final ThemeData _theme = () {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: _aqua,
    onPrimary: Color(0xFF00382C),
    primaryContainer: Color(0xFF0D4F43),
    onPrimaryContainer: Color(0xFFB8FFEC),
    secondary: _coral,
    onSecondary: Color(0xFF4A0E06),
    secondaryContainer: Color(0xFF6B2A20),
    onSecondaryContainer: Color(0xFFFFDAD3),
    tertiary: _gold,
    onTertiary: Color(0xFF3D2E00),
    tertiaryContainer: Color(0xFF574310),
    onTertiaryContainer: Color(0xFFFFE6A8),
    error: Color(0xFFFF8A80),
    onError: Color(0xFF4A0005),
    errorContainer: Color(0xFF7A1A1F),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: _deep,
    onSurface: _foam,
    onSurfaceVariant: Color(0xFF9CC4C6),
    surfaceContainerLowest: Color(0xFF041C26),
    surfaceContainerLow: Color(0xFF0A2A37),
    surfaceContainer: Color(0xFF0D303E),
    surfaceContainerHigh: Color(0xFF113746),
    surfaceContainerHighest: Color(0xFF153F50),
    outline: Color(0xFF3D6E78),
    outlineVariant: Color(0xFF1D4652),
    inverseSurface: _foam,
    onInverseSurface: Color(0xFF0A2A37),
    inversePrimary: Color(0xFF006B57),
    surfaceTint: _aqua,
  );
  return lookThemeData(
    scheme: scheme,
    font: 'Nunito',
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    text: lookTextTheme(
      brightness: Brightness.dark,
      body: 'Nunito',
      title: 'Cinzel',
      color: _foam,
      titleScale: 0.85,
      titleWeight: FontWeight.w700,
      titleSpacing: 1.2,
    ),
  );
}();

// ---------------------------------------------------------------------------
// Map.

final MapStyle _mapStyle = () {
  // Sand, paler on the main roads.
  const roadFill = {
    MapKind.service: Color(0xFF1E4C55),
    MapKind.pedestrian: Color(0xFF29545B),
    MapKind.street: Color(0xFF2B5960),
    MapKind.tertiary: Color(0xFF3B676A),
    MapKind.secondary: Color(0xFF6E806F),
    MapKind.primary: Color(0xFF9C966E),
    MapKind.trunk: Color(0xFFB5A473),
    MapKind.motorway: Color(0xFFB5A473),
  };
  const abyss = Color(0xFF031822);
  final layers = <MapLayer>[
    const AreaLayer({MapKind.farmland}, fill: Color(0xFF0C3A3E), pattern: 'kelp'),
    const AreaLayer({MapKind.wood}, fill: Color(0xFF0C4038), pattern: 'kelp'),
    const AreaLayer({MapKind.residential}, fill: Color(0xFF0B3242)),
    const AreaLayer({MapKind.commercial}, fill: Color(0xFF0E3448)),
    const AreaLayer({MapKind.industrial}, fill: Color(0xFF0C2F3C)),
    const AreaLayer({MapKind.institution}, fill: Color(0xFF0F3846)),
    const AreaLayer({MapKind.cemetery}, fill: Color(0xFF0D3A3E), pattern: 'shells'),
    const AreaLayer({MapKind.park}, fill: Color(0xFF0D4439), pattern: 'kelp'),
    const AreaLayer({MapKind.sport}, fill: Color(0xFF0E423D)),
    const AreaLayer({MapKind.parking}, fill: Color(0xFF0C3140)),
    const AreaLayer({MapKind.pedestrianArea}, fill: Color(0xFF244C50), pattern: 'sand', outline: Color(0xFF3D6E70), outlineWidth: 0.6),
    // The river: a trench into the abyss, its rim glowing.
    AreaLayer(const {MapKind.water}, outline: _aqua.withValues(alpha: 0.45), outlineWidth: 2, outlineBlur: 2.5, outlineMinZoom: 11),
    AreaLayer(const {MapKind.water}, fill: abyss, outline: _aqua.withValues(alpha: 0.6), outlineWidth: 0.7, outlineMinZoom: 12),
    LineLayer(const {MapKind.river}, color: _aqua.withValues(alpha: 0.35), width: riverWidth.plus(3), blur: 2.5),
    const LineLayer({MapKind.river}, color: abyss, width: riverWidth),
    const LineLayer({MapKind.stream}, color: Color(0xFF05222C), width: streamWidth),
    const AreaLayer({MapKind.bridgeArea}, fill: Color(0xFF1A4450)),
    // Ruins, edged in sea light; temples in gold.
    AreaLayer(const {MapKind.building}, fill: const Color(0xFF15434E), outline: _aqua.withValues(alpha: 0.3), outlineWidth: 0.6, minZoom: 14),
    AreaLayer(const {MapKind.landmark}, outline: _gold.withValues(alpha: 0.6), outlineWidth: 2.5, outlineBlur: 2.5, outlineMinZoom: 14, minZoom: 13),
    AreaLayer(const {MapKind.landmark},
        fill: const Color(0xFF2E4A44), outline: _gold.withValues(alpha: 0.95), outlineWidth: 1, outlineMinZoom: 14, minZoom: 13),
    for (final (kind, width) in roadKinds)
      LineLayer({kind}, color: const Color(0xFF1E4C55), width: width, level: LevelFilter.tunnels, dash: const [4, 3]),
    for (final (kind, width) in roadKinds) LineLayer({kind}, color: _ink.withValues(alpha: 0.85), width: width.plus(1.4)),
    const LineLayer({MapKind.path}, color: Color(0xFF5FA8A0), width: pathWidth, dash: [1.5, 2.5]),
    for (final (kind, width) in roadKinds) LineLayer({kind}, color: roadFill[kind]!, width: width),
    const LineLayer({MapKind.rail}, color: Color(0xFF3D6E78), width: railWidth, dash: [6, 3], cap: StrokeCap.butt),
    const LineLayer({MapKind.path}, color: Color(0xFF5FA8A0), width: pathWidth, level: LevelFilter.bridges, dash: [1.5, 2.5]),
    for (final (kind, width) in roadKinds) ...[
      LineLayer({kind}, color: const Color(0xFF6E9C98), width: width.plus(2.2), level: LevelFilter.bridges, cap: StrokeCap.butt),
      LineLayer({kind}, color: roadFill[kind]!, width: width, level: LevelFilter.bridges),
    ],
  ];
  final halo = const Color(0xFF04202A).withValues(alpha: 0.88);
  return MapStyle(
    id: 'atlantis',
    background: const Color(0xFF082C3A),
    decor: VectorDecor(patterns: _patterns, texture: _caustics, textureBlend: BlendMode.screen),
    layers: layers,
    labels: {
      LabelKind.street: LabelLook(
        color: const Color(0xFFCDEFEA),
        halo: halo,
        fontFamily: 'Nunito',
        weight: FontWeight.w600,
        size: const ZoomCurve([(15, 10), (16, 11), (17, 12), (18, 13)]).capped(13),
      ),
      LabelKind.majorRoad: LabelLook(
        color: const Color(0xFFF2FFFC),
        halo: halo,
        fontFamily: 'Nunito',
        weight: FontWeight.w800,
        size: const ZoomCurve([(13, 10), (15, 11), (17, 12.5), (18, 13.5)]).capped(13.5),
      ),
      LabelKind.water: LabelLook(
        color: const Color(0xFF7FE0D0),
        halo: halo,
        fontFamily: 'Nunito',
        italic: true,
        size: const ZoomCurve([(13, 11), (16, 13)]).capped(14),
      ),
      LabelKind.town: LabelLook(
        color: _gold,
        halo: _gold.withValues(alpha: 0.3),
        haloWidth: 2.5,
        haloBlur: 3,
        fontFamily: 'Cinzel',
        weight: FontWeight.w700,
        letterSpacing: 2,
        upperCase: true,
        size: const ZoomCurve([(11, 11), (13, 13.5), (14, 14.5)]).capped(15.5),
      ),
      LabelKind.suburb: LabelLook(
        color: const Color(0xFF8FC9C4),
        halo: halo,
        haloWidth: 2,
        fontFamily: 'Cinzel',
        weight: FontWeight.w700,
        letterSpacing: 1.5,
        upperCase: true,
        size: const ZoomCurve([(13, 9.5), (15, 11), (16, 12)]).capped(12),
      ),
      LabelKind.neighbourhood: LabelLook(
        color: const Color(0xFF86B8B4),
        halo: halo,
        haloWidth: 2,
        fontFamily: 'Cinzel',
        weight: FontWeight.w600,
        letterSpacing: 0.8,
        size: const ZoomCurve([(15, 10), (17, 11.5)]).capped(11.5),
      ),
      LabelKind.area: LabelLook(
        color: const Color(0xFF9CE8B8),
        halo: halo,
        fontFamily: 'Nunito',
        italic: true,
        size: const ZoomCurve([(15, 10), (17, 11.5)]).capped(12),
      ),
    },
  );
}();

/// Sunlight rippling on the sea floor: bright where two smooth noises
/// meet.
Uint8List _caustics(int side) => lightTexture(side, const Color(0xFF9FF5E6), (x, y) {
      final a = tileNoise(x, y, side, 6, 7), b = tileNoise(x, y, side, 6, 8);
      final ridge = 1 - (a - b).abs() * 7;
      return ridge <= 0 ? 0 : 0.2 * math.pow(ridge, 3);
    });

final _patterns = <PatternArt>[
  (
    'kelp',
    const Size(16, 16),
    (c) {
      final frond = Paint()
        ..color = const Color(0xFF2FA37A).withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..strokeCap = StrokeCap.round;
      for (final (x, y) in const [(4.0, 13.0), (12.0, 7.0)]) {
        final path = Path()..moveTo(x, y);
        for (var i = 1; i <= 8; i++) {
          path.lineTo(x + 0.9 * math.sin(i * 0.9), y - i);
        }
        c
          ..drawPath(path, frond)
          ..drawOval(Rect.fromCenter(center: Offset(x + 1.2, y - 3), width: 1.6, height: 0.8), frond)
          ..drawOval(Rect.fromCenter(center: Offset(x - 1, y - 6), width: 1.6, height: 0.8), frond);
      }
    },
  ),
  (
    'shells',
    const Size(16, 16),
    (c) {
      final shell = Paint()..color = const Color(0xFFE8D6B0).withValues(alpha: 0.5);
      for (final o in const [Offset(4, 5), Offset(12, 12)]) {
        c.drawArc(Rect.fromCircle(center: o, radius: 1.6), math.pi, math.pi, true, shell);
      }
    },
  ),
  (
    'sand',
    const Size(8, 8),
    (c) {
      final grain = Paint()..color = const Color(0xFFE8D6B0).withValues(alpha: 0.22);
      for (final o in const [Offset(1, 2), Offset(5, 1), Offset(3, 6), Offset(7, 5)]) {
        c.drawCircle(o, 0.35, grain);
      }
    },
  ),
];

/// Shafts of light slanting down from the surface.
class _RaysPainter extends CustomPainter {
  const _RaysPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    for (final (x, width, alpha) in const [(0.12, 40.0, 0.07), (0.38, 70.0, 0.06), (0.6, 30.0, 0.08), (0.84, 55.0, 0.05)]) {
      final top = x * w;
      final ray = Path()
        ..moveTo(top, 0)
        ..lineTo(top + width, 0)
        ..lineTo(top + width * 2.2 + h * 0.3, h * 0.8)
        ..lineTo(top + h * 0.3, h * 0.8)
        ..close();
      canvas.drawPath(
        ray,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(top, 0),
            Offset(top + h * 0.3, h * 0.8),
            [const Color(0xFFCFFFF6).withValues(alpha: alpha), const Color(0x00CFFFF6)],
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_RaysPainter old) => false;
}

// ---------------------------------------------------------------------------
// Markers.

/// A submarine in the line's colour, its number in a porthole, bubbles from
/// its propeller; facing the way it goes.
class _SubmarinePainter extends CustomPainter {
  _SubmarinePainter(this.lineRef, {required this.facingRight});

  final String lineRef;
  final bool facingRight;

  static const design = Size(80, 40);

  @override
  void paint(Canvas canvas, Size size) {
    final w = design.width;
    canvas
      ..save()
      ..scale(size.width / w, size.height / design.height);
    final color = LineColors.of(lineRef);
    final ink = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeJoin = StrokeJoin.round;

    // Drawn facing left; mirrored to face right.
    canvas.save();
    if (facingRight) {
      canvas
        ..translate(w, 0)
        ..scale(-1, 1);
    }
    // Bubbles behind.
    final bubble = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    canvas
      ..drawCircle(const Offset(75, 21), 2, bubble)
      ..drawCircle(const Offset(78.5, 15), 1.4, bubble)
      ..drawCircle(const Offset(77, 28), 1.1, bubble);

    // Propeller.
    canvas
      ..drawOval(Rect.fromCenter(center: const Offset(69, 23), width: 3.4, height: 13), Paint()..color = _gold)
      ..drawOval(Rect.fromCenter(center: const Offset(69, 23), width: 3.4, height: 13), ink..strokeWidth = 1);

    // Fins, the hull and the tower.
    final fins = Path()
      ..moveTo(55, 15)
      ..lineTo(63, 9)
      ..lineTo(66, 9.5)
      ..lineTo(64, 17)
      ..close()
      ..moveTo(55, 31)
      ..lineTo(63, 37)
      ..lineTo(66, 36.5)
      ..lineTo(64, 29)
      ..close();
    final hull = Path()
      ..moveTo(17, 14)
      ..lineTo(53, 14)
      ..quadraticBezierTo(67, 15, 67, 23)
      ..quadraticBezierTo(67, 31, 53, 32)
      ..lineTo(17, 32)
      ..cubicTo(4, 32, 4, 14, 17, 14)
      ..close();
    final tower = RRect.fromRectAndCorners(
      const Rect.fromLTRB(28, 5, 45, 15),
      topLeft: const Radius.circular(5),
      topRight: const Radius.circular(3),
    );
    canvas
      ..drawPath(hull, glow(_aqua.withValues(alpha: 0.35), 4))
      ..drawPath(fins, Paint()..color = shade(color, -0.15))
      ..drawPath(fins, ink..strokeWidth = 1.1)
      ..drawLine(const Offset(32, 5), const Offset(32, 0.8), ink..strokeWidth = 1.5)
      ..drawLine(const Offset(32, 0.8), const Offset(27.5, 0.8), ink)
      ..drawRRect(tower, Paint()..color = shade(color, -0.1))
      ..drawRRect(tower, ink..strokeWidth = 1.1)
      ..drawPath(hull, Paint()..color = color)
      ..drawPath(
        hull,
        Paint()
          ..shader = ui.Gradient.linear(const Offset(0, 14), const Offset(0, 32), [Colors.white.withValues(alpha: 0.3), Colors.transparent, Colors.black.withValues(alpha: 0.2)], [0, 0.5, 1]),
      )
      ..drawPath(hull, ink..strokeWidth = 1.2)
      // A light on the nose.
      ..drawCircle(const Offset(7.5, 24), 3.5, glow(_aqua.withValues(alpha: 0.9), 3))
      ..drawCircle(const Offset(7.5, 24), 1.4, Paint()..color = Colors.white);
    // A small porthole forward and a big one for the number.
    _porthole(canvas, const Offset(19, 23), 3);
    _porthole(canvas, const Offset(41, 23), 8.2);
    canvas.restore();

    paintCentredText(
      canvas,
      lineRef,
      Offset(facingRight ? w - 41 : 41, 23.5),
      const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900, fontSize: 10.5, color: _ink),
      maxWidth: 13,
    );
    canvas.restore();
  }

  static void _porthole(Canvas canvas, Offset c, double r) {
    canvas
      ..drawCircle(c, r, Paint()..color = const Color(0xFFE6FBF8))
      ..drawCircle(
        c,
        r,
        Paint()
          ..color = _gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = r > 5 ? 1.8 : 1.2,
      );
  }

  @override
  bool shouldRepaint(_SubmarinePainter old) => old.lineRef != lineRef || old.facingRight != facingRight;
}

/// A ship's porthole: a riveted brass ring, the glass dark with a ring in
/// the line's colour, or all that colour when selected.
class _PortholePainter extends CustomPainter {
  _PortholePainter({required this.color, required this.selected});

  final Color? color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final s = size.shortestSide;
    final r = s / 2 - 1;
    final tint = color ?? _aqua;
    final ring = s * 0.14;
    canvas
      ..drawCircle(c, r + 1, glow(tint.withValues(alpha: 0.55), 3))
      ..drawCircle(c, r, Paint()..color = _gold)
      ..drawCircle(c, r - ring, Paint()..color = selected ? tint : const Color(0xFF0A3A48));
    if (!selected) {
      canvas.drawCircle(
        c,
        (r - ring) * 0.6,
        Paint()
          ..color = tint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
    canvas
      ..drawArc(
        Rect.fromCircle(center: c, radius: (r - ring) * 0.75),
        math.pi * 1.1,
        math.pi * 0.4,
        false,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      )
      ..drawCircle(
        c,
        r,
        Paint()
          ..color = const Color(0xFF7A5A1E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
    final rivet = Paint()..color = const Color(0xFF7A5A1E);
    for (var k = 0; k < 4; k++) {
      final a = math.pi / 4 + k * math.pi / 2;
      canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * (r - ring / 2), s * 0.035, rivet);
    }
  }

  @override
  bool shouldRepaint(_PortholePainter old) => old.color != color || old.selected != selected;
}

/// A golden trident pointing north; sea green when locked.
class _TridentPainter extends CustomPainter {
  _TridentPainter({required this.locked});

  final bool locked;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final metal = locked ? _aqua : _gold;
    final stroke = Paint()
      ..color = metal
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.13
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Offset p(double x, double y) => c + Offset(x * r, y * r);
    final prongs = Path()
      ..moveTo(p(-0.45, -0.55).dx, p(-0.45, -0.55).dy)
      ..lineTo(p(-0.45, -0.2).dx, p(-0.45, -0.2).dy)
      ..quadraticBezierTo(p(-0.45, 0.05).dx, p(-0.45, 0.05).dy, p(0, 0.05).dx, p(0, 0.05).dy)
      ..quadraticBezierTo(p(0.45, 0.05).dx, p(0.45, 0.05).dy, p(0.45, -0.2).dx, p(0.45, -0.2).dy)
      ..lineTo(p(0.45, -0.55).dx, p(0.45, -0.55).dy);
    canvas
      ..drawPath(prongs, glow(metal.withValues(alpha: 0.5), 2))
      ..drawPath(prongs, stroke)
      ..drawLine(p(0, 0.85), p(0, -0.6), stroke);
    final tip = Paint()..color = metal;
    for (final x in [-0.45, 0.0, 0.45]) {
      final top = x == 0 ? -0.9 : -0.78;
      canvas.drawPath(Path()..addPolygon([p(x, top), p(x - 0.15, top + 0.25), p(x + 0.15, top + 0.25)], true), tip);
    }
  }

  @override
  bool shouldRepaint(_TridentPainter old) => old.locked != locked;
}
