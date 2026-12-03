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

const _night = Color(0xFF101B2B);
const _snow = Color(0xFFEEF3FA);
const _red = Color(0xFFE5484D);
const _green = Color(0xFF2E9E5B);
const _gold = Color(0xFFF5C451);
const _pine = Color(0xFF1F4D3A);
const _dark = Color(0xFF1A2232);

/// A snowy town on a winter night: white roofs, cleared streets strung with
/// fairy lights, snow falling, and buses as sleighs pulled by reindeer.
/// Always dark.
class ChristmasLook extends AppLook {
  const ChristmasLook();

  @override
  String get id => 'christmas';

  @override
  String title(AppLocalizations t) => t.lookChristmas;

  @override
  String subtitle(AppLocalizations t) => t.lookChristmasSub;

  @override
  Brightness? get brightness => Brightness.dark;

  @override
  ThemeData theme(Brightness brightness) => withLook(_theme);

  @override
  MapStyle mapStyle(Brightness brightness) => _mapStyle;

  @override
  Size busSize({required bool heading}) => _SleighPainter.design * 0.8;

  @override
  bool get animated => true;

  /// The reindeer trots.
  @override
  Widget bus(BuildContext context, String lineRef, double? bearing) {
    final right = facesRight(bearing, MapCamera.of(context).rotationRad);
    final phase = Ambient.phase(lineRef);
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: _SleighPainter(lineRef, facingRight: right)),
        AmbientMotion(
          transform: (t) => Matrix4.translationValues(0, -1.4 * math.sin(t * 5 + phase).abs(), 0),
          child: CustomPaint(painter: _DeerPainter(facingRight: right)),
        ),
      ],
    );
  }

  @override
  Widget stop(BuildContext context, {Color? color, required bool selected, required double size}) => CustomPaint(
        size: Size.square(size),
        painter: _BaublePainter(color: color, selected: selected),
      );

  /// A Christmas tree, its lights twinkling; a present for a picked spot.
  @override
  Widget user(BuildContext context, {required bool manual}) => manual
      ? CustomPaint(
          size: const Size.square(34),
          painter: GlyphPainter(glyphs.gift, fill: _red, ink: _dark, halo: _red.withValues(alpha: 0.6)),
        )
      : MovingParts(
          size: const Size.square(34),
          still: GlyphPainter(glyphs.tree, fill: const Color(0xFF3FA35B), ink: _dark, halo: _gold.withValues(alpha: 0.7)),
          over: _TwinklePainter.new,
        );

  @override
  Widget compass(BuildContext context, {required double rotation, required bool locked}) => Transform.rotate(
        angle: rotation,
        child: CustomPaint(
          size: const Size.square(28),
          painter: NeedlePainter(north: locked ? _gold : _red, south: _snow.withValues(alpha: 0.9), pin: _gold),
        ),
      );

  /// The town's big Christmas tree, lights twinkling and star shining,
  /// presents under it.
  @override
  Widget? plazaMayor(BuildContext context) =>
      const MovingParts(still: _PlazaTreePainter(), over: _PlazaLightsPainter.new);

  @override
  Widget? mapOverlay(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          vignette(const Color(0x99050B16), from: 0.55),
          const Drift(bit: _flake, density: 1.1, minSize: 1.6, maxSize: 4.4, speed: 26, sway: 12, spin: 0.6, wind: 4, gusts: 18),
        ],
      );
}

/// A snowflake: mostly a soft dot, now and then a six-armed star.
void _flake(Canvas canvas, double size, double seed) {
  final white = Paint()..color = Colors.white.withValues(alpha: 0.55 + 0.4 * seed);
  if (seed < 0.85) {
    canvas.drawCircle(Offset.zero, size / 2, white);
    return;
  }
  white
    ..strokeWidth = 0.8
    ..strokeCap = StrokeCap.round;
  for (var k = 0; k < 3; k++) {
    final a = k * math.pi / 3;
    final d = Offset(math.cos(a), math.sin(a)) * size * 0.9;
    canvas.drawLine(-d, d, white);
  }
}

// ---------------------------------------------------------------------------
// App theme.

final ThemeData _theme = () {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFFF7070),
    onPrimary: Color(0xFF450006),
    primaryContainer: Color(0xFF8C1C22),
    onPrimaryContainer: Color(0xFFFFDAD8),
    secondary: Color(0xFF7BD89A),
    onSecondary: Color(0xFF00391C),
    secondaryContainer: Color(0xFF1E5235),
    onSecondaryContainer: Color(0xFFC6F5D3),
    tertiary: _gold,
    onTertiary: Color(0xFF3F2E00),
    tertiaryContainer: Color(0xFF5B4512),
    onTertiaryContainer: Color(0xFFFFE6A6),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: _night,
    onSurface: _snow,
    onSurfaceVariant: Color(0xFFB2BED0),
    surfaceContainerLowest: Color(0xFF0B1421),
    surfaceContainerLow: Color(0xFF142133),
    surfaceContainer: Color(0xFF18263A),
    surfaceContainerHigh: Color(0xFF1D2D44),
    surfaceContainerHighest: Color(0xFF23354F),
    outline: Color(0xFF51637E),
    outlineVariant: Color(0xFF2C3D56),
    inverseSurface: _snow,
    onInverseSurface: Color(0xFF18263A),
    inversePrimary: Color(0xFFB3262D),
    surfaceTint: Color(0xFFFF7070),
  );
  return lookThemeData(
    scheme: scheme,
    font: 'Nunito',
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    text: lookTextTheme(
      brightness: Brightness.dark,
      body: 'Nunito',
      title: 'MountainsOfChristmas',
      color: _snow,
      titleScale: 1.15,
      titleWeight: FontWeight.w700,
      titleSpacing: 0.5,
    ),
  );
}();

// ---------------------------------------------------------------------------
// Map.

const _bulb = ZoomCurve([(15, 2.8), (17, 4), (22, 5.5)]);
const _wire = ZoomCurve([(15, 0.5), (22, 0.9)]);
const _streetGlow = ZoomCurve([(13, 3), (15, 6), (17, 9), (22, 14)]);

final MapStyle _mapStyle = () {
  // Cleared streets, dark between banks of snow.
  const roadFill = {
    MapKind.service: Color(0xFF3A4458),
    MapKind.pedestrian: Color(0xFF4A5468),
    MapKind.street: Color(0xFF333D51),
    MapKind.tertiary: Color(0xFF2F394D),
    MapKind.secondary: Color(0xFF2B3447),
    MapKind.primary: Color(0xFF272F41),
    MapKind.trunk: Color(0xFF242B3C),
    MapKind.motorway: Color(0xFF242B3C),
  };
  const lit = {MapKind.tertiary, MapKind.secondary, MapKind.primary, MapKind.trunk, MapKind.motorway};
  const bank = Color(0xE6F2F6FB);
  const ice = Color(0xFF7895BA);
  final layers = <MapLayer>[
    const AreaLayer({MapKind.farmland}, fill: Color(0xFF97A9C2)),
    const AreaLayer({MapKind.wood}, fill: Color(0xFF6E8AA0), pattern: 'firs'),
    const AreaLayer({MapKind.residential}, fill: Color(0xFF8599B6)),
    const AreaLayer({MapKind.commercial}, fill: Color(0xFF8C98B8)),
    const AreaLayer({MapKind.industrial}, fill: Color(0xFF8290AA)),
    const AreaLayer({MapKind.institution}, fill: Color(0xFF8A9CB4)),
    const AreaLayer({MapKind.cemetery}, fill: Color(0xFF7D93A8), pattern: 'firs'),
    const AreaLayer({MapKind.park}, fill: Color(0xFF7F9AAE), pattern: 'firs'),
    const AreaLayer({MapKind.sport}, fill: Color(0xFF8FA6BA)),
    const AreaLayer({MapKind.parking}, fill: Color(0xFF7A8AA2)),
    const AreaLayer({MapKind.pedestrianArea}, fill: Color(0xFFA9B8CC), outline: Color(0xFF6F819C), outlineWidth: 0.6),
    // The river, frozen.
    const AreaLayer({MapKind.water}, fill: ice, pattern: 'ice', outline: Color(0xFF4C6990), outlineWidth: 1, outlineMinZoom: 12),
    const LineLayer({MapKind.river}, color: Color(0xFF4C6990), width: riverWidth),
    const LineLayer({MapKind.stream}, color: Color(0xFF5E7DA4), width: streamWidth),
    const AreaLayer({MapKind.bridgeArea}, fill: Color(0xFF5A6880)),
    // Roofs under snow; the landmarks lit gold.
    const AreaLayer({MapKind.building}, fill: Color(0xFFE4ECF6), outline: Color(0xFF5C6E8A), outlineWidth: 0.7, minZoom: 14),
    AreaLayer(const {MapKind.landmark}, outline: _gold.withValues(alpha: 0.8), outlineWidth: 2.5, outlineBlur: 2.5, outlineMinZoom: 14, minZoom: 13),
    const AreaLayer({MapKind.landmark}, fill: Color(0xFFF7F4EA), outline: Color(0xFFB08A2E), outlineWidth: 0.9, outlineMinZoom: 14, minZoom: 13),
    for (final (kind, width) in roadKinds)
      LineLayer({kind}, color: _dark.withValues(alpha: 0.25), width: width, level: LevelFilter.tunnels, dash: const [4, 3]),
    for (final (kind, width) in roadKinds) LineLayer({kind}, color: bank, width: width.plus(1.6)),
    // Footprints in the snow.
    const LineLayer({MapKind.path}, color: Color(0xFF55698A), width: pathWidth, dash: [1.5, 2.5]),
    for (final (kind, width) in roadKinds) LineLayer({kind}, color: roadFill[kind]!, width: width),
    const LineLayer({MapKind.rail}, color: _dark, width: railWidth, cap: StrokeCap.butt),
    const LineLayer({MapKind.path}, color: Color(0xFF55698A), width: pathWidth, level: LevelFilter.bridges, dash: [1.5, 2.5]),
    for (final (kind, width) in roadKinds) ...[
      LineLayer({kind}, color: bank, width: width.plus(2.4), level: LevelFilter.bridges, cap: StrokeCap.butt),
      LineLayer({kind}, color: roadFill[kind]!, width: width, level: LevelFilter.bridges),
    ],
    // Fairy lights down the main streets: a warm glow, a wire, and bulbs in
    // four colours taking turns.
    LineLayer(lit, color: _gold.withValues(alpha: 0.38), width: _streetGlow, blur: 3),
    LineLayer(lit, color: Colors.black.withValues(alpha: 0.6), width: _wire.from(15)),
    for (final (i, color) in const [_red, _gold, Color(0xFF6BE38E), Color(0xFF7CC4FF)].indexed)
      LineLayer(lit, color: color, width: _bulb, dash: const [0.01, 23.99], dashOffset: i * 6),
  ];
  final halo = const Color(0xFF1E2636).withValues(alpha: 0.85);
  return MapStyle(
    id: 'christmas',
    background: const Color(0xFF8A9EBC),
    decor: VectorDecor(patterns: _patterns, scatter: _glitter),
    layers: layers,
    labels: {
      LabelKind.street: LabelLook(
        color: _snow,
        halo: halo,
        fontFamily: 'Nunito',
        weight: FontWeight.w600,
        size: const ZoomCurve([(15, 10), (16, 11), (17, 12), (18, 13)]).capped(13),
      ),
      LabelKind.majorRoad: LabelLook(
        color: Colors.white,
        halo: halo,
        fontFamily: 'Nunito',
        weight: FontWeight.w800,
        size: const ZoomCurve([(13, 10), (15, 11), (17, 12.5), (18, 13.5)]).capped(13.5),
      ),
      LabelKind.water: LabelLook(
        color: const Color(0xFFDDEBFF),
        halo: halo,
        fontFamily: 'Nunito',
        italic: true,
        weight: FontWeight.w600,
        size: const ZoomCurve([(13, 11), (16, 13)]).capped(14),
      ),
      LabelKind.town: LabelLook(
        color: _gold,
        halo: halo,
        haloWidth: 2.5,
        fontFamily: 'MountainsOfChristmas',
        weight: FontWeight.w700,
        size: const ZoomCurve([(11, 14), (13, 17), (14, 18)]).capped(19),
      ),
      LabelKind.suburb: LabelLook(
        color: const Color(0xFFFFE6A6),
        halo: halo,
        haloWidth: 2,
        fontFamily: 'MountainsOfChristmas',
        weight: FontWeight.w700,
        letterSpacing: 0.8,
        size: const ZoomCurve([(13, 12.5), (15, 14), (16, 15)]).capped(15),
      ),
      LabelKind.neighbourhood: LabelLook(
        color: _snow.withValues(alpha: 0.9),
        halo: halo,
        haloWidth: 2,
        fontFamily: 'Nunito',
        weight: FontWeight.w600,
        letterSpacing: 0.6,
        size: const ZoomCurve([(15, 10.5), (17, 12)]).capped(12),
      ),
      LabelKind.area: LabelLook(
        color: const Color(0xFFD8F5E2),
        halo: halo,
        fontFamily: 'Nunito',
        italic: true,
        size: const ZoomCurve([(15, 10), (17, 11.5)]).capped(12),
      ),
    },
  );
}();

final _patterns = <PatternArt>[
  (
    'firs',
    const Size(16, 16),
    (c) {
      final tree = Paint()..color = _pine;
      final snow = Paint()..color = Colors.white.withValues(alpha: 0.9);
      for (final o in const [Offset(4, 3), Offset(12, 11)]) {
        c
          ..drawPath(Path()..addPolygon([o, o + const Offset(-2.6, 5), o + const Offset(2.6, 5)], true), tree)
          ..drawPath(Path()..addPolygon([o, o + const Offset(-1.1, 2.1), o + const Offset(1.1, 2.1)], true), snow)
          ..drawRect(Rect.fromLTWH(o.dx - 0.5, o.dy + 5, 1, 1), Paint()..color = const Color(0xFF4A3424));
      }
    },
  ),
  (
    'ice',
    const Size(32, 32),
    (c) {
      final crack = Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..strokeWidth = 0.5
        ..style = PaintingStyle.stroke;
      c
        ..drawPath(
          Path()
            ..moveTo(3, 6)
            ..lineTo(9, 9)
            ..lineTo(12, 15)
            ..moveTo(9, 9)
            ..lineTo(15, 7),
          crack,
        )
        ..drawPath(
          Path()
            ..moveTo(20, 22)
            ..lineTo(25, 20)
            ..lineTo(29, 25)
            ..moveTo(25, 20)
            ..lineTo(26, 15),
          crack,
        );
    },
  ),
];

/// Snow glinting here and there.
void _glitter(Canvas canvas, math.Random rnd) {
  final p = Paint();
  for (var i = 0; i < 36; i++) {
    p.color = Colors.white.withValues(alpha: 0.35 + 0.5 * rnd.nextDouble());
    canvas.drawCircle(Offset(2 + rnd.nextDouble() * 252, 2 + rnd.nextDouble() * 252), 0.35 + 0.5 * rnd.nextDouble(), p);
  }
}

// ---------------------------------------------------------------------------
// Markers.

/// A sleigh in the line's colour, its number on the side, harnessed to a
/// reindeer ([_DeerPainter]); facing the way it goes.
class _SleighPainter extends CustomPainter {
  _SleighPainter(this.lineRef, {required this.facingRight});

  final String lineRef;
  final bool facingRight;

  static const design = Size(92, 44);

  @override
  void paint(Canvas canvas, Size size) {
    final w = design.width, h = design.height;
    canvas
      ..save()
      ..scale(size.width / w, size.height / h);
    final color = LineColors.of(lineRef);
    final ink = Paint()
      ..color = _dark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeJoin = StrokeJoin.round;
    final goldLine = Paint()
      ..color = _gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    // Drawn facing left; mirrored to face right.
    canvas.save();
    if (facingRight) {
      canvas
        ..translate(w, 0)
        ..scale(-1, 1);
    }
    canvas.drawOval(Rect.fromLTRB(4, h - 5, w - 2, h), Paint()..color = _dark.withValues(alpha: 0.3));

    // Harness from the reindeer to the sleigh.
    canvas.drawLine(const Offset(19, 25), const Offset(40, 29), goldLine..strokeWidth = 1.4);

    // A present on the back seat.
    const box = Rect.fromLTRB(68, 8, 78, 17);
    canvas
      ..drawRect(box, Paint()..color = color == _green ? _red : _green)
      ..drawRect(box, ink)
      ..drawLine(Offset(box.center.dx, box.top), Offset(box.center.dx, box.bottom), goldLine..strokeWidth = 1.6)
      ..drawCircle(Offset(box.center.dx - 1.5, box.top - 1), 1.4, Paint()..color = _gold)
      ..drawCircle(Offset(box.center.dx + 1.5, box.top - 1), 1.4, Paint()..color = _gold);

    // Runners.
    goldLine.strokeWidth = 2;
    canvas
      ..drawPath(
        Path()
          ..moveTo(w - 1, h - 9)
          ..quadraticBezierTo(w - 1, h - 5, w - 6, h - 5)
          ..lineTo(44, h - 5)
          ..cubicTo(35, h - 5, 33, h - 12, 38, h - 14),
        goldLine,
      )
      ..drawLine(Offset(50, h - 12), Offset(50, h - 5), goldLine..strokeWidth = 1.6)
      ..drawLine(Offset(80, h - 12), Offset(80, h - 5), goldLine);

    // The body: low in front, a high back.
    final body = Path()
      ..moveTo(42, 18)
      ..cubicTo(35, 18, 36, h - 12, 46, h - 12)
      ..lineTo(w - 7, h - 12)
      ..quadraticBezierTo(w - 3, h - 12, w - 3, h - 17)
      ..lineTo(w - 3, 9)
      ..quadraticBezierTo(w - 3, 4, w - 8, 5)
      ..quadraticBezierTo(w - 15, 7, w - 19, 16)
      ..lineTo(50, 16)
      ..quadraticBezierTo(45, 16, 42, 18)
      ..close();
    canvas
      ..drawPath(body, Paint()..color = color)
      ..drawPath(
        body,
        Paint()
          ..shader = ui.Gradient.linear(const Offset(0, 6), Offset(0, h - 12), [Colors.white.withValues(alpha: 0.25), Colors.transparent]),
      )
      ..drawPath(body, ink)
      ..drawLine(const Offset(50, 17.5), Offset(w - 19, 17.5), goldLine..strokeWidth = 1.2)
      // The curl at the front.
      ..drawArc(Rect.fromCircle(center: const Offset(41, 20.5), radius: 2.6), -math.pi / 2, 1.6 * math.pi, false, goldLine..strokeWidth = 1.4);

    canvas.restore();

    // The number, never mirrored.
    final mid = (46 + w - 3) / 2;
    paintCentredText(
      canvas,
      lineRef,
      Offset(facingRight ? w - mid : mid, (16 + h - 12) / 2 + 0.5),
      TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900, fontSize: 12.5, color: LineColors.onColor(lineRef)),
      maxWidth: 30,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SleighPainter old) => old.lineRef != lineRef || old.facingRight != facingRight;
}

/// The reindeer pulling a sleigh, hooves on the snow, in the sleigh's
/// frame.
class _DeerPainter extends CustomPainter {
  const _DeerPainter({required this.facingRight});

  final bool facingRight;

  static const _height = 31.0;

  @override
  void paint(Canvas canvas, Size size) {
    final d = _SleighPainter.design;
    canvas.scale(size.width / d.width, size.height / d.height);
    glyphs.deer.paint(
      canvas,
      Offset(facingRight ? d.width - 1 - glyphs.deer.width * _height / 100 : 1, d.height - _height - 3),
      _height,
      fill: const Color(0xFFB07A45),
      line: _dark,
      mirror: facingRight,
    );
  }

  @override
  bool shouldRepaint(_DeerPainter old) => old.facingRight != facingRight;
}

/// The lights on the Christmas tree ([glyphs.tree], as [GlyphPainter] puts
/// it) twinkling, and its star shining.
class _TwinklePainter extends CustomPainter {
  _TwinklePainter(this.time) : super(repaint: time);

  final ValueListenable<double> time;

  // Spots on the tree's branches, in the drawing's units, and their colours.
  static const _lights = [
    (35.0, 29.5, _gold),
    (58.0, 29.0, Colors.white),
    (18.0, 48.5, _red),
    (35.5, 50.0, _gold),
    (55.5, 51.0, Color(0xFF8FD3FF)),
    (68.5, 48.0, _gold),
    (22.5, 74.5, Color(0xFF8FD3FF)),
    (41.5, 72.5, _red),
    (67.5, 70.5, _gold),
    (80.0, 75.5, Colors.white),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final (at, s) = GlyphPainter.frame(glyphs.tree, size);
    for (final (i, (x, y, color)) in _lights.indexed) {
      // Each light fades up and down at its own pace.
      final on = math.max(0.0, math.sin(t * (1.3 + 0.37 * (i % 4)) + i * 2.1));
      if (on == 0) continue;
      final c = at + Offset(x, y) * s;
      paintGlow(canvas, c, 4.5, color.withValues(alpha: 0.8 * on));
      canvas.drawCircle(c, 0.75, Paint()..color = Colors.white.withValues(alpha: on));
    }
    final star = at + const Offset(44.5, 12.5) * s;
    final shine = 0.5 + 0.5 * math.sin(t * 1.7);
    paintGlow(canvas, star, 7.5 + 2 * shine, _gold.withValues(alpha: 0.35 + 0.45 * shine));
  }

  @override
  bool shouldRepaint(_TwinklePainter old) => old.time != time;
}

/// The big tree in Plaza Mayor, 100 units square: tiers of snowy branches
/// strung with gold and hung with baubles, presents in the snow under it.
/// Its lights and star are [_PlazaLightsPainter]'s.
class _PlazaTreePainter extends CustomPainter {
  const _PlazaTreePainter();

  /// Its tiers, bottom first: where each starts and ends (down) and how
  /// wide it is each side at its foot.
  static const _tiers = [(38.0, 80.0, 34.0), (25.0, 62.0, 27.0), (13.0, 45.0, 20.0), (5.0, 29.0, 13.0)];

  static const _baubles = [
    (31.0, 75.0, _red),
    (62.0, 73.0, _gold),
    (45.0, 66.0, Color(0xFF8FD3FF)),
    (70.0, 59.0, _red),
    (38.0, 52.0, _gold),
    (58.0, 47.0, _red),
    (47.0, 37.0, Color(0xFF8FD3FF)),
    (55.0, 24.0, _gold),
  ];

  /// A tier's outline: curving out from its tip to a scalloped foot.
  static Path _tier(double top, double bottom, double half) {
    final mid = (top + bottom) / 2;
    final path = Path()
      ..moveTo(50, top)
      ..quadraticBezierTo(50 + half * 0.35, mid, 50 + half, bottom);
    return _foot(path, bottom, half)
      ..quadraticBezierTo(50 - half * 0.35, mid, 50, top)
      ..close();
  }

  /// [path] on along a tier's scalloped foot, right to left.
  static Path _foot(Path path, double bottom, double half) {
    const scallops = 4;
    final w = 2 * half / scallops;
    for (var i = 0; i < scallops; i++) {
      final x = 50 + half - i * w;
      path.quadraticBezierTo(x - w / 2, bottom + 4, x - w, bottom);
    }
    return path;
  }

  static void _present(Canvas canvas, Rect box, Color color, Color ribbon) {
    final line = Paint()
      ..color = _dark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    final band = Paint()..color = ribbon;
    canvas
      ..drawRect(box, Paint()..color = color)
      ..drawRect(Rect.fromLTWH(box.right - box.width * 0.3, box.top, box.width * 0.3, box.height), Paint()..color = const Color(0x22000000))
      ..drawRect(Rect.fromCenter(center: box.center, width: box.width * 0.18, height: box.height), band)
      ..drawRect(Rect.fromCenter(center: box.center, width: box.width, height: box.height * 0.2), band)
      ..drawRect(box, line);
    // A bow on top.
    final bow = box.topCenter;
    for (final dir in [-1.0, 1.0]) {
      canvas
        ..drawOval(Rect.fromCenter(center: bow + Offset(dir * 2.2, -1.6), width: 4.4, height: 3), band)
        ..drawOval(Rect.fromCenter(center: bow + Offset(dir * 2.2, -1.6), width: 4.4, height: 3), line);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 100, size.height / 100)
      // Its shadow, and the snow it stands in.
      ..drawOval(Rect.fromCenter(center: const Offset(50, 92), width: 86, height: 12), Paint()..color = const Color(0x66000000))
      ..drawOval(Rect.fromCenter(center: const Offset(50, 89), width: 78, height: 9), Paint()..color = _snow)
      ..drawRect(const Rect.fromLTWH(45, 76, 10, 12), Paint()..color = const Color(0xFF5B3A24));
    final snow = Paint()
      ..color = _snow.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    final garland = Paint()
      ..color = _gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    for (final (i, (top, bottom, half)) in _tiers.indexed) {
      final tier = _tier(top, bottom, half);
      canvas
        ..drawPath(
          tier,
          Paint()..shader = ui.Gradient.linear(Offset(50, top), Offset(50, bottom), [const Color(0xFF2F8A55), const Color(0xFF1B5A39)]),
        )
        // The right side in shade.
        ..save()
        ..clipRect(Rect.fromLTRB(50, top, 100, bottom + 5))
        ..drawPath(tier, Paint()..color = const Color(0x2E000000))
        ..restore();
      // Snow along the branches' tips.
      canvas.drawPath(_foot(Path()..moveTo(50 + half, bottom), bottom, half), snow);
      // A garland swinging across, on all but the top.
      if (i < _tiers.length - 1) {
        final h = bottom - top;
        final from = Offset(50 - half * 0.55, top + h * 0.55), to = Offset(50 + half * 0.75, top + h * 0.78);
        canvas.drawPath(
          Path()
            ..moveTo(from.dx, from.dy)
            ..quadraticBezierTo((from.dx + to.dx) / 2, (from.dy + to.dy) / 2 + 6, to.dx, to.dy),
          garland,
        );
      }
    }
    for (final (x, y, color) in _baubles) {
      canvas
        ..drawCircle(Offset(x, y), 2.4, Paint()..color = color)
        ..drawCircle(Offset(x - 0.8, y - 0.8), 0.7, Paint()..color = Colors.white.withValues(alpha: 0.8));
    }
    _present(canvas, const Rect.fromLTWH(20, 78, 15, 12), _red, _gold);
    _present(canvas, const Rect.fromLTWH(64, 80, 14, 10), const Color(0xFF3B6FD8), _snow);
    _present(canvas, const Rect.fromLTWH(41, 83, 11, 8), _gold, _red);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PlazaTreePainter old) => false;
}

/// The plaza tree's lights ([_PlazaTreePainter]) twinkling, and its star
/// shining on top.
class _PlazaLightsPainter extends PartsPainter {
  _PlazaLightsPainter(super.time) : super(design: const Size.square(100));

  static const _lights = [
    (50.0, 15.0, _gold),
    (44.0, 24.0, Colors.white),
    (57.0, 32.0, _red),
    (41.0, 41.0, Color(0xFF8FD3FF)),
    (52.0, 43.0, _gold),
    (63.0, 38.0, Colors.white),
    (35.0, 58.0, _red),
    (50.0, 56.0, Colors.white),
    (66.0, 54.0, _gold),
    (28.0, 70.0, _gold),
    (40.0, 72.0, Colors.white),
    (55.0, 69.0, Color(0xFF8FD3FF)),
    (75.0, 74.0, _red),
    (22.0, 79.0, Colors.white),
    (47.0, 79.0, _gold),
    (66.0, 80.0, Colors.white),
  ];

  @override
  void paintParts(Canvas canvas, double t) {
    for (final (i, (x, y, color)) in _lights.indexed) {
      // Each light fades up and down at its own pace.
      final on = math.max(0.0, math.sin(t * (1.1 + 0.31 * (i % 5)) + i * 2.3));
      if (on == 0) continue;
      final c = Offset(x, y);
      paintGlow(canvas, c, 4.5, color.withValues(alpha: 0.85 * on));
      canvas.drawCircle(c, 0.8, Paint()..color = Colors.white.withValues(alpha: on));
    }
    // The star, shining, a sparkle turning slowly over it.
    const star = Offset(50, 5);
    final shine = 0.5 + 0.5 * math.sin(t * 1.6);
    paintGlow(canvas, star, 13 + 3 * shine, _gold.withValues(alpha: 0.3 + 0.4 * shine));
    final points = Path();
    for (var k = 0; k < 10; k++) {
      final a = -math.pi / 2 + k * math.pi / 5;
      final r = k.isEven ? 6.5 : 2.8;
      final p = star + Offset(math.cos(a), math.sin(a)) * r;
      k == 0 ? points.moveTo(p.dx, p.dy) : points.lineTo(p.dx, p.dy);
    }
    canvas
      ..drawPath(points..close(), Paint()..color = _gold)
      ..drawPath(
        points,
        Paint()
          ..color = const Color(0xFFB8860B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6,
      );
    final ray = Paint()
      ..color = Colors.white.withValues(alpha: 0.2 + 0.4 * shine)
      ..strokeWidth = 0.7
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < 2; k++) {
      final a = t * 0.4 + k * math.pi / 2;
      final d = Offset(math.cos(a), math.sin(a)) * (7 + 2.5 * shine);
      canvas.drawLine(star - d, star + d, ray);
    }
  }
}

/// A Christmas bauble in the line's colour, with a gold cap and a glow;
/// ringed in gold when selected.
class _BaublePainter extends CustomPainter {
  _BaublePainter({required this.color, required this.selected});

  final Color? color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final r = s / 2 - 1.2;
    final c = size.center(Offset(0, s * 0.08));
    final tint = color ?? _red;
    final halo = selected ? 8.0 : 6.0;
    paintGlow(canvas, c, r + halo, (selected ? _gold : tint).withValues(alpha: selected ? 0.9 : 0.55), solid: (r - 1) / (r + halo));
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: c - Offset(0, r + 0.4), width: r * 0.75, height: r * 0.45), const Radius.circular(1)),
        Paint()..color = _gold,
      )
      ..drawCircle(
        c,
        r,
        Paint()..shader = ui.Gradient.radial(c - Offset(r * 0.35, r * 0.4), r * 1.5, [shade(tint, 0.22), tint, shade(tint, -0.2)], [0, 0.5, 1]),
      )
      ..drawCircle(
        c,
        r,
        Paint()
          ..color = selected ? _gold : shade(tint, -0.3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = selected ? 1.8 : 1,
      )
      ..drawOval(
        Rect.fromCenter(center: c - Offset(r * 0.38, r * 0.42), width: r * 0.55, height: r * 0.32),
        Paint()..color = Colors.white.withValues(alpha: 0.75),
      );
  }

  @override
  bool shouldRepaint(_BaublePainter old) => old.color != color || old.selected != selected;
}
