import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../l10n/app_localizations.dart';
import '../map/city_map.dart';
import '../map/city_tiles.dart' show tileSize;
import '../map/map_style.dart';
import '../widgets/line_badge.dart';
import 'ambient.dart';
import 'app_look.dart';
import 'glyphs.dart' as glyphs;
import 'kit.dart';

const _void = Color(0xFF060914);
const _deep = Color(0xFF0B0F1E);
const _panel = Color(0xFF121933);
const _cyan = Color(0xFF5CE1E6);
const _violet = Color(0xFF9B7BFF);
const _amber = Color(0xFFFFB454);
const _starlight = Color(0xFFE6ECFF);

/// The city as a star chart: deep space, glowing lanes for roads, buses as
/// rockets pointing where they're going. Always dark.
class SpaceLook extends AppLook {
  const SpaceLook();

  @override
  String get id => 'space';

  @override
  String title(AppLocalizations t) => t.lookSpace;

  @override
  String subtitle(AppLocalizations t) => t.lookSpaceSub;

  @override
  Brightness? get brightness => Brightness.dark;

  @override
  ThemeData theme(Brightness brightness) => withLook(_theme);

  @override
  MapStyle mapStyle(Brightness brightness) => _mapStyle;

  @override
  String? get numberFont => 'Orbitron';

  @override
  Size busSize({required bool heading}) => const Size.square(50);

  @override
  bool get animated => true;

  /// The exhaust flickers.
  @override
  Widget bus(BuildContext context, String lineRef, double? bearing) {
    // Straight up when the heading isn't known.
    final heading = bearing == null ? 0.0 : screenHeading(bearing, MapCamera.of(context).rotationRad);
    return MovingParts(
      under: (time) => _ExhaustPainter(time, heading: heading, phase: Ambient.phase(lineRef)),
      still: _RocketPainter(lineRef, heading: heading),
    );
  }

  @override
  Widget stop(BuildContext context, {Color? color, required bool selected, required double size}) => CustomPaint(
        size: Size.square(size),
        painter: _BeaconPainter(color: color, selected: selected),
      );

  /// A planet, floating.
  @override
  Widget user(BuildContext context, {required bool manual}) => AmbientMotion(
        transform: (t) => Matrix4.translationValues(0, -1.6 * math.sin(t * 0.9), 0)..rotateZ(0.06 * math.sin(t * 0.45)),
        child: CustomPaint(
          size: const Size.square(34),
          painter: _PlanetPainter(manual: manual),
        ),
      );

  @override
  Widget compass(BuildContext context, {required double rotation, required bool locked}) => Transform.rotate(
        angle: rotation,
        child: CustomPaint(size: const Size.square(30), painter: _DialPainter(locked: locked)),
      );

  /// An astronaut drifting, as one is carved on the New Cathedral.
  @override
  Widget? plazaMayor(BuildContext context) => const AmbientPaint(_AstronautPainter.new);

  @override
  Widget? mapOverlay(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          vignette(const Color(0x8C000510), from: 0.55),
          const AmbientPaint(_SkyPainter.new),
        ],
      );
}

/// A few stars twinkling, and now and then a shooting star.
class _SkyPainter extends CustomPainter {
  _SkyPainter(this.time) : super(repaint: time);

  final ValueListenable<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final rnd = math.Random(11);
    for (var i = 0; i < 9; i++) {
      final at = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height);
      final pace = 0.5 + rnd.nextDouble() * 0.6, start = rnd.nextDouble() * 2 * math.pi;
      // Bright only for a moment now and then.
      final on = math.pow(math.max(0.0, math.sin(t * pace + start)), 6).toDouble();
      if (on < 0.02) continue;
      final arm = 2 + 3.5 * on;
      final ray = Paint()
        ..color = _starlight.withValues(alpha: 0.85 * on)
        ..strokeWidth = 0.8
        ..strokeCap = StrokeCap.round;
      paintGlow(canvas, at, 6, (i.isEven ? _cyan : _violet).withValues(alpha: 0.5 * on));
      canvas
        ..drawLine(at - Offset(arm, 0), at + Offset(arm, 0), ray)
        ..drawLine(at - Offset(0, arm), at + Offset(0, arm), ray);
    }

    // A shooting star for a second of every twenty, from somewhere up and
    // to the right, down to the left.
    const every = 20.0, streak = 1.1;
    final n = ((t + every - 7) / every).floor();
    final into = (t + every - 7) % every;
    if (into < streak) {
      final f = into / streak;
      final from = Offset(size.width * (0.45 + 0.5 * ((n * 0.618) % 1)), size.height * (0.1 + 0.35 * ((n * 0.382) % 1)));
      const way = Offset(-0.83, 0.56);
      final head = from + way * (220 * f);
      final tail = head - way * (70 * math.sin(f * math.pi));
      final fade = math.sin(f * math.pi);
      canvas.drawLine(
        tail,
        head,
        Paint()
          ..shader = ui.Gradient.linear(tail, head, [_starlight.withValues(alpha: 0), _starlight.withValues(alpha: 0.9 * fade)])
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round,
      );
      paintGlow(canvas, head, 6, _cyan.withValues(alpha: 0.8 * fade));
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.time != time;
}

// ---------------------------------------------------------------------------
// App theme.

final ThemeData _theme = () {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: _cyan,
    onPrimary: Color(0xFF00262A),
    primaryContainer: Color(0xFF0E3A4A),
    onPrimaryContainer: Color(0xFFBFF6F8),
    secondary: _violet,
    onSecondary: Color(0xFF1B0F44),
    secondaryContainer: Color(0xFF2A2160),
    onSecondaryContainer: Color(0xFFE3DAFF),
    tertiary: _amber,
    onTertiary: Color(0xFF3A2100),
    tertiaryContainer: Color(0xFF4A3210),
    onTertiaryContainer: Color(0xFFFFE0B5),
    error: Color(0xFFFF6B81),
    onError: Color(0xFF3D0010),
    errorContainer: Color(0xFF5C1424),
    onErrorContainer: Color(0xFFFFD9DE),
    surface: _deep,
    onSurface: _starlight,
    onSurfaceVariant: Color(0xFF9AA6C8),
    surfaceContainerLowest: Color(0xFF080B16),
    surfaceContainerLow: Color(0xFF0F1426),
    surfaceContainer: Color(0xFF131A30),
    surfaceContainerHigh: Color(0xFF182040),
    surfaceContainerHighest: Color(0xFF1D2650),
    outline: Color(0xFF3B4A78),
    outlineVariant: Color(0xFF25304F),
    inverseSurface: _starlight,
    onInverseSurface: _panel,
    inversePrimary: Color(0xFF00727A),
    surfaceTint: _cyan,
  );
  return lookThemeData(
    scheme: scheme,
    font: 'Exo2',
    text: lookTextTheme(
      brightness: Brightness.dark,
      body: 'Exo2',
      title: 'Orbitron',
      color: _starlight,
      titleScale: 0.8,
      titleWeight: FontWeight.w700,
      titleSpacing: 1,
    ),
  );
}();

// ---------------------------------------------------------------------------
// Map.

const _laneWidth = ZoomCurve([(11, 0.6), (14, 0.9), (22, 1.6)]);
const _laneGlow = ZoomCurve([(11, 2), (14, 3), (22, 5)]);

final MapStyle _mapStyle = () {
  const nebula = Color(0xFF1A1245);
  const roadFill = {
    MapKind.service: Color(0xFF19203B),
    MapKind.pedestrian: Color(0xFF1B2140),
    MapKind.street: Color(0xFF1C2442),
    MapKind.tertiary: Color(0xFF222C50),
    MapKind.secondary: Color(0xFF27335E),
    MapKind.primary: Color(0xFF2B3866),
    MapKind.trunk: Color(0xFF2F3C6E),
    MapKind.motorway: Color(0xFF2F3C6E),
  };
  // Light lanes down the middle of the main roads.
  const lanes = {
    MapKind.secondary: _cyan,
    MapKind.primary: _amber,
    MapKind.trunk: _amber,
    MapKind.motorway: _amber,
  };
  final layers = <MapLayer>[
    const AreaLayer({MapKind.farmland}, fill: Color(0xFF0A1220)),
    const AreaLayer({MapKind.wood}, fill: Color(0xFF0A1A1E), pattern: 'dust'),
    const AreaLayer({MapKind.residential}, fill: Color(0xFF0D1224)),
    const AreaLayer({MapKind.commercial}, fill: Color(0xFF121433)),
    const AreaLayer({MapKind.industrial}, fill: Color(0xFF141127)),
    const AreaLayer({MapKind.institution}, fill: Color(0xFF0F1830)),
    const AreaLayer({MapKind.cemetery}, fill: Color(0xFF0B1719), pattern: 'dust'),
    const AreaLayer({MapKind.park}, fill: Color(0xFF0B1D22), pattern: 'dust'),
    const AreaLayer({MapKind.sport}, fill: Color(0xFF0C1F26)),
    const AreaLayer({MapKind.parking}, fill: Color(0xFF10152A)),
    const AreaLayer({MapKind.pedestrianArea}, fill: Color(0xFF151C38), outline: Color(0xFF26345E), outlineWidth: 0.6),
    // Water: a violet nebula with a glowing edge.
    AreaLayer(const {MapKind.water}, outline: _violet.withValues(alpha: 0.7), outlineWidth: 2, outlineBlur: 2.5, outlineMinZoom: 11),
    AreaLayer(const {MapKind.water}, fill: nebula, outline: _violet.withValues(alpha: 0.8), outlineWidth: 0.7, outlineMinZoom: 12),
    LineLayer(const {MapKind.river}, color: _violet.withValues(alpha: 0.5), width: riverWidth.plus(3), blur: 2.5),
    const LineLayer({MapKind.river}, color: nebula, width: riverWidth),
    const LineLayer({MapKind.stream}, color: Color(0xFF3B2C8C), width: streamWidth),
    const AreaLayer({MapKind.bridgeArea}, fill: Color(0xFF1A2240)),
    const AreaLayer({MapKind.building}, fill: Color(0xFF161E38), outline: Color(0xFF2C3E70), outlineWidth: 0.6, minZoom: 14),
    AreaLayer(const {MapKind.landmark}, outline: _cyan.withValues(alpha: 0.55), outlineWidth: 2, outlineBlur: 2, outlineMinZoom: 14, minZoom: 13),
    AreaLayer(const {MapKind.landmark},
        fill: const Color(0xFF1B2A52), outline: _cyan.withValues(alpha: 0.9), outlineWidth: 0.9, outlineMinZoom: 14, minZoom: 13),
    for (final (kind, width) in roadKinds)
      LineLayer({kind}, color: const Color(0xFF2A3556), width: width, level: LevelFilter.tunnels, dash: const [4, 3]),
    for (final (kind, width) in roadKinds) LineLayer({kind}, color: const Color(0xFF2E3B66), width: width.plus(1)),
    const LineLayer({MapKind.path}, color: Color(0xFF3B4D80), width: pathWidth, dash: [2, 2]),
    for (final (kind, width) in roadKinds) LineLayer({kind}, color: roadFill[kind]!, width: width),
    for (final MapEntry(key: kind, value: color) in lanes.entries) ...[
      LineLayer({kind}, color: color.withValues(alpha: 0.35), width: _laneGlow, blur: 2),
      LineLayer({kind}, color: color.withValues(alpha: 0.9), width: _laneWidth),
    ],
    const LineLayer({MapKind.rail}, color: Color(0xFF6E5CC8), width: railWidth, dash: [6, 3], cap: StrokeCap.butt),
    const LineLayer({MapKind.path}, color: Color(0xFF3B4D80), width: pathWidth, level: LevelFilter.bridges, dash: [2, 2]),
    for (final (kind, width) in roadKinds) ...[
      LineLayer({kind}, color: const Color(0xFF4A5C94), width: width.plus(2.2), level: LevelFilter.bridges, cap: StrokeCap.butt),
      LineLayer({kind}, color: roadFill[kind]!, width: width, level: LevelFilter.bridges),
    ],
    for (final MapEntry(key: kind, value: color) in lanes.entries)
      LineLayer({kind}, color: color.withValues(alpha: 0.9), width: _laneWidth, level: LevelFilter.bridges),
  ];
  final dark = _void.withValues(alpha: 0.85);
  return MapStyle(
    id: 'space',
    background: _void,
    decor: _StarDecor(),
    layers: layers,
    labels: {
      LabelKind.street: LabelLook(
        color: const Color(0xFFB9C8F0),
        halo: dark,
        fontFamily: 'Exo2',
        size: const ZoomCurve([(15, 10), (16, 11), (17, 12), (18, 13)]).capped(13),
      ),
      LabelKind.majorRoad: LabelLook(
        color: const Color(0xFFD6E2FF),
        halo: dark,
        fontFamily: 'Exo2',
        weight: FontWeight.w600,
        size: const ZoomCurve([(13, 10), (15, 11), (17, 12.5), (18, 13.5)]).capped(13.5),
      ),
      LabelKind.water: LabelLook(
        color: const Color(0xFFC4B5FF),
        halo: dark,
        fontFamily: 'Exo2',
        italic: true,
        size: const ZoomCurve([(13, 11), (16, 13)]).capped(14),
      ),
      LabelKind.town: LabelLook(
        color: _cyan,
        halo: _cyan.withValues(alpha: 0.35),
        haloWidth: 2.5,
        haloBlur: 3,
        fontFamily: 'Orbitron',
        weight: FontWeight.w700,
        letterSpacing: 1.5,
        upperCase: true,
        size: const ZoomCurve([(11, 10), (13, 12.5), (14, 13.5)]).capped(14.5),
      ),
      LabelKind.suburb: LabelLook(
        color: const Color(0xFF8FA3D9),
        halo: dark,
        haloWidth: 2,
        fontFamily: 'Orbitron',
        weight: FontWeight.w500,
        letterSpacing: 1.5,
        upperCase: true,
        size: const ZoomCurve([(13, 9), (15, 10.5), (16, 11.5)]).capped(11.5),
      ),
      LabelKind.neighbourhood: LabelLook(
        color: const Color(0xFF8392C0),
        halo: dark,
        haloWidth: 2,
        fontFamily: 'Exo2',
        letterSpacing: 0.6,
        size: const ZoomCurve([(15, 10.5), (17, 12)]).capped(12),
      ),
      LabelKind.area: LabelLook(
        color: const Color(0xFF7FD8C9),
        halo: dark,
        fontFamily: 'Exo2',
        italic: true,
        size: const ZoomCurve([(15, 10), (17, 11.5)]).capped(12),
      ),
    },
  );
}();

/// Stars on the background of every tile, and space dust in parks.
class _StarDecor extends MapDecor {
  Future<void>? _ready;
  Shader? _dust;

  @override
  Future<void> prepare() => _ready ??= () async {
        const fine = 3.0;
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder)..scale(fine);
        final p = Paint()..color = _cyan.withValues(alpha: 0.22);
        for (final o in const [Offset(3, 4), Offset(11, 2), Offset(7, 10), Offset(14, 13), Offset(2, 14), Offset(10, 7)]) {
          canvas.drawCircle(o, 0.55, p);
        }
        final image = await recorder.endRecording().toImage((16 * fine).round(), (16 * fine).round());
        _dust = ImageShader(image, TileMode.repeated, TileMode.repeated, Matrix4.diagonal3Values(1 / fine, 1 / fine, 1).storage);
      }();

  @override
  Shader? pattern(String name) => name == 'dust' ? _dust : null;

  /// The same stars for a tile every time; none cut by its edges.
  @override
  void paintUnder(Canvas canvas, int z, int tx, int ty) {
    final rnd = math.Random((z * 73856093) ^ (tx * 19349663) ^ (ty * 83492791));
    final star = Paint();
    for (var i = 0; i < 26; i++) {
      final o = Offset(4 + rnd.nextDouble() * (tileSize - 8), 4 + rnd.nextDouble() * (tileSize - 8));
      final warm = rnd.nextDouble() < 0.2;
      star.color = (warm ? const Color(0xFFFFE2B8) : const Color(0xFFD8E4FF)).withValues(alpha: 0.25 + 0.6 * rnd.nextDouble());
      canvas.drawCircle(o, 0.35 + 0.6 * rnd.nextDouble(), star);
    }
    // A bright one now and then, with a glow and a twinkle.
    if (rnd.nextDouble() < 0.45) {
      final o = Offset(12 + rnd.nextDouble() * (tileSize - 24), 12 + rnd.nextDouble() * (tileSize - 24));
      canvas
        ..drawCircle(o, 3, glow(const Color(0x88BFD4FF), 2.5))
        ..drawCircle(o, 1.2, Paint()..color = Colors.white);
      final ray = Paint()
        ..color = const Color(0x99E6ECFF)
        ..strokeWidth = 0.6;
      canvas
        ..drawLine(o - const Offset(5, 0), o + const Offset(5, 0), ray)
        ..drawLine(o - const Offset(0, 5), o + const Offset(0, 5), ray);
    }
  }
}

// ---------------------------------------------------------------------------
// Markers.

/// A rocket in the line's colour, nose first along [heading] (radians
/// clockwise from up); the number in an upright porthole.
class _RocketPainter extends CustomPainter {
  _RocketPainter(this.lineRef, {required this.heading});

  final String lineRef;
  final double heading;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final k = size.shortestSide / 50;
    final color = LineColors.of(lineRef);
    final edge = Paint()
      ..color = _starlight.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeJoin = StrokeJoin.round;

    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..scale(k)
      ..rotate(heading);
    // Pointing up; its middle on the centre.
    final body = Path()
      ..moveTo(0, -22)
      ..cubicTo(6, -16, 8.5, -8, 8.5, 2)
      ..lineTo(8.5, 12)
      ..quadraticBezierTo(0, 15, -8.5, 12)
      ..lineTo(-8.5, 2)
      ..cubicTo(-8.5, -8, -6, -16, 0, -22)
      ..close();
    Path fin(double side) => Path()
      ..moveTo(side * 8, 1)
      ..lineTo(side * 14.5, 13)
      ..lineTo(side * 13.5, 17)
      ..lineTo(side * 7, 12.5)
      ..close();
    // The exhaust is [_ExhaustPainter]'s, under it. The glow is strokes,
    // not a blur: there may be fifty rockets on the map.
    paintHalo(canvas, body, color.withValues(alpha: 0.55), spread: 6);
    final finColor = Paint()..color = shade(color, -0.15);
    for (final side in [-1.0, 1.0]) {
      canvas
        ..drawPath(fin(side), finColor)
        ..drawPath(fin(side), edge);
    }
    canvas
      ..drawPath(body, Paint()..color = color)
      ..drawPath(
        Path()
          ..moveTo(0, -22)
          ..cubicTo(3.5, -18.5, 5.2, -15, 6, -12)
          ..lineTo(-6, -12)
          ..cubicTo(-5.2, -15, -3.5, -18.5, 0, -22)
          ..close(),
        Paint()..color = _starlight.withValues(alpha: 0.85),
      )
      ..drawPath(body, edge)
      ..restore();

    // The porthole, upright, where the rocket's middle is.
    final hole = c + Offset(math.sin(heading), -math.cos(heading)) * (1 * k);
    final r = 8.6 * k;
    canvas
      ..drawCircle(hole, r, Paint()..color = _deep)
      ..drawCircle(hole, r, edge..strokeWidth = 1.3);
    paintCentredText(
      canvas,
      lineRef,
      hole,
      TextStyle(fontFamily: 'Orbitron', fontWeight: FontWeight.w700, fontSize: 9.5 * k, color: _starlight),
      maxWidth: r * 1.7,
    );
  }

  @override
  bool shouldRepaint(_RocketPainter old) => old.lineRef != lineRef || old.heading != heading;
}

/// A rocket's exhaust, flickering; in [_RocketPainter]'s frame. A gradient
/// glow, not a blur, as it's drawn every frame for every rocket.
class _ExhaustPainter extends CustomPainter {
  _ExhaustPainter(this.time, {required this.heading, required this.phase}) : super(repaint: time);

  final ValueListenable<double> time;
  final double heading, phase;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value + phase;
    final c = size.center(Offset.zero);
    final flicker = 0.5 + 0.3 * math.sin(t * 17) + 0.2 * math.sin(t * 29 + 1);
    final length = 26 + 6 * flicker, width = 4.6 + 0.8 * flicker;
    final flame = Path()
      ..moveTo(-width, 13)
      ..quadraticBezierTo(0, 2 * length - 13, width, 13)
      ..close();
    canvas
      ..translate(c.dx, c.dy)
      ..scale(size.shortestSide / 50)
      ..rotate(heading)
      // The glow round the flame, squeezed to its shape.
      ..save()
      ..translate(0, (13 + length) / 2)
      ..scale(0.5, 1);
    paintGlow(canvas, Offset.zero, (length - 13) / 2 + 7, _amber.withValues(alpha: 0.6 + 0.3 * flicker));
    canvas
      ..restore()
      ..drawPath(
        flame,
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(0, 13),
            Offset(0, length),
            [const Color(0xFFFFF4D6), _amber, _amber.withValues(alpha: 0)],
            [0, 0.45, 1],
          ),
      );
  }

  @override
  bool shouldRepaint(_ExhaustPainter old) => old.time != time || old.heading != heading || old.phase != phase;
}

/// An astronaut drifting in Plaza Mayor, 100 units square: bobbing and
/// turning slowly, on a tether that sways, stars twinkling round.
class _AstronautPainter extends PartsPainter {
  _AstronautPainter(super.time) : super(design: const Size.square(100));

  static const _twinkles = [(16.0, 22.0), (84.0, 30.0), (22.0, 78.0), (80.0, 72.0)];

  @override
  void paintParts(Canvas canvas, double t) {
    final glyph = glyphs.astronaut;
    final centre = Offset(50 + 3 * math.sin(t * 0.31), 44 + 4 * math.sin(t * 0.6));
    final turn = 0.22 * math.sin(t * 0.35);
    paintGlow(canvas, centre, 42, _violet.withValues(alpha: 0.28));
    // The tether, trailing off from the suit's collar.
    final collar = centre + Offset(-math.sin(turn), math.cos(turn)) * 27;
    final wave = 6 * math.sin(t * 0.8);
    canvas.drawPath(
      Path()
        ..moveTo(collar.dx, collar.dy)
        ..cubicTo(collar.dx + 4 + wave, collar.dy + 14, 82 - wave, 76, 96, 98),
      Paint()
        ..shader = ui.Gradient.linear(collar, const Offset(96, 98), [_starlight.withValues(alpha: 0.7), _starlight.withValues(alpha: 0)])
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    for (final (i, (x, y)) in _twinkles.indexed) {
      final on = math.max(0.0, math.sin(t * (0.9 + 0.3 * i) + i * 1.9));
      if (on == 0) continue;
      final c = Offset(x, y);
      paintGlow(canvas, c, 5, _starlight.withValues(alpha: 0.6 * on));
      final ray = Paint()
        ..color = _starlight.withValues(alpha: 0.8 * on)
        ..strokeWidth = 0.6;
      canvas
        ..drawLine(c - Offset(4 * on, 0), c + Offset(4 * on, 0), ray)
        ..drawLine(c - Offset(0, 4 * on), c + Offset(0, 4 * on), ray);
    }
    const height = 56.0;
    final width = glyph.width * height / glyph.height;
    canvas
      ..save()
      ..translate(centre.dx, centre.dy)
      ..rotate(turn);
    glyph.paint(canvas, Offset(-width / 2, -height / 2), height, fill: const Color(0xFFE9EEFF), line: _deep);
    canvas.restore();
  }
}

/// A beacon: a glowing ring with four ticks, filled when selected.
class _BeaconPainter extends CustomPainter {
  _BeaconPainter({required this.color, required this.selected});

  final Color? color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 2.5;
    final ring = color ?? _cyan;
    final stroke = Paint()
      ..color = ring
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    paintGlow(canvas, c, r + 6, ring.withValues(alpha: 0.6), solid: (r - 1) / (r + 6));
    canvas
      ..drawCircle(c, r, Paint()..color = selected ? ring : _deep)
      ..drawCircle(c, r, stroke);
    final tick = Paint()
      ..color = ring
      ..strokeWidth = 1.4;
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 2;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * (r + 0.5), c + d * (r + 2.5), tick);
    }
    canvas.drawCircle(c, r * 0.3, Paint()..color = selected ? _deep : ring);
  }

  @override
  bool shouldRepaint(_BeaconPainter old) => old.color != color || old.selected != selected;
}

/// A ringed planet: blue-green for the user, orange for a picked spot.
class _PlanetPainter extends CustomPainter {
  _PlanetPainter({required this.manual});

  final bool manual;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.26;
    final (light, dark) = manual ? (const Color(0xFFFFC27A), const Color(0xFFD9542B)) : (const Color(0xFF9FF3F5), const Color(0xFF2F6BD6));
    final ringRect = Rect.fromCenter(center: c, width: r * 3.6, height: r * 1.1);
    final ring = Paint()
      ..color = _amber
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    canvas
      ..drawCircle(c, r * 1.5, glow(light.withValues(alpha: 0.45), 5))
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(-0.35)
      ..translate(-c.dx, -c.dy)
      // The back of the ring, then the planet, then the front.
      ..drawArc(ringRect, math.pi, math.pi, false, ring)
      ..drawCircle(
        c,
        r,
        Paint()..shader = ui.Gradient.radial(c - Offset(r * 0.4, r * 0.4), r * 1.6, [light, dark]),
      )
      ..drawArc(ringRect, 0, math.pi, false, ring)
      ..restore();
  }

  @override
  bool shouldRepaint(_PlanetPainter old) => old.manual != manual;
}

/// A ship's heading dial: ticks around, north marked in amber.
class _DialPainter extends CustomPainter {
  _DialPainter({required this.locked});

  final bool locked;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 1;
    canvas
      ..drawCircle(c, r, Paint()..color = _panel.withValues(alpha: 0.9))
      ..drawCircle(
        c,
        r,
        Paint()
          ..color = _cyan.withValues(alpha: 0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    final tick = Paint()
      ..color = _cyan.withValues(alpha: 0.7)
      ..strokeWidth = 1;
    for (var i = 1; i < 8; i++) {
      final a = i * math.pi / 4 - math.pi / 2;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * (r - (i.isEven ? 4 : 2.5)), c + d * (r - 1), tick);
    }
    final north = Path()
      ..moveTo(c.dx, c.dy - r + 2)
      ..lineTo(c.dx + r * 0.32, c.dy + r * 0.1)
      ..lineTo(c.dx, c.dy - r * 0.05)
      ..lineTo(c.dx - r * 0.32, c.dy + r * 0.1)
      ..close();
    canvas
      ..drawPath(north, glow(_amber.withValues(alpha: 0.6), 2.5))
      ..drawPath(north, Paint()..color = locked ? _cyan : _amber)
      ..drawCircle(c + Offset(0, r * 0.38), 1.6, Paint()..color = _cyan.withValues(alpha: 0.8));
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.locked != locked;
}
