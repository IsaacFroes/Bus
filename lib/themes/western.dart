import 'dart:async';
import 'dart:isolate';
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
import 'glyph.dart';
import 'glyphs.dart' as glyphs;

/// Ink and paper.
const _ink = Color(0xFF3A2715);
const _paper = Color(0xFFF3E6C8);
const _mapPaper = Color(0xFFEBD9B0);
const _wood = Color(0xFF8A5A30);
const _gold = Color(0xFFD9A441);
const _rust = Color(0xFFB4532A);

/// An old map of the Wild West: parchment and ink, serif type, buses as
/// horse-drawn wagons, a sheriff's star for the user. Always light.
class WesternLook extends AppLook {
  const WesternLook();

  @override
  String get id => 'western';

  @override
  String title(AppLocalizations t) => t.lookWestern;

  @override
  String subtitle(AppLocalizations t) => t.lookWesternSub;

  @override
  Brightness? get brightness => Brightness.light;

  @override
  ThemeData theme(Brightness brightness) => withLook(_theme);

  @override
  MapStyle mapStyle(Brightness brightness) => _mapStyle;

  /// IM Fell's old-style digits are too small on badges.
  @override
  String? get numberFont => 'Rye';

  @override
  Size busSize({required bool heading}) => _WagonPainter.design * 0.85;

  @override
  bool get animated => true;

  /// The wheels turn and the horse trots.
  @override
  Widget bus(BuildContext context, String lineRef, double? bearing) {
    // Facing the way it goes on screen (the map may be turned); east when
    // unknown.
    final heading = (bearing ?? 90) * math.pi / 180 + MapCamera.of(context).rotationRad;
    final right = math.sin(heading) >= 0;
    return MovingParts(
      still: _WagonPainter(lineRef, facingRight: right),
      over: (time) => _TrotPainter(time, facingRight: right, phase: Ambient.phase(lineRef)),
    );
  }

  /// A town's ring on an old map.
  @override
  Widget stop(BuildContext context, {Color? color, required bool selected, required double size}) => CustomPaint(
        size: Size.square(size),
        painter: _StopPainter(color: color, selected: selected),
      );

  /// A sheriff's star, gleaming; rust-coloured for a picked spot.
  @override
  Widget user(BuildContext context, {required bool manual}) => AmbientMotion(
        transform: (t) {
          final k = 1 + 0.05 * math.sin(t * 2);
          return Matrix4.diagonal3Values(k, k, 1);
        },
        child: CustomPaint(
          size: const Size.square(30),
          painter: _GlyphPainter(glyphs.star, fill: manual ? _rust : _gold),
        ),
      );

  @override
  Widget compass(BuildContext context, {required double rotation, required bool locked}) => Transform.rotate(
        angle: rotation,
        child: CustomPaint(size: const Size.square(30), painter: _CompassPainter(locked: locked)),
      );

  /// A wind pump, its wheel turning in the gusts, filling a trough.
  @override
  Widget? plazaMayor(BuildContext context) => const MovingParts(still: _PumpPainter(), over: _WindWheelPainter.new);

  /// Darker, aged edges; now and then a tumbleweed rolling by.
  @override
  Widget? mapOverlay(BuildContext context) => const Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  radius: 0.95,
                  colors: [Color(0x003A2715), Color(0x003A2715), Color(0x4D3A2715)],
                  stops: [0, 0.62, 1],
                ),
              ),
              child: SizedBox.expand(),
            ),
          ),
          AmbientPaint(_TumbleweedPainter.new),
        ],
      );
}

/// A tumbleweed bouncing across the lower screen on the wind, for eight
/// seconds of every thirty.
class _TumbleweedPainter extends CustomPainter {
  _TumbleweedPainter(this.time) : super(repaint: time);

  final ValueListenable<double> time;

  static const _r = 10.0;

  @override
  void paint(Canvas canvas, Size size) {
    const every = 30.0, crossing = 8.0;
    final t = time.value;
    final n = ((t + every - 12) / every).floor();
    final into = (t + every - 12) % every;
    if (into > crossing) return;
    final x = -2 * _r + (size.width + 4 * _r) * into / crossing;
    final ground = size.height * (0.62 + 0.25 * ((n * 0.618) % 1));
    // Bounding along, higher at first.
    final hop = (14 - 8 * into / crossing) * math.sin(into * 3.2).abs();
    final c = Offset(x, ground - _r - hop);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(x, ground), width: 2 * _r * (1 - hop / 40), height: 3),
      Paint()..color = _ink.withValues(alpha: 0.18),
    );
    final twig = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..strokeCap = StrokeCap.round;
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      // Rolling: turned as far as it has gone.
      ..rotate((x + 2 * _r) / _r);
    // A tangle of curling twigs, a few poking out.
    final rnd = math.Random(3);
    for (var i = 0; i < 12; i++) {
      final r = _r * (0.3 + 0.4 * rnd.nextDouble());
      final a = rnd.nextDouble() * 2 * math.pi;
      final o = Offset(math.cos(a), math.sin(a)) * (_r - r) * rnd.nextDouble();
      twig.color = (i.isEven ? _wood : _ink).withValues(alpha: 0.75);
      canvas.drawArc(Rect.fromCircle(center: o, radius: r), rnd.nextDouble() * 2 * math.pi, 1.5 + rnd.nextDouble() * 2.5, false, twig);
    }
    for (var i = 0; i < 7; i++) {
      final a = i * 2 * math.pi / 7 + rnd.nextDouble();
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(d * (_r * 0.75), d * (_r * (1.05 + 0.2 * rnd.nextDouble())), twig..color = _wood.withValues(alpha: 0.75));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TumbleweedPainter old) => old.time != time;
}

// ---------------------------------------------------------------------------
// App theme.

final ThemeData _theme = () {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF7B4A22),
    onPrimary: Color(0xFFFFF4DE),
    primaryContainer: Color(0xFFE9C9A0),
    onPrimaryContainer: Color(0xFF2E1A0A),
    secondary: Color(0xFF8A6A3E),
    onSecondary: Color(0xFFFFF4DE),
    secondaryContainer: Color(0xFFE6D0A4),
    onSecondaryContainer: Color(0xFF2E1F0E),
    tertiary: Color(0xFF5F6B3A),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFD9DDB0),
    onTertiaryContainer: Color(0xFF1E2410),
    error: Color(0xFFA0372A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFF2CDBF),
    onErrorContainer: Color(0xFF3E0F08),
    surface: _paper,
    onSurface: _ink,
    onSurfaceVariant: Color(0xFF6A5236),
    surfaceContainerLowest: Color(0xFFF8EED7),
    surfaceContainerLow: Color(0xFFF0E1BF),
    surfaceContainer: Color(0xFFECDAB4),
    surfaceContainerHigh: Color(0xFFE6D2A8),
    surfaceContainerHighest: Color(0xFFE0CA9C),
    outline: Color(0xFF8C7352),
    outlineVariant: Color(0xFFCDB68E),
    inverseSurface: Color(0xFF3A2C1C),
    onInverseSurface: _paper,
    inversePrimary: Color(0xFFE5B98A),
    surfaceTint: Color(0xFF7B4A22),
  );
  // IM Fell English for text (a little bigger: it runs small), Rye for
  // titles.
  final type = Typography.material2021(platform: defaultTargetPlatform);
  // The sizes (englishLike) are needed here to scale them.
  final body = type.englishLike
      .merge(type.black)
      .apply(fontFamily: 'IMFellEnglish', bodyColor: _ink, displayColor: _ink, fontSizeFactor: 1.08);
  // Inheriting, as Material's own styles do, so switching looks can blend
  // them.
  TextStyle? ink(TextStyle? s) => s?.copyWith(inherit: true);
  TextStyle? rye(TextStyle? s) => s?.copyWith(inherit: true, fontFamily: 'Rye', fontSize: (s.fontSize ?? 16) * 0.9);
  final text = TextTheme(
    displayLarge: rye(body.displayLarge),
    displayMedium: rye(body.displayMedium),
    displaySmall: rye(body.displaySmall),
    headlineLarge: rye(body.headlineLarge),
    headlineMedium: rye(body.headlineMedium),
    headlineSmall: rye(body.headlineSmall),
    titleLarge: rye(body.titleLarge),
    titleMedium: ink(body.titleMedium),
    titleSmall: ink(body.titleSmall),
    bodyLarge: ink(body.bodyLarge),
    bodyMedium: ink(body.bodyMedium),
    bodySmall: ink(body.bodySmall),
    labelLarge: ink(body.labelLarge),
    labelMedium: ink(body.labelMedium),
    labelSmall: ink(body.labelSmall),
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'IMFellEnglish',
    textTheme: text,
    scaffoldBackgroundColor: _paper,
    dividerColor: scheme.outlineVariant,
  );
}();

// ---------------------------------------------------------------------------
// Map.

final MapStyle _mapStyle = () {
  const water = Color(0xFFA9BBA6), shore = Color(0xFF5E7466);
  const roadFill = {
    MapKind.service: Color(0xFFF5E8C8),
    MapKind.pedestrian: Color(0xFFF1E2BE),
    MapKind.street: Color(0xFFF5E8C8),
    MapKind.tertiary: Color(0xFFF5E8C8),
    MapKind.secondary: Color(0xFFEFD9A4),
    MapKind.primary: Color(0xFFE8C88A),
    MapKind.trunk: Color(0xFFD9A86C),
    MapKind.motorway: Color(0xFFD9A86C),
  };
  final casing = _ink.withValues(alpha: 0.85);
  final layers = <MapLayer>[
    const AreaLayer({MapKind.farmland}, fill: Color(0xFFE6D5A6), pattern: 'fields'),
    const AreaLayer({MapKind.wood}, fill: Color(0xFFCBC28C), pattern: 'trees'),
    const AreaLayer({MapKind.residential}, fill: Color(0xFFE7D3A7)),
    const AreaLayer({MapKind.commercial}, fill: Color(0xFFE3CC9C)),
    const AreaLayer({MapKind.industrial}, fill: Color(0xFFDCC69A)),
    const AreaLayer({MapKind.institution}, fill: Color(0xFFE8D6AA)),
    const AreaLayer({MapKind.cemetery}, fill: Color(0xFFCFC294), pattern: 'stipple'),
    const AreaLayer({MapKind.park}, fill: Color(0xFFD2C98F), pattern: 'stipple'),
    const AreaLayer({MapKind.sport}, fill: Color(0xFFD8CE96)),
    const AreaLayer({MapKind.parking}, fill: Color(0xFFDFCDA2)),
    AreaLayer(const {MapKind.pedestrianArea}, fill: const Color(0xFFEEDDB6), outline: _ink.withValues(alpha: 0.5), outlineWidth: 0.6),
    const AreaLayer({MapKind.water}, fill: water, pattern: 'waves', outline: shore, outlineWidth: 1, outlineMinZoom: 12),
    LineLayer(const {MapKind.river}, color: shore, width: riverWidth.plus(1.4)),
    const LineLayer({MapKind.river}, color: water, width: riverWidth),
    const LineLayer({MapKind.stream}, color: Color(0xFF7F9886), width: streamWidth),
    const AreaLayer({MapKind.bridgeArea}, fill: Color(0xFFD9C49A), outline: _ink, outlineWidth: 0.8),
    AreaLayer(const {MapKind.building},
        fill: const Color(0xFFD2B486), pattern: 'hatch', outline: _ink.withValues(alpha: 0.75), outlineWidth: 0.7, minZoom: 14),
    const AreaLayer({MapKind.landmark},
        fill: Color(0xFFBE9663), pattern: 'hatch', outline: _ink, outlineWidth: 1.1, outlineMinZoom: 14, minZoom: 13),
    for (final (kind, width) in roadKinds)
      LineLayer({kind}, color: _ink.withValues(alpha: 0.3), width: width, level: LevelFilter.tunnels, dash: const [4, 3]),
    for (final (kind, width) in roadKinds) LineLayer({kind}, color: casing, width: width.plus(1.8)),
    LineLayer(const {MapKind.path}, color: _ink.withValues(alpha: 0.7), width: pathWidth, dash: const [3, 2.5]),
    for (final (kind, width) in roadKinds) LineLayer({kind}, color: roadFill[kind]!, width: width),
    const LineLayer({MapKind.rail}, color: _ink, width: railWidth, cap: StrokeCap.butt),
    LineLayer(const {MapKind.rail}, color: _ink, width: railWidth.plus(3), cap: StrokeCap.butt, dash: const [1, 6]),
    LineLayer(const {MapKind.path}, color: _ink.withValues(alpha: 0.7), width: pathWidth, level: LevelFilter.bridges, dash: const [3, 2.5]),
    for (final (kind, width) in roadKinds) ...[
      LineLayer({kind}, color: _ink, width: width.plus(2.6), level: LevelFilter.bridges, cap: StrokeCap.butt),
      LineLayer({kind}, color: roadFill[kind]!, width: width, level: LevelFilter.bridges),
    ],
    LineLayer(const {MapKind.rail}, color: _ink, width: railWidth, level: LevelFilter.bridges, cap: StrokeCap.butt),
  ];
  final halo = _mapPaper.withValues(alpha: 0.9);
  return MapStyle(
    id: 'western',
    background: _mapPaper,
    wobble: 0.7,
    decor: _WesternDecor(),
    layers: layers,
    labels: {
      LabelKind.street: LabelLook(
        color: _ink,
        halo: halo,
        fontFamily: 'IMFellEnglish',
        size: const ZoomCurve([(15, 10.5), (16, 11.5), (17, 12.5), (18, 13.5)]).capped(13.5),
      ),
      LabelKind.majorRoad: LabelLook(
        color: _ink,
        halo: halo,
        fontFamily: 'IMFellEnglish',
        weight: FontWeight.w600,
        size: const ZoomCurve([(13, 10.5), (15, 11.5), (17, 13), (18, 14)]).capped(14),
      ),
      LabelKind.water: LabelLook(
        color: const Color(0xFF2F5A52),
        halo: halo,
        fontFamily: 'IMFellEnglish',
        italic: true,
        size: const ZoomCurve([(13, 11.5), (16, 13.5)]).capped(14.5),
      ),
      LabelKind.town: LabelLook(
        color: _ink,
        halo: halo,
        haloWidth: 2,
        fontFamily: 'Rye',
        size: const ZoomCurve([(11, 11.5), (13, 14), (14, 15)]).capped(16),
      ),
      LabelKind.suburb: LabelLook(
        color: _ink.withValues(alpha: 0.8),
        halo: halo,
        haloWidth: 2,
        fontFamily: 'IMFellEnglish',
        letterSpacing: 1.6,
        upperCase: true,
        size: const ZoomCurve([(13, 10.5), (15, 12), (16, 13)]).capped(13),
      ),
      LabelKind.neighbourhood: LabelLook(
        color: _ink.withValues(alpha: 0.75),
        halo: halo,
        haloWidth: 2,
        fontFamily: 'IMFellEnglish',
        italic: true,
        size: const ZoomCurve([(15, 11), (17, 12.5)]).capped(12.5),
      ),
      LabelKind.area: LabelLook(
        color: const Color(0xFF4F5A2A),
        halo: halo,
        fontFamily: 'IMFellEnglish',
        italic: true,
        size: const ZoomCurve([(15, 10.5), (17, 12)]).capped(12.5),
      ),
    },
  );
}();

/// The paper texture over every tile and the fill patterns, all drawn once.
class _WesternDecor extends MapDecor {
  Future<void>? _ready;
  ui.Image? _paper;
  final _patterns = <String, ui.Image>{};
  final _shaders = <String, Shader>{};

  /// Patterns are drawn this many times finer than they're shown, to stay
  /// sharp on dense screens.
  static const _fine = 3.0;

  @override
  Future<void> prepare() => _ready ??= _make();

  Future<void> _make() async {
    const side = 512;
    final pixels = await Isolate.run(() => _paperPixels(side));
    final paper = Completer<ui.Image>();
    ui.decodeImageFromPixels(pixels, side, side, ui.PixelFormat.rgba8888, paper.complete);
    _paper = await paper.future;
    for (final (name, size, draw) in _patternArt) {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)..scale(_fine);
      draw(canvas);
      _patterns[name] = await recorder.endRecording().toImage((size.width * _fine).round(), (size.height * _fine).round());
    }
  }

  @override
  Shader? pattern(String name) {
    final image = _patterns[name];
    if (image == null) return null;
    return _shaders[name] ??= ImageShader(
      image,
      TileMode.repeated,
      TileMode.repeated,
      Matrix4.diagonal3Values(1 / _fine, 1 / _fine, 1).storage,
    );
  }

  /// The paper's grain and stains, darkening what's under it. The texture
  /// is two tiles wide, so neighbouring tiles take different halves.
  @override
  void paintOver(Canvas canvas, int z, int tx, int ty) {
    final paper = _paper;
    if (paper == null) return;
    final shift = Matrix4.translationValues(-(tx % 2) * tileSize, -(ty % 2) * tileSize, 0);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, tileSize, tileSize),
      Paint()
        ..shader = ImageShader(paper, TileMode.repeated, TileMode.repeated, shift.storage)
        ..blendMode = BlendMode.multiply,
    );
  }
}

/// Fill patterns: name, size (dividing a tile, so they meet at tile edges)
/// and drawing.
final _patternArt = <(String, Size, void Function(Canvas))>[
  (
    'hatch',
    const Size(8, 8),
    (c) {
      final p = Paint()
        ..color = _ink.withValues(alpha: 0.28)
        ..strokeWidth = 0.7;
      c
        ..drawLine(const Offset(-1, 9), const Offset(9, -1), p)
        ..drawLine(const Offset(-1, 1), const Offset(1, -1), p)
        ..drawLine(const Offset(7, 9), const Offset(9, 7), p);
    },
  ),
  (
    'waves',
    const Size(32, 16),
    (c) {
      final p = Paint()
        ..color = const Color(0xFF2F5A52).withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8;
      for (final (y, shift) in [(5.0, 0.0), (13.0, 8.0)]) {
        final path = Path()..moveTo(shift, y);
        for (var x = shift; x <= shift + 16; x += 1) {
          path.lineTo(x, y + 1.2 * math.sin((x - shift) / 16 * 2 * math.pi));
        }
        c.drawPath(path, p);
      }
    },
  ),
  (
    'trees',
    const Size(16, 16),
    (c) {
      final crown = Paint()
        ..color = const Color(0xFF55602F).withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7;
      final trunk = Paint()
        ..color = _ink.withValues(alpha: 0.45)
        ..strokeWidth = 0.7;
      for (final o in const [Offset(4, 4), Offset(12, 12)]) {
        c
          ..drawCircle(o, 2.2, crown)
          ..drawLine(o + const Offset(0, 2.2), o + const Offset(0, 3.6), trunk);
      }
    },
  ),
  (
    'fields',
    const Size(16, 8),
    (c) => c.drawLine(
          const Offset(2, 4),
          const Offset(10, 4),
          Paint()
            ..color = _ink.withValues(alpha: 0.16)
            ..strokeWidth = 0.7,
        ),
  ),
  (
    'stipple',
    const Size(16, 16),
    (c) {
      final p = Paint()..color = const Color(0xFF55602F).withValues(alpha: 0.4);
      for (final o in const [Offset(3, 4), Offset(11, 2), Offset(7, 10), Offset(14, 13), Offset(2, 14)]) {
        c.drawCircle(o, 0.6, p);
      }
    },
  ),
];

/// A [side] x [side] parchment texture that repeats seamlessly: white where
/// the paper is clean, warm browns where it's stained or grainy (it's
/// multiplied over the map).
Uint8List _paperPixels(int side) {
  final out = Uint8List(side * side * 4);
  // Value noise on a grid of [cells] across, wrapping around.
  double noise(double x, double y, int cells, int seed) {
    final gx = x / side * cells, gy = y / side * cells;
    final ix = gx.floor(), iy = gy.floor();
    final fx = gx - ix, fy = gy - iy;
    final sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy);
    double at(int x, int y) {
      var h = ((x % cells) * 73856093) ^ ((y % cells) * 19349663) ^ (seed * 83492791);
      h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
      return (h & 0xffff) / 65535;
    }

    final top = at(ix, iy) + (at(ix + 1, iy) - at(ix, iy)) * sx;
    final bottom = at(ix, iy + 1) + (at(ix + 1, iy + 1) - at(ix, iy + 1)) * sx;
    return top + (bottom - top) * sy;
  }

  final rnd = math.Random(7);
  for (var y = 0; y < side; y++) {
    for (var x = 0; x < side; x++) {
      final stain = noise(x.toDouble(), y.toDouble(), 4, 1);
      final mottle = noise(x.toDouble(), y.toDouble(), 16, 2);
      final grain = rnd.nextDouble();
      // How dark, 0 to about 0.2.
      final d = 0.11 * math.pow(stain, 2.2) + 0.05 * mottle + 0.035 * grain;
      final i = (y * side + x) * 4;
      out[i] = (255 * (1 - d * 0.55)).round();
      out[i + 1] = (255 * (1 - d * 0.8)).round();
      out[i + 2] = (255 * (1 - d * 1.15)).round();
      out[i + 3] = 255;
    }
  }
  return out;
}

// ---------------------------------------------------------------------------
// Markers.

/// A covered wagon: the canvas in the line's colour with its number,
/// facing the way it goes. Its wheels and horse are [_TrotPainter]'s.
class _WagonPainter extends CustomPainter {
  _WagonPainter(this.lineRef, {required this.facingRight});

  final String lineRef;
  final bool facingRight;

  /// The size it's drawn at, scaled to the size it's shown at.
  static const design = Size(80, 38);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / design.width, size.height / design.height);
    final w = design.width, h = design.height;
    final line = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeJoin = StrokeJoin.round;

    // Drawn facing left; mirrored to face right.
    canvas.save();
    if (facingRight) {
      canvas
        ..translate(w, 0)
        ..scale(-1, 1);
    }
    // Shadow on the ground.
    canvas.drawOval(Rect.fromLTRB(3, h - 4, w - 1, h), Paint()..color = _ink.withValues(alpha: 0.22));

    // Shaft from the wagon to the horse.
    canvas.drawLine(Offset(34, h - 13), Offset(25, h - 17), line);

    // Cover, bed and wheels.
    const r = 6.2;
    final bedTop = h - r - 10, bedBottom = h - r - 2;
    final cover = Path()
      ..moveTo(34, bedTop)
      ..cubicTo(31, bedTop - 10, 34, 2, 43, 2)
      ..lineTo(w - 11, 2)
      ..cubicTo(w - 2, 2, w + 1, bedTop - 10, w - 2, bedTop)
      ..close();
    canvas
      ..drawPath(cover, Paint()..color = LineColors.of(lineRef))
      ..drawPath(cover, line);
    final rib = Paint()
      ..color = _ink.withValues(alpha: 0.55)
      ..strokeWidth = 0.9;
    canvas
      ..drawLine(Offset(40, 3.5), Offset(38, bedTop), rib)
      ..drawLine(Offset(w - 7, 3.5), Offset(w - 5, bedTop), rib);
    final bed = Rect.fromLTRB(33, bedTop, w - 1, bedBottom);
    canvas
      ..drawRect(bed, Paint()..color = _wood)
      ..drawRect(bed, line);
    // The wheels and the horse are [_TrotPainter]'s.
    canvas.restore();

    // The line number on the canvas, never mirrored.
    final centre = facingRight ? w - (33 + w - 1) / 2 : (33 + w - 1) / 2;
    final text = TextPainter(
      text: TextSpan(
        text: lineRef,
        style: TextStyle(fontFamily: 'Rye', fontSize: 13, color: LineColors.onColor(lineRef), height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final scale = math.min(1.0, 34 / text.width);
    canvas
      ..save()
      ..translate(centre, (2 + bedTop) / 2)
      ..scale(scale);
    text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
    canvas
      ..restore()
      ..restore();
  }

  /// A wheel turned [turn] radians.
  static void _wheel(Canvas canvas, Offset c, double r, double turn) {
    final rim = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas
      ..drawCircle(c, r, Paint()..color = _paper.withValues(alpha: 0.85))
      ..drawCircle(c, r, rim);
    final spoke = Paint()
      ..color = _ink
      ..strokeWidth = 0.9;
    for (var k = 0; k < 6; k++) {
      final a = turn + k * math.pi / 3;
      canvas.drawLine(c, c + Offset(math.cos(a), math.sin(a)) * r, spoke);
    }
    canvas.drawCircle(c, 1.4, Paint()..color = _ink);
  }

  @override
  bool shouldRepaint(_WagonPainter old) => old.lineRef != lineRef || old.facingRight != facingRight;
}

/// A wagon's wheels turning and its horse trotting.
class _TrotPainter extends PartsPainter {
  _TrotPainter(super.time, {required super.facingRight, required super.phase}) : super(design: _WagonPainter.design);

  @override
  void paintParts(Canvas canvas, double t) {
    final h = design.height;
    const r = 6.2;
    // Rolling forwards: anticlockwise, facing left.
    for (final cx in [43.0, design.width - 9]) {
      _WagonPainter._wheel(canvas, Offset(cx, h - r - 1.5), r, -t * 1.6);
    }
    // The horse in front, hooves on the ground between strides.
    const horseHeight = 27.0;
    final stride = 1.3 * math.sin(t * 5).abs();
    glyphs.horse.paint(canvas, Offset(0, h - horseHeight - 2 - stride), horseHeight, fill: _paper, line: _ink);
  }
}

/// The wind pump in Plaza Mayor, 100 units square: a braced wooden tower
/// with a tail vane, piping water to a trough. Its wheel is
/// [_WindWheelPainter]'s.
class _PumpPainter extends CustomPainter {
  const _PumpPainter();

  /// Where the wheel turns, and how big it is.
  static const hub = Offset(50, 26);
  static const radius = 22.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 100, size.height / 100)
      ..drawOval(Rect.fromCenter(center: const Offset(56, 94), width: 76, height: 7), Paint()..color = _ink.withValues(alpha: 0.18));
    final line = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // The tail: a boom out the back and a vane on it.
    canvas
      ..drawLine(hub, const Offset(80, 22), line)
      ..drawPath(Path()..addPolygon(const [Offset(74, 14), Offset(93, 10), Offset(93, 32), Offset(74, 28)], true), Paint()..color = _rust)
      ..drawPath(Path()..addPolygon(const [Offset(74, 14), Offset(93, 10), Offset(93, 32), Offset(74, 28)], true), line);
    // The tower: two legs, braced.
    double left(double y) => 36 + (y - 94) / (36 - 94) * 10;
    double right(double y) => 100 - left(y);
    // Pale between the beams, so whatever's behind doesn't fill them in.
    canvas
      ..drawPath(
        Path()..addPolygon(const [Offset(36, 94), Offset(46, 36), Offset(54, 36), Offset(64, 94)], true),
        Paint()..color = _paper.withValues(alpha: 0.7),
      )
      ..drawLine(const Offset(36, 94), const Offset(46, 36), line..strokeWidth = 2.2)
      ..drawLine(const Offset(64, 94), const Offset(54, 36), line);
    line.strokeWidth = 1.1;
    const bars = [92.0, 76.0, 61.0, 48.0, 38.0];
    for (var i = 0; i < bars.length; i++) {
      final y = bars[i];
      canvas.drawLine(Offset(left(y), y), Offset(right(y), y), line);
      if (i > 0) {
        final below = bars[i - 1];
        canvas
          ..drawLine(Offset(left(below), below), Offset(right(y), y), line)
          ..drawLine(Offset(right(below), below), Offset(left(y), y), line);
      }
    }
    // The platform, the pump rod and the pipe to the trough.
    canvas
      ..drawRect(const Rect.fromLTRB(41, 33, 59, 37), Paint()..color = _wood)
      ..drawRect(const Rect.fromLTRB(41, 33, 59, 37), line..strokeWidth = 1.2)
      ..drawLine(const Offset(50, 37), const Offset(50, 90), line)
      ..drawLine(const Offset(50, 89), const Offset(70, 89), line..strokeWidth = 1.8);
    // The trough, brimming.
    const trough = Rect.fromLTRB(68, 84, 93, 95);
    canvas
      ..drawRect(trough, Paint()..color = _wood)
      ..drawLine(const Offset(70, 86.5), const Offset(91, 86.5), Paint()
        ..color = const Color(0xFF5B8FA8)
        ..strokeWidth = 2.4)
      ..drawRect(trough, line..strokeWidth = 1.4)
      ..restore();
  }

  @override
  bool shouldRepaint(_PumpPainter old) => false;
}

/// The wind pump's wheel ([_PumpPainter]) turning, faster in the gusts.
class _WindWheelPainter extends PartsPainter {
  _WindWheelPainter(super.time) : super(design: const Size.square(100));

  @override
  void paintParts(Canvas canvas, double t) {
    const hub = _PumpPainter.hub, r = _PumpPainter.radius, inner = 7.0;
    final turn = 1.1 * t + 1.2 * math.sin(t * 0.4);
    final line = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..strokeJoin = StrokeJoin.round;
    final blade = Paint()..color = _paper;
    const blades = 12;
    for (var i = 0; i < blades; i++) {
      final a = turn + i * 2 * math.pi / blades;
      Offset at(double angle, double radius) => hub + Offset(math.cos(angle), math.sin(angle)) * radius;
      final path = Path()
        ..addPolygon([at(a - 0.08, inner), at(a - 0.15, r), at(a + 0.15, r), at(a + 0.08, inner)], true);
      canvas
        ..drawPath(path, blade)
        ..drawPath(path, line);
    }
    canvas
      ..drawCircle(hub, r, line..strokeWidth = 1.3)
      ..drawCircle(hub, inner, line)
      ..drawCircle(hub, 2.6, Paint()..color = _ink);
  }
}

/// A ring with a dot, in ink, or filled with the line's colour when selected.
class _StopPainter extends CustomPainter {
  _StopPainter({required this.color, required this.selected});

  final Color? color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 1;
    canvas
      ..drawCircle(c, r + 1, Paint()..color = _paper.withValues(alpha: 0.7))
      ..drawCircle(c, r, Paint()..color = selected ? (color ?? _rust) : _paper)
      ..drawCircle(
        c,
        r,
        Paint()
          ..color = color ?? _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      )
      ..drawCircle(c, r * 0.32, Paint()..color = selected ? _paper : (color ?? _ink));
  }

  @override
  bool shouldRepaint(_StopPainter old) => old.color != color || old.selected != selected;
}

/// A [glyph] filled with [fill], centred.
class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.glyph, {required this.fill});

  final Glyph glyph;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height * 0.9;
    final w = glyph.width * h / glyph.height;
    canvas.drawCircle(size.center(Offset.zero), size.shortestSide * 0.42, Paint()..color = fill.withValues(alpha: 0.25));
    glyph.paint(canvas, Offset((size.width - w) / 2, (size.height - h) / 2), h, fill: fill, line: _ink);
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.fill != fill;
}

/// A compass rose: north in red ink, marked N.
class _CompassPainter extends CustomPainter {
  _CompassPainter({required this.locked});

  final bool locked;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final ink = Paint()..color = _ink;
    final red = Paint()..color = const Color(0xFF9E2F1F);
    canvas.drawCircle(
      c,
      r * 0.62,
      Paint()
        ..color = _ink.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
    // Four long points and four short ones; each point is two halves, one
    // dark and one light, like an engraving.
    for (var k = 0; k < 8; k++) {
      final a = k * math.pi / 4 - math.pi / 2;
      final long = k.isEven;
      final tip = c + Offset(math.cos(a), math.sin(a)) * (long ? r * 0.92 : r * 0.55);
      final side = (long ? r * 0.17 : r * 0.12);
      final left = c + Offset(math.cos(a - math.pi / 2), math.sin(a - math.pi / 2)) * side;
      final right = c + Offset(math.cos(a + math.pi / 2), math.sin(a + math.pi / 2)) * side;
      canvas
        ..drawPath(Path()..addPolygon([c, left, tip], true), k == 0 ? red : ink)
        ..drawPath(Path()..addPolygon([c, right, tip], true), Paint()..color = k == 0 ? const Color(0xFFD98C7A) : _paper)
        ..drawPath(
          Path()..addPolygon([left, tip, right], false),
          Paint()
            ..color = k == 0 ? red.color : _ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.6,
        );
    }
    canvas.drawCircle(c, r * 0.08, ink);
  }

  @override
  bool shouldRepaint(_CompassPainter old) => old.locked != locked;
}
