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
import 'drift.dart';
import 'glyphs.dart' as glyphs;
import 'kit.dart';

const _night = Color(0xFF07060D);
const _surface = Color(0xFF0B0A14);
const _text = Color(0xFFE6E4F5);
const _magenta = Color(0xFFFF2A6D);
const _cyan = Color(0xFF05D9E8);
const _yellow = Color(0xFFF9F002);

/// A city at night in neon: a glowing grid, lit edges, buses as hover cars
/// with light trails. Always dark.
class CyberpunkLook extends AppLook {
  const CyberpunkLook();

  @override
  String get id => 'cyberpunk';

  @override
  String title(AppLocalizations t) => t.lookCyberpunk;

  @override
  String subtitle(AppLocalizations t) => t.lookCyberpunkSub;

  @override
  Brightness? get brightness => Brightness.dark;

  @override
  ThemeData theme(Brightness brightness) => withLook(_theme);

  @override
  MapStyle mapStyle(Brightness brightness) => _mapStyle;

  @override
  String? get numberFont => 'ShareTechMono';

  @override
  Size busSize({required bool heading}) => const Size.square(52);

  @override
  bool get animated => true;

  /// Hovering: the glow under the car breathes and its thrusters flicker.
  /// The car itself (with its costly glows) is drawn once, not every frame.
  @override
  Widget bus(BuildContext context, String lineRef, double? bearing) {
    final heading = bearing == null ? null : screenHeading(bearing, MapCamera.of(context).rotationRad);
    return MovingParts(
      under: (time) => _ThrusterPainter(time, lineRef, heading: heading, phase: Ambient.phase(lineRef)),
      still: _HoverCarPainter(lineRef, heading: heading),
    );
  }

  @override
  Widget stop(BuildContext context, {Color? color, required bool selected, required double size}) => CustomPaint(
        size: Size.square(size),
        painter: _HexPainter(color: color, selected: selected),
      );

  /// A reticle, slowly turning.
  @override
  Widget user(BuildContext context, {required bool manual}) => AmbientMotion(
        transform: (t) => Matrix4.rotationZ(t * 0.6),
        child: CustomPaint(
          size: const Size.square(32),
          painter: _TargetPainter(manual: manual),
        ),
      );

  @override
  Widget compass(BuildContext context, {required double rotation, required bool locked}) => Transform.rotate(
        angle: rotation,
        child: CustomPaint(size: const Size.square(30), painter: _ChevronPainter(locked: locked)),
      );

  /// A hologram of a cat over its projector, turning, flickering, now and
  /// then glitching.
  @override
  Widget? plazaMayor(BuildContext context) => const AmbientPaint(_HoloCatPainter.new);

  /// Scanlines and a magenta haze at the edges; a scan sweeping down, and
  /// a light neon rain.
  @override
  Widget? mapOverlay(BuildContext context) => const Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(child: CustomPaint(painter: _ScanlinePainter(), child: SizedBox.expand())),
          AmbientPaint(_ScanPainter.new),
          Drift(bit: _rain, density: 0.4, minSize: 7, maxSize: 14, speed: 420, sway: 0, wind: 60, tilt: true),
        ],
      );
}

/// The hologram in Plaza Mayor, 100 units square: a cat in cyan light
/// turning slowly over a projector, in a cone of light, scanlines running
/// through it, flickering, and now and then glitching in magenta.
class _HoloCatPainter extends PartsPainter {
  _HoloCatPainter(super.time) : super(design: const Size.square(100));

  @override
  void paintParts(Canvas canvas, double t) {
    const base = Offset(50, 88);
    // Dark round it, as round any projection.
    paintGlow(canvas, const Offset(50, 56), 50, _night.withValues(alpha: 0.8), solid: 0.55);
    // The cone of light, widening upwards.
    canvas.drawPath(
      Path()..addPolygon(const [Offset(36, 87), Offset(64, 87), Offset(82, 18), Offset(18, 18)], true),
      Paint()..shader = ui.Gradient.linear(const Offset(0, 87), const Offset(0, 18), [_cyan.withValues(alpha: 0.26), _cyan.withValues(alpha: 0)]),
    );
    paintGlow(canvas, const Offset(50, 54), 38, _cyan.withValues(alpha: 0.16));
    // The projector.
    final rim = Path()..addOval(Rect.fromCenter(center: base, width: 46, height: 12));
    paintHalo(canvas, rim, _magenta.withValues(alpha: 0.7), spread: 3);
    canvas
      ..drawPath(rim, Paint()..color = _surface)
      ..drawPath(
        rim,
        Paint()
          ..color = _magenta
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      )
      ..drawOval(Rect.fromCenter(center: base, width: 28, height: 6), Paint()..color = _cyan.withValues(alpha: 0.45))
      ..drawOval(
        Rect.fromCenter(center: base, width: 28, height: 6),
        Paint()
          ..color = _cyan
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
    // A ring of data turning round the cat's feet.
    final ring = Paint()
      ..color = _cyan.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (var i = 0; i < 6; i++) {
      canvas.drawArc(Rect.fromCenter(center: const Offset(50, 80), width: 44, height: 9), t * 0.9 + i * math.pi / 3, 0.55, false, ring);
    }

    // The cat, turning: drawn narrower as it turns side on, mirrored past.
    final glyph = glyphs.cat;
    const height = 54.0;
    final width = glyph.width * height / glyph.height;
    final turn = math.cos(t * 0.6);
    final flicker = 0.82 + 0.18 * math.sin(t * 23) * math.sin(t * 3.1);
    // A glitch for a moment every few seconds.
    final glitch = (t % 4.7) < 0.18;
    const box = Rect.fromLTRB(16, 22, 84, 82);
    canvas.saveLayer(box, Paint());
    void cat(Color color, double dx) {
      canvas
        ..save()
        ..translate(50 + dx, 0)
        ..scale(math.max(turn.abs(), 0.06) * (turn < 0 ? -1 : 1), 1);
      glyph.paint(canvas, Offset(-width / 2, 80 - height), height, fill: color.withValues(alpha: 0.3 * flicker), line: color.withValues(alpha: flicker));
      canvas.restore();
    }

    if (glitch) cat(_magenta, 3);
    cat(_cyan, glitch ? -2 : 0);
    // Scanlines through it, drifting down.
    final cut = Paint()
      ..blendMode = BlendMode.dstOut
      ..color = const Color(0x99000000)
      ..strokeWidth = 0.9;
    for (var y = box.top + (t * 5) % 2.8; y < box.bottom; y += 2.8) {
      canvas.drawLine(Offset(box.left, y), Offset(box.right, y), cut);
    }
    canvas.restore();
  }
}

/// A streak of rain, catching the neon.
void _rain(Canvas canvas, double size, double seed) {
  canvas.drawLine(
    Offset(0, -size),
    Offset(0, size),
    Paint()
      ..color = (seed < 0.3 ? _magenta : _cyan).withValues(alpha: 0.18 + 0.17 * seed)
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round,
  );
}

/// A faint band of light sweeping down the screen, like a scan.
class _ScanPainter extends CustomPainter {
  _ScanPainter(this.time) : super(repaint: time);

  final ValueListenable<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    const band = 90.0;
    final y = (time.value * 45) % (size.height + 3 * band) - band;
    final rect = Rect.fromLTWH(0, y - band / 2, size.width, band);
    canvas
      ..drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(
            rect.topCenter,
            rect.bottomCenter,
            [_cyan.withValues(alpha: 0), _cyan.withValues(alpha: 0.05), _cyan.withValues(alpha: 0)],
            [0, 0.85, 1],
          ),
      )
      ..drawRect(Rect.fromLTWH(0, y + band * 0.35, size.width, 1), Paint()..color = _cyan.withValues(alpha: 0.1));
  }

  @override
  bool shouldRepaint(_ScanPainter old) => old.time != time;
}

// ---------------------------------------------------------------------------
// App theme.

final ThemeData _theme = () {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: _magenta,
    onPrimary: Color(0xFF2A0010),
    primaryContainer: Color(0xFF4A0F26),
    onPrimaryContainer: Color(0xFFFFD0DD),
    secondary: _cyan,
    onSecondary: Color(0xFF00292D),
    secondaryContainer: Color(0xFF063C42),
    onSecondaryContainer: Color(0xFFB8F6FA),
    tertiary: _yellow,
    onTertiary: Color(0xFF262400),
    tertiaryContainer: Color(0xFF3A3700),
    onTertiaryContainer: Color(0xFFFCFAB0),
    error: Color(0xFFFF5C5C),
    onError: Color(0xFF330000),
    errorContainer: Color(0xFF5A1010),
    onErrorContainer: Color(0xFFFFD6D6),
    surface: _surface,
    onSurface: _text,
    onSurfaceVariant: Color(0xFFA49FC4),
    surfaceContainerLowest: Color(0xFF08070F),
    surfaceContainerLow: Color(0xFF100E1C),
    surfaceContainer: Color(0xFF151226),
    surfaceContainerHigh: Color(0xFF1A1630),
    surfaceContainerHighest: Color(0xFF201B3A),
    outline: Color(0xFF4A3F78),
    outlineVariant: Color(0xFF2A2445),
    inverseSurface: _text,
    onInverseSurface: _surface,
    inversePrimary: Color(0xFFB0124A),
    surfaceTint: _magenta,
  );
  return lookThemeData(
    scheme: scheme,
    font: 'ChakraPetch',
    shape: BeveledRectangleBorder(borderRadius: BorderRadius.circular(7)),
    text: lookTextTheme(
      brightness: Brightness.dark,
      body: 'ChakraPetch',
      title: 'ChakraPetch',
      color: _text,
      titleWeight: FontWeight.w700,
      titleSpacing: 1.5,
    ),
  );
}();

// ---------------------------------------------------------------------------
// Map.

final MapStyle _mapStyle = () {
  const water = Color(0xFF03131C);
  const roadFill = {
    MapKind.service: Color(0xFF1A1628),
    MapKind.pedestrian: Color(0xFF1C1730),
    MapKind.street: Color(0xFF1E1A2E),
    MapKind.tertiary: Color(0xFF1A1628),
    MapKind.secondary: Color(0xFF1C1730),
    MapKind.primary: Color(0xFF1F1934),
    MapKind.trunk: Color(0xFF221B38),
    MapKind.motorway: Color(0xFF221B38),
  };
  // Lit edges: cyan on the middle roads, magenta on the main ones.
  const edges = {
    MapKind.tertiary: _cyan,
    MapKind.secondary: _cyan,
    MapKind.primary: _magenta,
    MapKind.trunk: _magenta,
    MapKind.motorway: _magenta,
  };
  final layers = <MapLayer>[
    const AreaLayer({MapKind.farmland}, fill: Color(0xFF0A0912)),
    const AreaLayer({MapKind.wood}, fill: Color(0xFF08130F), pattern: 'scan'),
    const AreaLayer({MapKind.residential}, fill: Color(0xFF0D0B18)),
    const AreaLayer({MapKind.commercial}, fill: Color(0xFF140A1A)),
    const AreaLayer({MapKind.industrial}, fill: Color(0xFF0A1216)),
    const AreaLayer({MapKind.institution}, fill: Color(0xFF0E0E1E)),
    const AreaLayer({MapKind.cemetery}, fill: Color(0xFF0A1210), pattern: 'scan'),
    const AreaLayer({MapKind.park}, fill: Color(0xFF081814), pattern: 'scan'),
    const AreaLayer({MapKind.sport}, fill: Color(0xFF0A1A1A)),
    const AreaLayer({MapKind.parking}, fill: Color(0xFF100E1E)),
    AreaLayer(const {MapKind.pedestrianArea}, fill: const Color(0xFF15122A), outline: _magenta.withValues(alpha: 0.35), outlineWidth: 0.6),
    AreaLayer(const {MapKind.water}, outline: _cyan.withValues(alpha: 0.7), outlineWidth: 1.6, outlineBlur: 2, outlineMinZoom: 11),
    AreaLayer(const {MapKind.water}, fill: water, outline: _cyan.withValues(alpha: 0.9), outlineWidth: 0.6, outlineMinZoom: 12),
    LineLayer(const {MapKind.river}, color: _cyan.withValues(alpha: 0.5), width: riverWidth.plus(2), blur: 2.5),
    const LineLayer({MapKind.river}, color: water, width: riverWidth),
    const LineLayer({MapKind.stream}, color: Color(0xFF0B4C5A), width: streamWidth),
    const AreaLayer({MapKind.bridgeArea}, fill: Color(0xFF1A1630)),
    AreaLayer(const {MapKind.building}, fill: const Color(0xFF130F24), outline: _magenta.withValues(alpha: 0.3), outlineWidth: 0.6, minZoom: 14),
    AreaLayer(const {MapKind.landmark}, outline: _yellow.withValues(alpha: 0.6), outlineWidth: 1.8, outlineBlur: 2, outlineMinZoom: 14, minZoom: 13),
    AreaLayer(const {MapKind.landmark},
        fill: const Color(0xFF1A0E2A), outline: _yellow.withValues(alpha: 0.9), outlineWidth: 0.8, outlineMinZoom: 14, minZoom: 13),
    for (final (kind, width) in roadKinds)
      LineLayer({kind}, color: const Color(0xFF2B2142), width: width, level: LevelFilter.tunnels, dash: const [4, 3]),
    for (final (kind, width) in roadKinds)
      if (edges[kind] case final color?) ...[
        LineLayer({kind}, color: color.withValues(alpha: 0.6), width: width.plus(3), blur: 2),
        LineLayer({kind}, color: color.withValues(alpha: 0.95), width: width.plus(1.2)),
      ] else
        LineLayer({kind}, color: const Color(0xFF3A2A66), width: width.plus(1.2)),
    const LineLayer({MapKind.path}, color: Color(0xFF3D2F66), width: pathWidth, dash: [2, 2]),
    for (final (kind, width) in roadKinds) LineLayer({kind}, color: roadFill[kind]!, width: width),
    LineLayer(const {MapKind.rail}, color: _yellow.withValues(alpha: 0.7), width: railWidth, dash: const [8, 4], cap: StrokeCap.butt),
    const LineLayer({MapKind.path}, color: Color(0xFF3D2F66), width: pathWidth, level: LevelFilter.bridges, dash: [2, 2]),
    for (final (kind, width) in roadKinds) ...[
      LineLayer({kind}, color: (edges[kind] ?? const Color(0xFF4A3F78)).withValues(alpha: 0.9), width: width.plus(2), level: LevelFilter.bridges, cap: StrokeCap.butt),
      LineLayer({kind}, color: roadFill[kind]!, width: width, level: LevelFilter.bridges),
    ],
  ];
  final dark = _night.withValues(alpha: 0.85);
  return MapStyle(
    id: 'cyberpunk',
    background: _night,
    decor: _GridDecor(),
    layers: layers,
    labels: {
      LabelKind.street: LabelLook(
        color: const Color(0xFFCFCBEA),
        halo: dark,
        fontFamily: 'ChakraPetch',
        size: const ZoomCurve([(15, 10), (16, 11), (17, 12), (18, 13)]).capped(13),
      ),
      LabelKind.majorRoad: LabelLook(
        color: const Color(0xFFF2F0FF),
        halo: dark,
        fontFamily: 'ChakraPetch',
        weight: FontWeight.w600,
        letterSpacing: 0.8,
        upperCase: true,
        size: const ZoomCurve([(13, 9.5), (15, 10.5), (17, 12), (18, 13)]).capped(13),
      ),
      LabelKind.water: LabelLook(
        color: const Color(0xFF7DEFF7),
        halo: dark,
        fontFamily: 'ChakraPetch',
        size: const ZoomCurve([(13, 11), (16, 13)]).capped(14),
      ),
      LabelKind.town: LabelLook(
        color: const Color(0xFFFF7AA2),
        halo: _magenta.withValues(alpha: 0.5),
        haloWidth: 2.5,
        haloBlur: 3,
        fontFamily: 'ChakraPetch',
        weight: FontWeight.w700,
        letterSpacing: 2.5,
        upperCase: true,
        size: const ZoomCurve([(11, 11), (13, 14), (14, 15)]).capped(16),
      ),
      LabelKind.suburb: LabelLook(
        color: _cyan.withValues(alpha: 0.85),
        halo: dark,
        haloWidth: 2,
        fontFamily: 'ShareTechMono',
        letterSpacing: 2,
        upperCase: true,
        size: const ZoomCurve([(13, 10), (15, 11.5), (16, 12.5)]).capped(12.5),
      ),
      LabelKind.neighbourhood: LabelLook(
        color: const Color(0xFF9C95C9),
        halo: dark,
        haloWidth: 2,
        fontFamily: 'ShareTechMono',
        letterSpacing: 0.8,
        size: const ZoomCurve([(15, 10.5), (17, 12)]).capped(12),
      ),
      LabelKind.area: LabelLook(
        color: const Color(0xFF6FE3B5),
        halo: dark,
        fontFamily: 'ChakraPetch',
        italic: true,
        size: const ZoomCurve([(15, 10), (17, 11.5)]).capped(12),
      ),
    },
  );
}();

/// A faint grid under the city, and diagonal scan lines in parks.
class _GridDecor extends MapDecor {
  Future<void>? _ready;
  Shader? _scan;

  @override
  Future<void> prepare() => _ready ??= () async {
        const fine = 3.0;
        final recorder = ui.PictureRecorder();
        Canvas(recorder)
          ..scale(fine)
          ..drawLine(
            const Offset(-1, 9),
            const Offset(9, -1),
            Paint()
              ..color = _cyan.withValues(alpha: 0.16)
              ..strokeWidth = 0.6,
          );
        final image = await recorder.endRecording().toImage((8 * fine).round(), (8 * fine).round());
        _scan = ImageShader(image, TileMode.repeated, TileMode.repeated, Matrix4.diagonal3Values(1 / fine, 1 / fine, 1).storage);
      }();

  @override
  Shader? pattern(String name) => name == 'scan' ? _scan : null;

  @override
  void paintUnder(Canvas canvas, int z, int tx, int ty) {
    final minor = Paint()
      ..color = const Color(0xFF1B1530)
      ..strokeWidth = 0.6;
    final major = Paint()
      ..color = const Color(0xFF2E2150)
      ..strokeWidth = 0.8;
    for (var i = 0; i < 8; i++) {
      final d = i * tileSize / 8;
      final p = i == 0 ? major : minor;
      canvas
        ..drawLine(Offset(d, 0), Offset(d, tileSize), p)
        ..drawLine(Offset(0, d), Offset(tileSize, d), p);
    }
  }
}

// ---------------------------------------------------------------------------
// Markers.

/// Scanlines over the whole map, and a magenta haze at its edges.
class _ScanlinePainter extends CustomPainter {
  const _ScanlinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.radial(
          rect.center,
          size.longestSide * 0.62,
          [_magenta.withValues(alpha: 0), _magenta.withValues(alpha: 0), _magenta.withValues(alpha: 0.16)],
          [0, 0.6, 1],
        ),
    );
    // All the lines in one go.
    final lines = Path();
    for (var y = 0.0; y < size.height; y += 3) {
      lines.addRect(Rect.fromLTWH(0, y, size.width, 1));
    }
    canvas.drawPath(lines, Paint()..color = const Color(0x1A000000));
  }

  @override
  bool shouldRepaint(_ScanlinePainter old) => false;
}

/// A hover car seen from above, outlined in the line's neon; nose along
/// [heading] (radians clockwise from up) when known. The number stays
/// upright.
class _HoverCarPainter extends CustomPainter {
  _HoverCarPainter(this.lineRef, {required this.heading});

  final String lineRef;
  final double? heading;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final k = size.shortestSide / 52;
    final color = LineColors.of(lineRef);
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..scale(k)
      // East when the heading isn't known.
      ..rotate(heading ?? math.pi / 2);
    final body = RRect.fromRectAndCorners(
      const Rect.fromLTRB(-9.5, -18, 9.5, 16),
      topLeft: const Radius.circular(8),
      topRight: const Radius.circular(8),
      bottomLeft: const Radius.circular(4),
      bottomRight: const Radius.circular(4),
    );
    // The light trails behind are [_ThrusterPainter]'s, under it.
    // Glows drawn as strokes and gradients, not blurs: there may be fifty
    // cars on the map, redrawn whenever anything moves.
    paintHalo(canvas, Path()..addRRect(body.inflate(0.5)), color.withValues(alpha: 0.8), spread: 4.5);
    canvas
      ..drawRRect(body, Paint()..color = const Color(0xFF0E0B18))
      ..drawRRect(
        body,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      )
      // Windscreen.
      ..drawPath(
        Path()
          ..moveTo(-6.5, -11)
          ..quadraticBezierTo(0, -14.5, 6.5, -11)
          ..lineTo(5, -7)
          ..quadraticBezierTo(0, -9, -5, -7)
          ..close(),
        Paint()..color = _cyan.withValues(alpha: 0.55),
      );
    // Headlights.
    for (final x in [-5.0, 5.0]) {
      paintGlow(canvas, Offset(x, -17), 5.5, Colors.white.withValues(alpha: 0.8));
      canvas.drawCircle(Offset(x, -17), 1.2, Paint()..color = Colors.white);
    }
    canvas.restore();
    paintCentredText(
      canvas,
      lineRef,
      c,
      TextStyle(fontFamily: 'ShareTechMono', fontSize: 13 * k, color: Colors.white),
      maxWidth: 17 * k,
      outline: color.withValues(alpha: 0.6),
      outlineWidth: 1.4,
    );
  }

  @override
  bool shouldRepaint(_HoverCarPainter old) => old.lineRef != lineRef || old.heading != heading;
}

/// Under a hover car, in its frame: a glow breathing as it hovers, and the
/// light trailing from its thrusters, flickering. Gradients, not blurs, as
/// it's drawn every frame for every car.
class _ThrusterPainter extends CustomPainter {
  _ThrusterPainter(this.time, this.lineRef, {required this.heading, required this.phase}) : super(repaint: time);

  final ValueListenable<double> time;
  final String lineRef;
  final double? heading;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value + phase;
    final color = LineColors.of(lineRef);
    final c = size.center(Offset.zero);
    canvas
      ..translate(c.dx, c.dy)
      ..scale(size.shortestSide / 52)
      // East when the heading isn't known.
      ..rotate(heading ?? math.pi / 2);
    final hover = 0.5 + 0.5 * math.sin(t * 2.2);
    canvas
      ..save()
      ..scale(1, 1.55)
      ..drawCircle(
        Offset.zero,
        14 + 2 * hover,
        Paint()..shader = ui.Gradient.radial(Offset.zero, 14 + 2 * hover, [color.withValues(alpha: 0.2 + 0.2 * hover), color.withValues(alpha: 0)]),
      )
      ..restore();
    final flicker = 0.5 + 0.3 * math.sin(t * 15) + 0.2 * math.sin(t * 23 + 1);
    final end = 23 + 6 * flicker;
    for (final x in [-6.0, 6.0]) {
      canvas.drawLine(
        Offset(x, 16),
        Offset(x, end),
        Paint()
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..shader = ui.Gradient.linear(Offset(x, 16), Offset(x, end), [color, color.withValues(alpha: 0)]),
      );
    }
  }

  @override
  bool shouldRepaint(_ThrusterPainter old) =>
      old.time != time || old.lineRef != lineRef || old.heading != heading || old.phase != phase;
}

/// A neon hexagon, filled when selected.
class _HexPainter extends CustomPainter {
  _HexPainter({required this.color, required this.selected});

  final Color? color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 2;
    final neon = color ?? _magenta;
    final hex = Path()
      ..addPolygon([
        for (var i = 0; i < 6; i++) c + Offset(math.cos(i * math.pi / 3 - math.pi / 2), math.sin(i * math.pi / 3 - math.pi / 2)) * r,
      ], true);
    paintHalo(canvas, hex, neon.withValues(alpha: 0.7), spread: 3.5);
    canvas
      ..drawPath(hex, Paint()..color = selected ? neon : _night)
      ..drawPath(
        hex,
        Paint()
          ..color = neon
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      )
      ..drawCircle(c, r * 0.28, Paint()..color = selected ? _night : neon);
  }

  @override
  bool shouldRepaint(_HexPainter old) => old.color != color || old.selected != selected;
}

/// A targeting reticle: yellow for the user, magenta for a picked spot.
class _TargetPainter extends CustomPainter {
  _TargetPainter({required this.manual});

  final bool manual;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 4;
    final color = manual ? _magenta : _yellow;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.square;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r + 6,
      Paint()..shader = ui.Gradient.radial(c, r + 6, [color.withValues(alpha: 0.35), color.withValues(alpha: 0.35), color.withValues(alpha: 0)], [0, 0.6, 1]),
    );
    // The ring in four arcs, with ticks across the gaps.
    for (var i = 0; i < 4; i++) {
      canvas.drawArc(rect, i * math.pi / 2 + 0.35, math.pi / 2 - 0.7, false, stroke);
      final a = i * math.pi / 2;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * (r - 4), c + d * (r + 3), stroke);
    }
    paintGlow(canvas, c, 5.5, color);
    canvas.drawCircle(c, 2.2, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_TargetPainter old) => old.manual != manual;
}

/// A chevron pointing north in a hexagon.
class _ChevronPainter extends CustomPainter {
  _ChevronPainter({required this.locked});

  final bool locked;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 1;
    final hex = Path()
      ..addPolygon([
        for (var i = 0; i < 6; i++) c + Offset(math.cos(i * math.pi / 3), math.sin(i * math.pi / 3)) * r,
      ], true);
    final color = locked ? _cyan : _magenta;
    canvas
      ..drawPath(hex, Paint()..color = _surface.withValues(alpha: 0.9))
      ..drawPath(
        hex,
        Paint()
          ..color = _cyan.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    final chevron = Path()
      ..moveTo(c.dx, c.dy - r * 0.62)
      ..lineTo(c.dx + r * 0.42, c.dy + r * 0.3)
      ..lineTo(c.dx, c.dy + r * 0.08)
      ..lineTo(c.dx - r * 0.42, c.dy + r * 0.3)
      ..close();
    canvas
      ..drawPath(chevron, glow(color.withValues(alpha: 0.7), 2.5))
      ..drawPath(chevron, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ChevronPainter old) => old.locked != locked;
}
