import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../l10n/app_localizations.dart';
import '../map/city_map.dart';
import '../map/map_style.dart';
import '../widgets/line_badge.dart';
import 'ambient.dart';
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
  bool get animated => true;

  /// The propeller turns, bubbling.
  @override
  Widget bus(BuildContext context, String lineRef, double? bearing) {
    final right = facesRight(bearing, MapCamera.of(context).rotationRad);
    return MovingParts(
      still: _SubmarinePainter(lineRef, facingRight: right),
      over: (time) => _PropellerPainter(time, facingRight: right, phase: Ambient.phase(lineRef)),
    );
  }

  @override
  Widget stop(BuildContext context, {Color? color, required bool selected, required double size}) => CustomPaint(
        size: Size.square(size),
        painter: _PortholePainter(color: color, selected: selected),
      );

  /// A glowing jellyfish, pulsing as it swims; an anchor for a picked spot.
  @override
  Widget user(BuildContext context, {required bool manual}) => manual
      ? CustomPaint(
          size: const Size.square(34),
          painter: GlyphPainter(glyphs.anchor, fill: _gold, ink: _ink, halo: _gold.withValues(alpha: 0.6)),
        )
      : AmbientMotion(
          transform: (t) {
            final pulse = math.sin(t * 2.4);
            return Matrix4.translationValues(0, -2.2 * math.sin(t * 2.4 - 0.9), 0)
              ..scaleByDouble(1 + 0.07 * pulse, 1 - 0.07 * pulse, 1, 1);
          },
          child: CustomPaint(
            size: const Size.square(34),
            painter: GlyphPainter(glyphs.jellyfish, fill: const Color(0xFFFFA6E3), ink: const Color(0xFF2A0A30), halo: const Color(0xCCFF7AD9)),
          ),
        );

  @override
  Widget compass(BuildContext context, {required double rotation, required bool locked}) => Transform.rotate(
        angle: rotation,
        child: CustomPaint(size: const Size.square(30), painter: _TridentPainter(locked: locked)),
      );

  /// An octopus on a bed of sand, swaying with the seaweed, bubbles rising.
  @override
  Widget? plazaMayor(BuildContext context) => const AmbientPaint(_OctopusPainter.new);

  @override
  Widget? mapOverlay(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          AmbientPaint(_RaysPainter.new),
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

/// The octopus in Plaza Mayor, 100 units square: on a mound of sand with
/// a starfish, between two fronds of seaweed, all swaying, bubbles rising
/// from it now and then.
class _OctopusPainter extends PartsPainter {
  _OctopusPainter(super.time) : super(design: const Size.square(100));

  static const _sand = Color(0xFFB89F67);

  /// A frond of seaweed growing [height] up from [root], swaying with [t].
  static void _frond(Canvas canvas, Offset root, double height, double t, Color color) {
    final path = Path()..moveTo(root.dx, root.dy);
    const steps = 4;
    for (var i = 1; i <= steps; i++) {
      final f = i / steps;
      final sway = 5 * f * math.sin(t * 1.1 + f * 2.2);
      final side = (i.isEven ? 1 : -1) * 3.0;
      path.quadraticBezierTo(root.dx + sway + side, root.dy - height * (f - 0.5 / steps), root.dx + sway, root.dy - height * f);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  void paintParts(Canvas canvas, double t) {
    _frond(canvas, const Offset(17, 90), 46, t, const Color(0xFF2FA36B));
    _frond(canvas, const Offset(85, 91), 36, t + 1.7, const Color(0xFF3BBF7A));
    canvas.drawPath(
      Path()
        ..moveTo(8, 93)
        ..quadraticBezierTo(50, 76, 92, 93)
        ..quadraticBezierTo(50, 99, 8, 93),
      Paint()..shader = ui.Gradient.linear(const Offset(0, 84), const Offset(0, 97), [_sand, shade(_sand, -0.2)]),
    );
    // A starfish.
    final star = Path();
    for (var k = 0; k < 10; k++) {
      final a = -math.pi / 2 + k * math.pi / 5;
      final p = const Offset(74, 90) + Offset(math.cos(a), math.sin(a) * 0.6) * (k.isEven ? 5.5 : 2.2);
      k == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(star..close(), Paint()..color = const Color(0xFFFF9F43));
    // The octopus, breathing and swaying on the sand.
    final glyph = glyphs.octopus;
    const height = 52.0;
    final width = glyph.width * height / glyph.height;
    final breath = math.sin(t * 2);
    canvas
      ..save()
      ..translate(50, 89)
      ..rotate(0.06 * math.sin(t * 0.9))
      ..scale(1 - 0.03 * breath, 1 + 0.04 * breath);
    glyph.paint(canvas, Offset(-width / 2, -height), height, fill: _coral, line: _ink);
    canvas.restore();
    // Bubbles from its head, wobbling up.
    const life = 2.8;
    for (var i = 0; i < 3; i++) {
      final p = (t / life + i / 3) % 1;
      final c = Offset(54 + 3 * math.sin(t * 3 + i * 2) + i * 3, 36 - 34 * p);
      canvas
        ..save()
        ..translate(c.dx, c.dy);
      _bubble(canvas, 3 + 3 * p, 0.6 + 0.4 * (1 - p));
      canvas.restore();
    }
  }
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

/// Shafts of light slanting down from the surface, swaying as the surface
/// moves, and now and then a shoal of fish passing in the gloom.
class _RaysPainter extends CustomPainter {
  _RaysPainter(this.time) : super(repaint: time);

  final ValueListenable<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final w = size.width, h = size.height;
    for (final (i, (x, width, alpha)) in const [(0.12, 40.0, 0.07), (0.38, 70.0, 0.06), (0.6, 30.0, 0.08), (0.84, 55.0, 0.05)].indexed) {
      final top = x * w + 14 * math.sin(t * 0.21 + i * 1.7);
      final lean = h * (0.3 + 0.04 * math.sin(t * 0.13 + i));
      final bright = alpha * (0.75 + 0.25 * math.sin(t * 0.5 + i * 2.3));
      final ray = Path()
        ..moveTo(top, 0)
        ..lineTo(top + width, 0)
        ..lineTo(top + width * 2.2 + lean, h * 0.8)
        ..lineTo(top + lean, h * 0.8)
        ..close();
      canvas.drawPath(
        ray,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(top, 0),
            Offset(top + lean, h * 0.8),
            [const Color(0xFFCFFFF6).withValues(alpha: bright), const Color(0x00CFFFF6)],
          ),
      );
    }
    _shoal(canvas, size, t);
  }

  // Where each fish swims in the shoal, and how big it is.
  static const _fish = [(0.0, 0.0, 1.0), (16.0, -9.0, 0.8), (18.0, 8.0, 0.9), (33.0, -2.0, 0.75), (34.0, 13.0, 0.7), (48.0, 5.0, 0.8), (50.0, -11.0, 0.65)];

  /// A shoal crossing the screen for 16 seconds of every 45, first ten
  /// seconds in; this way and that in turn, at a height of its own.
  static void _shoal(Canvas canvas, Size size, double t) {
    const every = 45.0, crossing = 16.0;
    final n = ((t + every - 10) / every).floor();
    final into = (t + every - 10) % every;
    if (into > crossing) return;
    final leftward = n.isEven;
    final travel = size.width + 160;
    final head = leftward ? size.width + 40 - travel * into / crossing : -40 + travel * into / crossing;
    final y = size.height * (0.4 + 0.3 * ((n * 0.618) % 1)) + 14 * math.sin(into * 0.5);
    final body = Paint()..color = const Color(0xFF021A22).withValues(alpha: 0.5);
    for (final (i, (dx, dy, k)) in _fish.indexed) {
      final c = Offset(head + (leftward ? dx : -dx), y + dy + 2 * math.sin(t * 1.3 + i));
      final flick = 0.35 * math.sin(t * 9 + i * 1.9);
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..scale(leftward ? 1.3 * k : -1.3 * k, 1.3 * k)
        ..drawOval(const Rect.fromLTRB(-7, -2.6, 5, 2.6), body)
        ..translate(4.5, 0)
        ..rotate(flick)
        ..drawPath(
          Path()
            ..moveTo(0, 0)
            ..lineTo(5, -3)
            ..lineTo(5, 3)
            ..close(),
          body,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_RaysPainter old) => old.time != time;
}

// ---------------------------------------------------------------------------
// Markers.

/// A submarine in the line's colour, its number in a porthole; facing the
/// way it goes.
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
    // Fins, the hull and the tower; the propeller is [_PropellerPainter]'s.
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
    // Glows as strokes and gradients, not blurs: there may be fifty of
    // these on the map.
    paintHalo(canvas, hull, _aqua.withValues(alpha: 0.35), spread: 5);
    canvas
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
      ..drawPath(hull, ink..strokeWidth = 1.2);
    // A light on the nose.
    paintGlow(canvas, const Offset(7.5, 24), 8, _aqua.withValues(alpha: 0.9));
    canvas.drawCircle(const Offset(7.5, 24), 1.4, Paint()..color = Colors.white);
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

/// A submarine's propeller turning, and bubbles streaming from it.
class _PropellerPainter extends PartsPainter {
  _PropellerPainter(super.time, {required super.facingRight, required super.phase}) : super(design: _SubmarinePainter.design);

  @override
  void paintParts(Canvas canvas, double t) {
    const life = 1.8;
    for (var i = 0; i < 3; i++) {
      final age = (t / life + i / 3) % 1;
      final rise = 1 - (1 - age) * (1 - age);
      canvas.drawCircle(
        Offset(71.5 + 7 * rise, 23 + (i - 1) * 3 - 10 * age),
        0.8 + 1.3 * age,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.8 * (1 - age * age))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9,
      );
    }
    // The blades, seen edge on as they turn.
    final blade = Rect.fromCenter(center: const Offset(69, 23), width: 3.4, height: 13 * (0.3 + 0.7 * math.cos(t * 9).abs()));
    canvas
      ..drawOval(blade, Paint()..color = _gold)
      ..drawOval(
        blade,
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
  }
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
    paintGlow(canvas, c, r + 6, tint.withValues(alpha: 0.55), solid: (r - 1) / (r + 6));
    canvas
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
