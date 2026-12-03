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

/// A hero's colours: forest green and gold, on an old map's cream.
const _green = Color(0xFF2E6B34);
const _gold = Color(0xFFE0B12E);
const _cream = Color(0xFFF7F1DA);
const _ink = Color(0xFF24301B);

/// Carved runes, dim and glowing.
const _runeDim = Color(0xFF4D5148);
const _runeGlow = Color(0xFF7FDBFF);

/// A land of legend, as an adventure game's overworld: meadows and dirt
/// roads, round trees in the woods, red roofs, castle stone for the
/// landmarks and bright blue water. Buses are fairies, the user a heart,
/// stops waypoint stones; a legendary sword waits in Plaza Mayor. Always
/// light.
class LegendLook extends AppLook {
  const LegendLook();

  @override
  String get id => 'legend';

  @override
  String title(AppLocalizations t) => t.lookLegend;

  @override
  String subtitle(AppLocalizations t) => t.lookLegendSub;

  @override
  Brightness? get brightness => Brightness.light;

  @override
  ThemeData theme(Brightness brightness) => withLook(_theme);

  @override
  MapStyle mapStyle(Brightness brightness) => _mapStyle;

  @override
  Size busSize({required bool heading}) => _FairyPainter.design;

  @override
  bool get animated => true;

  /// The fairy bobs, its wings beat, and sparkles trail behind it.
  @override
  Widget bus(BuildContext context, String lineRef, double? bearing) {
    final heading = bearing == null ? null : screenHeading(bearing, MapCamera.of(context).rotationRad);
    final phase = Ambient.phase(lineRef);
    return AmbientMotion(
      transform: (t) => Matrix4.translationValues(0, -1.8 * math.sin(t * 2.2 + phase), 0),
      child: MovingParts(
        under: (time) => _WingsPainter(time, lineRef: lineRef, heading: heading, phase: phase),
        still: _FairyPainter(lineRef),
      ),
    );
  }

  @override
  Widget stop(BuildContext context, {Color? color, required bool selected, required double size}) => CustomPaint(
        size: Size.square(size),
        painter: _WaypointPainter(color: color, selected: selected),
      );

  /// A heart in its container, beating; a pillar of light for a picked
  /// spot.
  @override
  Widget user(BuildContext context, {required bool manual}) => manual
      ? const CustomPaint(size: Size.square(34), painter: _BeaconPainter())
      : AmbientMotion(
          transform: (t) {
            // Lub-dub, once every 1.2 seconds.
            final beat = t % 1.2;
            double pulse(double at) => math.exp(-math.pow((beat - at) / 0.06, 2));
            final k = 1 + 0.1 * (pulse(0.1) + 0.6 * pulse(0.32));
            return Matrix4.diagonal3Values(k, k, 1);
          },
          child: const CustomPaint(size: Size.square(34), painter: _HeartPainter()),
        );

  @override
  Widget compass(BuildContext context, {required double rotation, required bool locked}) => Transform.rotate(
        angle: rotation,
        child: CustomPaint(size: const Size.square(30), painter: _CompassPainter(locked: locked)),
      );

  /// A legendary sword in its pedestal, in a shaft of light.
  @override
  Widget? plazaMayor(BuildContext context) =>
      const MovingParts(under: _SunbeamPainter.new, still: _ShrinePainter(), over: _SwordGleamPainter.new);

  /// Motes of light drifting up, and now and then a rooster dashing by.
  @override
  Widget? mapOverlay(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          vignette(const Color(0x4D173D12), from: 0.6),
          const Drift(bit: _mote, density: 0.22, minSize: 1.6, maxSize: 3.2, speed: -9, sway: 16),
          const AmbientPaint(_RoosterPainter.new),
        ],
      );
}

/// A mote of light.
void _mote(Canvas canvas, double size, double seed) {
  paintGlow(canvas, Offset.zero, size * 2.4, const Color(0xFFFFE680).withValues(alpha: 0.5 + 0.3 * seed));
  canvas.drawCircle(Offset.zero, size * 0.45, Paint()..color = const Color(0xFFFFFDE8));
}

/// A four-pointed sparkle [size] from its centre to each point.
void _sparkle(Canvas canvas, Offset c, double size, Color color) {
  if (size <= 0.2) return;
  final path = Path()
    ..moveTo(c.dx, c.dy - size)
    ..quadraticBezierTo(c.dx, c.dy, c.dx + size, c.dy)
    ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + size)
    ..quadraticBezierTo(c.dx, c.dy, c.dx - size, c.dy)
    ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - size)
    ..close();
  canvas.drawPath(path, Paint()..color = color);
}

/// A rooster dashing across the lower screen for ten seconds of every forty,
/// stopping halfway to peck; this way and that in turn.
class _RoosterPainter extends CustomPainter {
  _RoosterPainter(this.time) : super(repaint: time);

  final ValueListenable<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    const every = 40.0, crossing = 10.0, height = 30.0;
    final t = time.value;
    final n = ((t + every - 18) / every).floor();
    final into = (t + every - 18) % every;
    if (into > crossing) return;
    final glyph = glyphs.rooster;
    final width = glyph.width * height / glyph.height;
    // How far across, 0 to 1: a dash, a stop to peck, a dash off.
    final (f, running) = switch (into) {
      < 3.5 => (0.45 * into / 3.5, true),
      < 5.5 => (0.45, false),
      _ => (0.45 + 0.55 * (into - 5.5) / 4.5, true),
    };
    final rightward = n.isEven;
    final x = -width + (size.width + 2 * width) * (rightward ? f : 1 - f);
    final ground = size.height * (0.7 + 0.18 * ((n * 0.618) % 1));
    final hop = running ? 3.5 * math.sin(into * 14).abs() : 0.0;
    final peck = running ? 0.0 : 0.4 * math.max(0.0, math.sin((into - 3.5) * 9));
    canvas
      ..drawOval(
        Rect.fromCenter(center: Offset(x, ground), width: width * 0.75 * (1 - hop / 12), height: 3.5),
        Paint()..color = _ink.withValues(alpha: 0.2),
      )
      ..save()
      ..translate(x, ground - hop);
    // The drawing faces left: mirrored to run right. Pecking tips it
    // forward about its feet.
    if (rightward) canvas.scale(-1, 1);
    canvas.rotate(-peck);
    glyph.paint(canvas, Offset(-width / 2, -height), height, fill: Colors.white, line: _ink);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RoosterPainter old) => old.time != time;
}

// ---------------------------------------------------------------------------
// App theme.

final ThemeData _theme = () {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: _green,
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFC3E5B4),
    onPrimaryContainer: Color(0xFF0B2A10),
    secondary: Color(0xFF85660F),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFF6E2A0),
    onSecondaryContainer: Color(0xFF2E2200),
    tertiary: Color(0xFF2D6EA6),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFCDE5FA),
    onTertiaryContainer: Color(0xFF0A2540),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFF9DEDC),
    onErrorContainer: Color(0xFF410E0B),
    surface: Color(0xFFF6F3E2),
    onSurface: _ink,
    onSurfaceVariant: Color(0xFF4F5B45),
    surfaceContainerLowest: Color(0xFFFCFAF0),
    surfaceContainerLow: Color(0xFFF1EFDA),
    surfaceContainer: Color(0xFFEBEBD2),
    surfaceContainerHigh: Color(0xFFE5E6CB),
    surfaceContainerHighest: Color(0xFFDFE1C4),
    outline: Color(0xFF79866C),
    outlineVariant: Color(0xFFC6CCB2),
    inverseSurface: Color(0xFF2C3325),
    onInverseSurface: Color(0xFFF1F0E0),
    inversePrimary: Color(0xFFA2D497),
    surfaceTint: _green,
  );
  return lookThemeData(
    scheme: scheme,
    font: 'Nunito',
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    text: lookTextTheme(
      brightness: Brightness.light,
      body: 'Nunito',
      title: 'Almendra',
      color: _ink,
      titleWeight: FontWeight.w700,
      titleSpacing: 0.3,
    ),
  );
}();

// ---------------------------------------------------------------------------
// Map.

final MapStyle _mapStyle = () {
  // Dirt roads, paler and wider on the main ones.
  const roadFill = {
    MapKind.service: Color(0xFFE4D19C),
    MapKind.pedestrian: Color(0xFFEDE1BA),
    MapKind.street: Color(0xFFEAD7A2),
    MapKind.tertiary: Color(0xFFEEDBA6),
    MapKind.secondary: Color(0xFFF2E1AD),
    MapKind.primary: Color(0xFFF6E7B8),
    MapKind.trunk: Color(0xFFF3D892),
    MapKind.motorway: Color(0xFFF3D892),
  };
  const verge = Color(0xFF9C8150);
  const water = Color(0xFF4FA3DD), shore = Color(0xFF2B6E9E);
  const timber = Color(0xFF6B4A2A);
  final layers = <MapLayer>[
    const AreaLayer({MapKind.farmland}, fill: Color(0xFFC6D68A), pattern: 'furrows'),
    const AreaLayer({MapKind.wood}, fill: Color(0xFF7DB45E), pattern: 'trees'),
    const AreaLayer({MapKind.residential}, fill: Color(0xFFC4DB97)),
    const AreaLayer({MapKind.commercial}, fill: Color(0xFFCDDB9E)),
    const AreaLayer({MapKind.industrial}, fill: Color(0xFFC8CDA2)),
    const AreaLayer({MapKind.institution}, fill: Color(0xFFCADC9F)),
    const AreaLayer({MapKind.cemetery}, fill: Color(0xFFA9C68A), pattern: 'graves'),
    const AreaLayer({MapKind.park}, fill: Color(0xFF98C96A), pattern: 'flowers'),
    const AreaLayer({MapKind.sport}, fill: Color(0xFFA3CE74), pattern: 'grass'),
    const AreaLayer({MapKind.parking}, fill: Color(0xFFD7D1AA)),
    const AreaLayer({MapKind.pedestrianArea}, fill: Color(0xFFE9DEBB), pattern: 'cobbles', outline: Color(0xFFAE9B6E), outlineWidth: 0.6),
    const AreaLayer({MapKind.water}, fill: water, pattern: 'ripples', outline: shore, outlineWidth: 1.2, outlineMinZoom: 12),
    LineLayer(const {MapKind.river}, color: shore, width: riverWidth.plus(1.6)),
    const LineLayer({MapKind.river}, color: water, width: riverWidth),
    const LineLayer({MapKind.stream}, color: water, width: streamWidth),
    const AreaLayer({MapKind.bridgeArea}, fill: Color(0xFFB98A58), outline: timber, outlineWidth: 0.9),
    // Red roofs; castle stone for the landmarks.
    const AreaLayer({MapKind.building},
        fill: Color(0xFFDDA486), pattern: 'tiles', outline: Color(0xFF94593F), outlineWidth: 0.7, minZoom: 14),
    const AreaLayer({MapKind.landmark},
        fill: Color(0xFFC9C7BD), pattern: 'bricks', outline: Color(0xFF4B4F5E), outlineWidth: 1.2, outlineMinZoom: 14, minZoom: 13),
    for (final (kind, width) in roadKinds)
      LineLayer({kind}, color: verge.withValues(alpha: 0.45), width: width, level: LevelFilter.tunnels, dash: const [4, 3]),
    for (final (kind, width) in roadKinds) LineLayer({kind}, color: verge, width: width.plus(1.6)),
    const LineLayer({MapKind.path}, color: Color(0xFF8A6E3E), width: pathWidth, dash: [3, 2.5]),
    for (final (kind, width) in roadKinds) LineLayer({kind}, color: roadFill[kind]!, width: width),
    const LineLayer({MapKind.rail}, color: Color(0xFF5E5246), width: railWidth, cap: StrokeCap.butt),
    LineLayer(const {MapKind.rail}, color: const Color(0xFF5E5246), width: railWidth.plus(3), cap: StrokeCap.butt, dash: const [1, 5]),
    const LineLayer({MapKind.path}, color: Color(0xFF8A6E3E), width: pathWidth, level: LevelFilter.bridges, dash: [3, 2.5]),
    // Bridges of timber.
    for (final (kind, width) in roadKinds) ...[
      LineLayer({kind}, color: timber, width: width.plus(2.6), level: LevelFilter.bridges, cap: StrokeCap.butt),
      LineLayer({kind}, color: roadFill[kind]!, width: width, level: LevelFilter.bridges),
    ],
    const LineLayer({MapKind.rail}, color: Color(0xFF5E5246), width: railWidth, level: LevelFilter.bridges, cap: StrokeCap.butt),
  ];
  final halo = _cream.withValues(alpha: 0.9);
  return MapStyle(
    id: 'legend',
    background: const Color(0xFFB2D383),
    decor: VectorDecor(patterns: _patterns, texture: _meadow),
    layers: layers,
    labels: {
      LabelKind.street: LabelLook(
        color: _ink,
        halo: halo,
        fontFamily: 'Nunito',
        weight: FontWeight.w700,
        size: const ZoomCurve([(15, 10), (16, 11), (17, 12), (18, 13)]).capped(13),
      ),
      LabelKind.majorRoad: LabelLook(
        color: _ink,
        halo: halo,
        fontFamily: 'Nunito',
        weight: FontWeight.w800,
        size: const ZoomCurve([(13, 10), (15, 11), (17, 12.5), (18, 13.5)]).capped(13.5),
      ),
      LabelKind.water: LabelLook(
        color: const Color(0xFF184C78),
        halo: halo,
        fontFamily: 'Nunito',
        weight: FontWeight.w700,
        italic: true,
        size: const ZoomCurve([(13, 11), (16, 13)]).capped(14),
      ),
      LabelKind.town: LabelLook(
        color: const Color(0xFF1D4A22),
        halo: halo,
        haloWidth: 2.5,
        fontFamily: 'Almendra',
        weight: FontWeight.w700,
        letterSpacing: 1.5,
        size: const ZoomCurve([(11, 12.5), (13, 15), (14, 16)]).capped(17),
      ),
      LabelKind.suburb: LabelLook(
        color: _ink.withValues(alpha: 0.85),
        halo: halo,
        haloWidth: 2,
        fontFamily: 'Almendra',
        weight: FontWeight.w700,
        letterSpacing: 1.2,
        upperCase: true,
        size: const ZoomCurve([(13, 10.5), (15, 12), (16, 13)]).capped(13),
      ),
      LabelKind.neighbourhood: LabelLook(
        color: _ink.withValues(alpha: 0.8),
        halo: halo,
        haloWidth: 2,
        fontFamily: 'Almendra',
        weight: FontWeight.w700,
        size: const ZoomCurve([(15, 11), (17, 12.5)]).capped(12.5),
      ),
      LabelKind.area: LabelLook(
        color: const Color(0xFF2C5A20),
        halo: halo,
        fontFamily: 'Nunito',
        weight: FontWeight.w700,
        italic: true,
        size: const ZoomCurve([(15, 10), (17, 11.5)]).capped(12),
      ),
    },
  );
}();

/// Meadow light and shade over everything, faintly: patches of darker
/// grass, and a fine grain (multiplied over the map).
Uint8List _meadow(int side) {
  final out = Uint8List(side * side * 4);
  final rnd = math.Random(4);
  for (var y = 0; y < side; y++) {
    for (var x = 0; x < side; x++) {
      final patch = tileNoise(x.toDouble(), y.toDouble(), side, 5, 21);
      final fine = tileNoise(x.toDouble(), y.toDouble(), side, 24, 22);
      // How dark, 0 to about 0.12.
      final d = 0.07 * patch * patch + 0.03 * fine + 0.02 * rnd.nextDouble();
      final i = (y * side + x) * 4;
      out[i] = (255 * (1 - d * 1.1)).round();
      out[i + 1] = (255 * (1 - d * 0.6)).round();
      out[i + 2] = (255 * (1 - d * 1.3)).round();
      out[i + 3] = 255;
    }
  }
  return out;
}

final _patterns = <PatternArt>[
  (
    // Round trees, as on an adventure's overworld.
    'trees',
    const Size(16, 16),
    (c) {
      for (final o in const [Offset(4.5, 4.5), Offset(12, 11.5)]) {
        c
          ..drawOval(Rect.fromCenter(center: o + const Offset(0.6, 2.6), width: 6.4, height: 2.4), Paint()..color = const Color(0x732C5A22))
          ..drawCircle(o, 3.1, Paint()..color = const Color(0xFF3D7A34))
          ..drawCircle(o + const Offset(-0.9, -0.9), 1.5, Paint()..color = const Color(0xFF68AA4D))
          ..drawCircle(
            o,
            3.1,
            Paint()
              ..color = const Color(0xFF214A1C)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.5,
          );
      }
    },
  ),
  ('grass', const Size(16, 16), (c) => _tufts(c, const [Offset(4, 6), Offset(12, 13), Offset(11.5, 4)])),
  (
    'flowers',
    const Size(16, 16),
    (c) {
      _tufts(c, const [Offset(12, 13), Offset(3.5, 5)]);
      for (final (o, petal) in const [(Offset(5, 12), Color(0xFFFFFFFF)), (Offset(12, 5), Color(0xFFF06A6A))]) {
        final paint = Paint()..color = petal;
        for (var k = 0; k < 4; k++) {
          final a = k * math.pi / 2;
          c.drawCircle(o + Offset(math.cos(a), math.sin(a)) * 0.9, 0.7, paint);
        }
        c.drawCircle(o, 0.5, Paint()..color = const Color(0xFFF2C230));
      }
    },
  ),
  (
    'furrows',
    const Size(16, 8),
    (c) => c.drawLine(
          const Offset(0, 4),
          const Offset(16, 4),
          Paint()
            ..color = const Color(0x5A6E8A40)
            ..strokeWidth = 0.7,
        ),
  ),
  (
    'graves',
    const Size(16, 16),
    (c) {
      for (final o in const [Offset(4, 5), Offset(12, 12)]) {
        final stone = RRect.fromRectAndCorners(
          Rect.fromCenter(center: o, width: 3, height: 3.6),
          topLeft: const Radius.circular(1.4),
          topRight: const Radius.circular(1.4),
        );
        c
          ..drawRRect(stone, Paint()..color = const Color(0xFFB8B9AF))
          ..drawRRect(
            stone,
            Paint()
              ..color = const Color(0xFF5B5E55)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.45,
          );
      }
    },
  ),
  (
    'cobbles',
    const Size(8, 8),
    (c) {
      final edge = Paint()
        ..color = const Color(0x5A9C8655)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.45;
      for (final r in const [Rect.fromLTWH(0.6, 0.6, 3.2, 2.6), Rect.fromLTWH(4.6, 4.4, 3.0, 2.8), Rect.fromLTWH(4.4, 0.8, 2.6, 2.2)]) {
        c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(1)), edge);
      }
    },
  ),
  (
    'ripples',
    const Size(32, 16),
    (c) {
      final wave = Paint()
        ..color = const Color(0x8CFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..strokeCap = StrokeCap.round;
      for (final o in const [Offset(8, 5), Offset(24, 12)]) {
        c.drawPath(
          Path()
            ..moveTo(o.dx - 3, o.dy)
            ..quadraticBezierTo(o.dx - 1.5, o.dy - 1.4, o.dx, o.dy)
            ..quadraticBezierTo(o.dx + 1.5, o.dy + 1.4, o.dx + 3, o.dy),
          wave,
        );
      }
    },
  ),
  (
    // Castle stone.
    'bricks',
    const Size(8, 8),
    (c) {
      final joint = Paint()
        ..color = const Color(0x334B4F5E)
        ..strokeWidth = 0.5;
      c
        ..drawLine(const Offset(0, 0.25), const Offset(8, 0.25), joint)
        ..drawLine(const Offset(0, 4.25), const Offset(8, 4.25), joint)
        ..drawLine(const Offset(2, 0.25), const Offset(2, 4.25), joint)
        ..drawLine(const Offset(6, 4.25), const Offset(6, 8), joint);
    },
  ),
  (
    // Rows of roof tiles.
    'tiles',
    const Size(8, 8),
    (c) {
      final edge = Paint()
        ..color = const Color(0x3D94593F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5;
      for (final (y, shift) in const [(0.0, 0.0), (4.0, 2.0)]) {
        for (var x = shift - 4; x <= 8; x += 4) {
          c.drawArc(Rect.fromLTWH(x, y, 4, 4), 0, math.pi, false, edge);
        }
      }
    },
  ),
];

/// Tufts of grass at [spots].
void _tufts(Canvas c, List<Offset> spots) {
  final blade = Paint()
    ..color = const Color(0x8C4E8A3A)
    ..strokeWidth = 0.6
    ..strokeCap = StrokeCap.round;
  for (final o in spots) {
    c
      ..drawLine(o, o + const Offset(-1.2, -2.2), blade)
      ..drawLine(o, o + const Offset(0, -2.8), blade)
      ..drawLine(o, o + const Offset(1.2, -2.2), blade);
  }
}

// ---------------------------------------------------------------------------
// Markers.

/// A fairy: an orb of light in the line's colour with its number. Its
/// glow, wings and trail are [_WingsPainter]'s.
class _FairyPainter extends CustomPainter {
  const _FairyPainter(this.lineRef);

  final String lineRef;

  static const design = Size.square(52);
  static const centre = Offset(26, 26);
  static const radius = 11.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / design.width, size.height / design.height);
    final color = LineColors.of(lineRef);
    const c = centre, r = radius;
    canvas
      ..drawCircle(c, r, Paint()..color = color)
      // Lit from within, brightest up and to the left.
      ..drawCircle(
        c,
        r,
        Paint()
          ..shader = ui.Gradient.radial(
            c + const Offset(-4, -4.5),
            r * 1.3,
            [Colors.white.withValues(alpha: 0.4), Colors.white.withValues(alpha: 0)],
          ),
      )
      ..drawCircle(
        c,
        r,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      )
      ..drawCircle(
        c,
        r + 1,
        Paint()
          ..color = _ink.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6,
      );
    paintCentredText(
      canvas,
      lineRef,
      c + const Offset(0, 0.5),
      TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900, fontSize: 12, color: LineColors.onColor(lineRef)),
      maxWidth: 2 * r - 4,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FairyPainter old) => old.lineRef != lineRef;
}

/// A fairy's glow breathing, its wings beating, and sparkles trailing
/// behind it when it's known which way it's heading (radians clockwise
/// from screen up).
class _WingsPainter extends PartsPainter {
  _WingsPainter(super.time, {required this.lineRef, required this.heading, required super.phase})
      : super(design: _FairyPainter.design, tag: (lineRef, heading));

  final String lineRef;
  final double? heading;

  @override
  void paintParts(Canvas canvas, double t) {
    final color = LineColors.of(lineRef);
    const c = _FairyPainter.centre, r = _FairyPainter.radius;
    final light = Color.lerp(color, Colors.white, 0.35)!;
    paintGlow(canvas, c, 24, light.withValues(alpha: 0.55 + 0.15 * math.sin(t * 2.6)), solid: 0.3);
    final h = heading;
    if (h != null) {
      final back = Offset(-math.sin(h), math.cos(h));
      final side = Offset(back.dy, -back.dx);
      const life = 1.1;
      for (var i = 0; i < 4; i++) {
        final age = (t / life + i / 4) % 1;
        final at = c + back * (r + 1 + 11 * age) + side * (2.5 * math.sin(t * 5 + i * 2.1));
        _sparkle(canvas, at, 3.4 * (1 - age), (i.isEven ? _gold : Colors.white).withValues(alpha: 0.95 * (1 - age)));
      }
    }
    // Two pairs of wings, seen edge on as they beat.
    final open = 0.4 + 0.6 * math.cos(t * 13).abs();
    final wing = Paint()..color = Colors.white.withValues(alpha: 0.65);
    final edge = Paint()
      ..color = Color.lerp(color, _ink, 0.2)!.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (final s in const [-1.0, 1.0]) {
      for (final (dy, w, height, tilt) in const [(-5.5, 15.0, 9.0, 0.55), (5.0, 10.0, 6.0, -0.45)]) {
        final oval = Rect.fromCenter(center: Offset.zero, width: w * open, height: height);
        canvas
          ..save()
          ..translate(c.dx + s * (r * 0.55 + w * open / 2), c.dy + dy)
          ..rotate(-s * tilt)
          ..drawOval(oval, wing)
          ..drawOval(oval, edge)
          ..restore();
      }
    }
  }
}

/// A waypoint stone with a rune ring, in the line's colour when given;
/// glowing and filled when selected.
class _WaypointPainter extends CustomPainter {
  const _WaypointPainter({required this.color, required this.selected});

  final Color? color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 1;
    final rune = color ?? const Color(0xFF2F9BE8);
    final face = c - Offset(0, r * 0.1);
    if (selected) paintGlow(canvas, c, r + 6, rune.withValues(alpha: 0.6), solid: r / (r + 6));
    canvas
      ..drawCircle(c, r, Paint()..color = const Color(0xFF7D8178))
      ..drawCircle(face, r * 0.82, Paint()..color = const Color(0xFFBDC0B5))
      ..drawCircle(
        c,
        r,
        Paint()
          ..color = const Color(0xFF34372F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
    if (selected) {
      canvas
        ..drawCircle(face, r * 0.56, Paint()..color = rune)
        ..drawCircle(face, r * 0.2, Paint()..color = Colors.white.withValues(alpha: 0.9));
    } else {
      canvas.drawCircle(
        face,
        r * 0.45,
        Paint()
          ..color = rune
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.24,
      );
    }
  }

  @override
  bool shouldRepaint(_WaypointPainter old) => old.color != color || old.selected != selected;
}

/// A heart container: a red heart in a shell of glass, rimmed in gold.
class _HeartPainter extends CustomPainter {
  const _HeartPainter();

  /// A heart [w] wide, centred on [c].
  static Path shape(Offset c, double w) {
    final h = w * 0.9, x = c.dx, top = c.dy - h / 2;
    return Path()
      ..moveTo(x, top + h * 0.3)
      ..cubicTo(x - w * 0.08, top + h * 0.02, x - w * 0.5, top - h * 0.02, x - w * 0.5, top + h * 0.32)
      ..cubicTo(x - w * 0.5, top + h * 0.6, x - w * 0.14, top + h * 0.78, x, top + h)
      ..cubicTo(x + w * 0.14, top + h * 0.78, x + w * 0.5, top + h * 0.6, x + w * 0.5, top + h * 0.32)
      ..cubicTo(x + w * 0.5, top - h * 0.02, x + w * 0.08, top + h * 0.02, x, top + h * 0.3)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero) + Offset(0, size.height * 0.03);
    final w = size.width * 0.88;
    final shell = shape(c, w);
    final heart = shape(c + Offset(0, w * 0.04), w * 0.6);
    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round;
    paintGlow(canvas, c, size.width * 0.58, const Color(0x59FF6B5E));
    canvas
      ..drawPath(shell, Paint()..color = Colors.white.withValues(alpha: 0.5))
      ..drawPath(shell, stroke(const Color(0xFF4A3000), 3.4))
      ..drawPath(shell, stroke(_gold, 1.8))
      ..drawPath(heart, Paint()..shader = ui.Gradient.linear(c - Offset(w * 0.3, w * 0.3), c + Offset(w * 0.2, w * 0.3), const [Color(0xFFFF7A70), Color(0xFFC21F1F)]))
      ..drawPath(heart, stroke(const Color(0xFF4A0B0B), 1.1))
      ..save()
      ..translate(c.dx - w * 0.15, c.dy - w * 0.08)
      ..rotate(-0.6)
      ..drawOval(Rect.fromCenter(center: Offset.zero, width: w * 0.14, height: w * 0.08), Paint()..color = Colors.white.withValues(alpha: 0.85))
      ..restore()
      // The glass catching the light.
      ..drawArc(
        Rect.fromCircle(center: c + Offset(-w * 0.25, -w * 0.12), radius: w * 0.17),
        math.pi * 1.05,
        math.pi * 0.5,
        false,
        stroke(Colors.white.withValues(alpha: 0.9), 1.3)..strokeCap = StrokeCap.round,
      );
  }

  @override
  bool shouldRepaint(_HeartPainter old) => false;
}

/// A waypoint: a pillar of light rising from a golden ring on the spot.
class _BeaconPainter extends CustomPainter {
  const _BeaconPainter();

  static const _blue = Color(0xFF1E90E8);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final base = size.center(Offset.zero);
    // The pillar, fading as it rises above the box.
    final pillar = Rect.fromLTRB(base.dx - w * 0.17, base.dy - w * 0.9, base.dx + w * 0.17, base.dy);
    final core = Rect.fromLTRB(base.dx - w * 0.06, base.dy - w * 0.8, base.dx + w * 0.06, base.dy);
    final ring = Rect.fromCenter(center: base, width: w * 0.66, height: w * 0.26);
    paintGlow(canvas, base, w * 0.5, _blue.withValues(alpha: 0.45));
    canvas
      ..drawRect(pillar, Paint()..shader = ui.Gradient.linear(pillar.bottomCenter, pillar.topCenter, [_blue.withValues(alpha: 0.9), _blue.withValues(alpha: 0)]))
      ..drawRect(core, Paint()..shader = ui.Gradient.linear(core.bottomCenter, core.topCenter, [Colors.white, Colors.white.withValues(alpha: 0)]))
      ..drawOval(
        ring,
        Paint()
          ..color = const Color(0xFF4A3000)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4,
      )
      ..drawOval(
        ring,
        Paint()
          ..color = _gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
  }

  @override
  bool shouldRepaint(_BeaconPainter old) => false;
}

/// An adventurer's compass: a gold ring, a red needle pointing north;
/// the ring green when locked.
class _CompassPainter extends CustomPainter {
  const _CompassPainter({required this.locked});

  final bool locked;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 1;
    canvas
      ..drawCircle(c, r, Paint()..color = _cream)
      ..drawCircle(
        c,
        r - 1.3,
        Paint()
          ..color = locked ? _green : _gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      )
      ..drawCircle(
        c,
        r,
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
    const NeedlePainter(north: Color(0xFFD7372B), south: Color(0xFFA3AAB0), pin: _gold).paint(canvas, size);
  }

  @override
  bool shouldRepaint(_CompassPainter old) => old.locked != locked;
}

// ---------------------------------------------------------------------------
// Plaza Mayor.

/// The legendary sword in Plaza Mayor, 100 units square: thrust into a
/// two-tiered stone pedestal carved with runes, in a grassy clearing. The
/// light falling on it is [_SunbeamPainter]'s; its gleam, the runes'
/// glow and the motes rising round it are [_SwordGleamPainter]'s.
class _ShrinePainter extends CustomPainter {
  const _ShrinePainter();

  /// The gem in the sword's guard.
  static const gem = Offset(50, 31.5);

  /// The blade, from the guard down into the stone.
  static final blade = Path()..addPolygon(const [Offset(46.8, 32), Offset(53.2, 32), Offset(52.8, 71.5), Offset(47.2, 71.5)], true);

  /// Runes round the front of the pedestal's lower tier: where, across.
  static const runes = [30.0, 38.0, 46.0, 54.0, 62.0, 70.0];

  /// Where the rune at [x] is, halfway down the tier's curved face.
  static Offset rune(double x) => Offset(x, 83 + 6.5 * math.sqrt(1 - math.pow((x - 50) / 30, 2)));

  /// Carves rune [kind] (0 to 2) at [at] with [paint].
  static void carve(Canvas canvas, Offset at, int kind, Paint paint) {
    canvas
      ..save()
      ..translate(at.dx, at.dy);
    switch (kind) {
      case 0:
        canvas.drawCircle(Offset.zero, 1.4, paint);
      case 1:
        canvas
          ..drawLine(const Offset(0, -1.8), const Offset(0, 1.8), paint)
          ..drawLine(const Offset(0, -0.4), const Offset(1.3, -1.6), paint)
          ..drawLine(const Offset(0, 0.4), const Offset(-1.3, 1.6), paint);
      default:
        canvas.drawPath(
          Path()
            ..moveTo(-1.7, 0.6)
            ..quadraticBezierTo(-0.85, -1.6, 0, 0)
            ..quadraticBezierTo(0.85, 1.6, 1.7, -0.6),
          paint,
        );
    }
    canvas.restore();
  }

  /// A tier of the pedestal: a drum whose top is [top] (an ellipse), [depth]
  /// deep.
  static void _tier(Canvas canvas, Rect top, double depth) {
    final bottom = top.shift(Offset(0, depth));
    final drum = Path()
      ..addArc(top, math.pi, math.pi)
      ..lineTo(bottom.right, bottom.center.dy)
      ..arcTo(bottom, 0, math.pi, false)
      ..close();
    final line = Paint()
      ..color = const Color(0xFF3B3E36)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas
      ..drawPath(drum, Paint()..shader = ui.Gradient.linear(top.centerLeft, bottom.bottomCenter, const [Color(0xFFA6A99E), Color(0xFF7A7D73)]))
      ..drawOval(top, Paint()..color = const Color(0xFFC5C7BD))
      ..drawPath(drum, line)
      ..drawOval(top, line..strokeWidth = 0.8);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 100, size.height / 100);

    // The clearing: grass, brightest where the light falls.
    canvas
      ..save()
      ..translate(50, 89)
      ..scale(1, 0.19)
      ..drawCircle(
        Offset.zero,
        45,
        Paint()..shader = ui.Gradient.radial(Offset.zero, 45, const [Color(0xFFC4E68A), Color(0xFF86BC5C), Color(0xFF5E9440)], const [0, 0.6, 1]),
      )
      ..restore();
    _tufts(canvas, const [Offset(12, 90), Offset(20, 95), Offset(80, 95.5), Offset(89, 89.5), Offset(30, 97), Offset(68, 97.5)]);
    for (final (o, petal) in const [
      (Offset(16, 92), Color(0xFFFFFFFF)),
      (Offset(85, 92.5), Color(0xFFF2C230)),
      (Offset(24, 97), Color(0xFFF08FB0)),
      (Offset(74, 97), Color(0xFFFFFFFF)),
    ]) {
      canvas
        ..drawCircle(o, 1.3, Paint()..color = petal)
        ..drawCircle(o, 0.5, Paint()..color = const Color(0xFFE0A020));
    }

    // The pedestal: two tiers, mossy, the lower one carved with runes.
    _tier(canvas, Rect.fromCenter(center: const Offset(50, 79), width: 60, height: 13), 8);
    final moss = Paint()..color = const Color(0xFF5E9A45);
    canvas
      ..drawOval(Rect.fromCenter(center: const Offset(26, 85), width: 6, height: 3), moss)
      ..drawOval(Rect.fromCenter(center: const Offset(74, 84.5), width: 5, height: 2.6), moss)
      ..drawOval(Rect.fromCenter(center: const Offset(59, 93.6), width: 8, height: 2.2), moss);
    final groove = Paint()
      ..color = _runeDim
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..strokeCap = StrokeCap.round;
    for (final (i, x) in runes.indexed) {
      carve(canvas, rune(x), i % 3, groove);
    }
    _tier(canvas, Rect.fromCenter(center: const Offset(50, 71), width: 38, height: 9), 8);
    canvas.drawOval(Rect.fromCenter(center: const Offset(35.5, 76.5), width: 4.5, height: 2), moss);

    // The sword: its blade into the stone through a crack.
    canvas.drawOval(Rect.fromCenter(center: const Offset(50, 71.4), width: 10, height: 2.6), Paint()..color = const Color(0xFF4A4C44));
    final steel = Paint()
      ..color = const Color(0xFF2B3440)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(blade, Paint()..color = const Color(0xFFF2F6FA))
      ..drawPath(
        Path()..addPolygon(const [Offset(50, 32), Offset(53.2, 32), Offset(52.8, 71.5), Offset(50, 71.5)], true),
        Paint()..color = const Color(0xFFB5C3D0),
      )
      ..drawLine(
        const Offset(50, 36),
        const Offset(50, 68),
        Paint()
          ..color = const Color(0xFF8DA0B3)
          ..strokeWidth = 1.1,
      )
      ..drawPath(blade, steel);

    // The grip, bound in blue, and the pommel.
    const violet = Color(0xFF4B47A8), deep = Color(0xFF2E2A6B), edge = Color(0xFF1E1B4A);
    final outline = Paint()
      ..color = edge
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..strokeJoin = StrokeJoin.round;
    const grip = Rect.fromLTRB(48, 17.5, 52, 28);
    canvas
      ..drawRect(grip, Paint()..color = deep)
      ..save()
      ..clipRect(grip);
    final wrap = Paint()
      ..color = const Color(0xFF6C66C4)
      ..strokeWidth = 0.8;
    for (var y = 15.0; y < 30; y += 2.2) {
      canvas.drawLine(Offset(47, y + 2), Offset(53, y), wrap);
    }
    canvas
      ..restore()
      ..drawRect(grip, outline);
    final pommel = Path()..addPolygon(const [Offset(46.5, 18), Offset(53.5, 18), Offset(52, 13.5), Offset(50, 11), Offset(48, 13.5)], true);
    canvas
      ..drawPath(pommel, Paint()..shader = ui.Gradient.linear(const Offset(0, 11), const Offset(0, 18), const [Color(0xFF7C78D8), violet]))
      ..drawPath(pommel, outline)
      ..drawCircle(const Offset(50, 15.5), 1, Paint()..color = _gold);

    // The guard: wings sweeping up, with a gem at its heart.
    final guard = Path()
      ..moveTo(50, 35.5)
      ..quadraticBezierTo(43, 35.5, 38.5, 32.5)
      ..quadraticBezierTo(34.5, 29.5, 32.5, 23)
      ..quadraticBezierTo(37.5, 26.5, 42.5, 27.5)
      ..quadraticBezierTo(46.5, 28.2, 50, 27.5)
      ..quadraticBezierTo(53.5, 28.2, 57.5, 27.5)
      ..quadraticBezierTo(62.5, 26.5, 67.5, 23)
      ..quadraticBezierTo(65.5, 29.5, 61.5, 32.5)
      ..quadraticBezierTo(57, 35.5, 50, 35.5)
      ..close();
    canvas
      ..drawPath(guard, Paint()..shader = ui.Gradient.linear(const Offset(0, 23), const Offset(0, 35.5), const [Color(0xFF7E7ADA), Color(0xFF3B3790)]))
      ..drawPath(guard, outline);
    final heart = Path()..addPolygon(const [Offset(50, 27), Offset(53.6, 31.5), Offset(50, 36), Offset(46.4, 31.5)], true);
    final stone = Path()..addPolygon(const [Offset(50, 29.2), Offset(51.8, 31.5), Offset(50, 33.8), Offset(48.2, 31.5)], true);
    canvas
      ..drawPath(heart, Paint()..color = violet)
      ..drawPath(heart, outline)
      ..drawPath(stone, Paint()..color = const Color(0xFFF2C230))
      ..drawPath(stone, outline..strokeWidth = 0.5)
      ..restore();
  }

  @override
  bool shouldRepaint(_ShrinePainter old) => false;
}

/// Light falling on the sword in Plaza Mayor ([_ShrinePainter]): beams
/// slanting down through the leaves, shifting, and a glow round the
/// blade.
class _SunbeamPainter extends PartsPainter {
  _SunbeamPainter(super.time) : super(design: const Size.square(100));

  static const _light = Color(0xFFFFE27A);

  @override
  void paintParts(Canvas canvas, double t) {
    paintGlow(canvas, const Offset(50, 44), 32, _light.withValues(alpha: 0.55 + 0.12 * math.sin(t * 1.1)));
    for (final (i, (x, w)) in const [(20.0, 10.0), (34.0, 15.0), (53.0, 8.0)].indexed) {
      final a = 0.42 + 0.14 * math.sin(t * 0.6 + i * 2.1);
      final top = x + 2.5 * math.sin(t * 0.25 + i * 1.3);
      final beam = Path()
        ..addPolygon([Offset(top, 0), Offset(top + w, 0), Offset(top + w * 1.4 + 18, 86), Offset(top + 18, 86)], true);
      canvas.drawPath(
        beam,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            const Offset(0, 86),
            [_light.withValues(alpha: 0), _light.withValues(alpha: a), _light.withValues(alpha: a * 0.7), _light.withValues(alpha: 0)],
            const [0, 0.2, 0.75, 1],
          ),
      );
    }
  }
}

/// The sword's moving parts ([_ShrinePainter]): the runes glowing in a
/// wave, a gleam running up the blade every five seconds and flashing on
/// the gem, and motes of light swirling up round it.
class _SwordGleamPainter extends PartsPainter {
  _SwordGleamPainter(super.time) : super(design: const Size.square(100));

  @override
  void paintParts(Canvas canvas, double t) {
    final glyph = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..strokeCap = StrokeCap.round;
    for (final (i, x) in _ShrinePainter.runes.indexed) {
      final a = 0.2 + 0.8 * math.pow(0.5 + 0.5 * math.sin(t * 1.4 - i * 0.7), 2).toDouble();
      final at = _ShrinePainter.rune(x);
      paintGlow(canvas, at, 4.5, _runeGlow.withValues(alpha: 0.6 * a));
      _ShrinePainter.carve(canvas, at, i % 3, glyph..color = Color.lerp(_runeDim, _runeGlow, a)!);
    }

    const every = 5.0, run = 0.8;
    final into = t % every;
    if (into < run) {
      final y = 70 - 37 * into / run;
      canvas
        ..save()
        ..clipPath(_ShrinePainter.blade)
        ..drawLine(
          Offset(46, y + 3),
          Offset(54, y - 3),
          Paint()
            ..color = Colors.white
            ..strokeWidth = 2.4,
        )
        ..restore();
    }
    final flash = into > run - 0.1 && into < run + 0.6 ? math.sin((into - run + 0.1) / 0.7 * math.pi) : 0.0;
    final twinkle = 0.5 + 0.5 * math.sin(t * 3);
    const gem = _ShrinePainter.gem;
    if (flash > 0) paintGlow(canvas, gem, 10 * flash + 2, Colors.white.withValues(alpha: 0.8 * flash));
    _sparkle(canvas, gem, 2.2 + 1.4 * twinkle + 7 * flash, Colors.white.withValues(alpha: 0.55 + 0.45 * math.max(twinkle, flash)));

    const life = 4.0, motes = 7;
    for (var i = 0; i < motes; i++) {
      final age = (t / life + i / motes) % 1;
      final swirl = t * 0.9 + i * 0.9;
      final at = Offset(50 + (11 + 5 * (i % 3)) * math.sin(swirl) * (1 - 0.4 * age), 76 - 60 * age);
      final fade = math.sin(age * math.pi);
      paintGlow(canvas, at, 3.5, const Color(0xFFFFE680).withValues(alpha: 0.75 * fade));
      canvas.drawCircle(at, 0.8, Paint()..color = Colors.white.withValues(alpha: 0.95 * fade));
    }
  }
}
