import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../l10n/app_localizations.dart';
import '../map/city_map.dart';
import '../map/map_style.dart';
import '../widgets/line_badge.dart';
import 'ambient.dart';
import 'app_look.dart';
import 'kit.dart';
import 'pixel_decor.dart';

const _navy = Color(0xFF1B1F3B);
const _white = Color(0xFFF4F4F4);
const _yellow = Color(0xFFFFCC33);
const _red = Color(0xFFFF3B5C);

/// The city as a retro game's world map, in big pixels: buses are little
/// pixel buses, the user a heart. Always dark, like a game's menus.
class PixelLook extends AppLook {
  const PixelLook();

  @override
  String get id => 'pixel';

  @override
  String title(AppLocalizations t) => t.lookPixel;

  @override
  String subtitle(AppLocalizations t) => t.lookPixelSub;

  @override
  Brightness? get brightness => Brightness.dark;

  @override
  ThemeData theme(Brightness brightness) => withLook(_theme);

  @override
  MapStyle mapStyle(Brightness brightness) => _mapStyle;

  @override
  String? get numberFont => 'PressStart2P';

  static const _cell = 3.0;

  @override
  Size busSize({required bool heading}) => Size(_bus.width * _cell, _bus.height * _cell);

  @override
  bool get animated => true;

  /// The engine idling: the body bobbing a cell on its wheels now and then.
  @override
  Widget bus(BuildContext context, String lineRef, double? bearing) {
    final heading = screenHeading(bearing ?? 90, MapCamera.of(context).rotationRad);
    final right = math.sin(heading) >= 0;
    final phase = Ambient.phase(lineRef);
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: _BusPainter(lineRef, facingRight: right, wheels: true)),
        AmbientMotion(
          // Four steps of a fifth of a second, one of them up.
          transform: (t) => Matrix4.translationValues(0, ((t + phase) * 5).floor() % 4 == 2 ? -_cell : 0, 0),
          child: CustomPaint(painter: _BusPainter(lineRef, facingRight: right, wheels: false)),
        ),
      ],
    );
  }

  @override
  Widget stop(BuildContext context, {Color? color, required bool selected, required double size}) => CustomPaint(
        size: Size.square(size),
        painter: _SpritePainter(_ring, {
          'K': color ?? _navy,
          'F': selected ? (color ?? _yellow) : _white,
          'C': selected ? _white : (color ?? _navy),
        }),
      );

  /// A heart, beating.
  @override
  Widget user(BuildContext context, {required bool manual}) => AmbientMotion(
        transform: (t) {
          // Lub-dub, then a rest, in steps.
          final k = switch ((t * 6).floor() % 9) { 1 => 1.15, 3 => 1.1, _ => 1.0 };
          return Matrix4.diagonal3Values(k, k, 1);
        },
        child: CustomPaint(
          size: Size(_heart.width * _cell, _heart.height * _cell),
          painter: _SpritePainter(_heart, {'K': _navy, 'R': manual ? _yellow : _red, 'w': _white}),
        ),
      );

  /// A treasure chest that rattles, springs open and shows off a coin.
  @override
  Widget? plazaMayor(BuildContext context) => const AmbientPaint(_ChestPainter.new);

  /// Clouds drifting over the world map.
  @override
  Widget? mapOverlay(BuildContext context) => const AmbientPaint(_CloudsPainter.new);

  @override
  Widget compass(BuildContext context, {required double rotation, required bool locked}) => Transform.rotate(
        angle: rotation,
        child: CustomPaint(
          size: const Size.square(26),
          painter: _SpritePainter(_arrow, {'K': _navy, 'R': locked ? const Color(0xFF29ADFF) : _red, 'W': _white}),
        ),
      );
}

// ---------------------------------------------------------------------------
// App theme.

final ThemeData _theme = () {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: _yellow,
    onPrimary: Color(0xFF2B2000),
    primaryContainer: Color(0xFF5A4800),
    onPrimaryContainer: Color(0xFFFFE9A3),
    secondary: Color(0xFF29ADFF),
    onSecondary: Color(0xFF00243A),
    secondaryContainer: Color(0xFF0B4A73),
    onSecondaryContainer: Color(0xFFC6E9FF),
    tertiary: Color(0xFFFF77A8),
    onTertiary: Color(0xFF3A0018),
    tertiaryContainer: Color(0xFF6A1E40),
    onTertiaryContainer: Color(0xFFFFD6E6),
    error: Color(0xFFFF4D4D),
    onError: Color(0xFF330000),
    errorContainer: Color(0xFF6A1010),
    onErrorContainer: Color(0xFFFFD6D6),
    surface: _navy,
    onSurface: _white,
    onSurfaceVariant: Color(0xFFB8BDE0),
    surfaceContainerLowest: Color(0xFF12152B),
    surfaceContainerLow: Color(0xFF20254A),
    surfaceContainer: Color(0xFF252B55),
    surfaceContainerHigh: Color(0xFF2C3361),
    surfaceContainerHighest: Color(0xFF343C70),
    outline: Color(0xFF6B73B0),
    outlineVariant: Color(0xFF3A4280),
    inverseSurface: _white,
    onInverseSurface: _navy,
    inversePrimary: Color(0xFF8A6A00),
    surfaceTint: _yellow,
  );
  return lookThemeData(
    scheme: scheme,
    font: 'VT323',
    // Square boxes with a white frame, like a game's dialogs.
    shape: const RoundedRectangleBorder(side: BorderSide(color: _white, width: 2)),
    text: lookTextTheme(
      brightness: Brightness.dark,
      body: 'VT323',
      title: 'PressStart2P',
      color: _white,
      bodyScale: 1.3,
      // VT323 brings plenty of space of its own.
      bodyHeight: 1.05,
      titleScale: 0.62,
    ),
  );
}();

// ---------------------------------------------------------------------------
// Map.

const _block = 4.0;

const _mainRoads = {MapKind.tertiary, MapKind.secondary, MapKind.primary, MapKind.trunk, MapKind.motorway};

final MapStyle _mapStyle = () {
  const casing = Color(0xFF6B4F3A);
  const roadFill = {
    MapKind.service: Color(0xFFF4E7BE),
    MapKind.pedestrian: Color(0xFFF0E6C8),
    MapKind.street: Color(0xFFF4E7BE),
    MapKind.tertiary: Color(0xFFF7E39A),
    MapKind.secondary: Color(0xFFF7D774),
    MapKind.primary: Color(0xFFF2A541),
    MapKind.trunk: Color(0xFFF2A541),
    MapKind.motorway: Color(0xFFF2A541),
  };
  const water = Color(0xFF3C7FD9), shore = Color(0xFF1D3E73);
  final layers = <MapLayer>[
    const AreaLayer({MapKind.farmland}, fill: Color(0xFFB5CF6B), pattern: 'rows'),
    const AreaLayer({MapKind.wood}, fill: Color(0xFF2F7A3E), pattern: 'trees'),
    // The town on grass, its streets sand, like a game's world map.
    const AreaLayer({MapKind.residential}, fill: Color(0xFF7CC25A)),
    const AreaLayer({MapKind.commercial}, fill: Color(0xFF86C766)),
    const AreaLayer({MapKind.industrial}, fill: Color(0xFFA6B394)),
    const AreaLayer({MapKind.institution}, fill: Color(0xFF8ACB66)),
    const AreaLayer({MapKind.cemetery}, fill: Color(0xFF6FA85C), pattern: 'graves'),
    const AreaLayer({MapKind.park}, fill: Color(0xFF5FB848), pattern: 'park'),
    const AreaLayer({MapKind.sport}, fill: Color(0xFF93D66B)),
    const AreaLayer({MapKind.parking}, fill: Color(0xFFC9C0AE)),
    const AreaLayer({MapKind.pedestrianArea}, fill: Color(0xFFEADCB4)),
    const AreaLayer({MapKind.water}, fill: water, pattern: 'waves', outline: shore, outlineWidth: _block, outlineMinZoom: 0),
    LineLayer(const {MapKind.river}, color: shore, width: riverWidth.plus(2 * _block)),
    const LineLayer({MapKind.river}, color: water, width: riverWidth),
    const LineLayer({MapKind.stream}, color: water, width: streamWidth),
    const AreaLayer({MapKind.bridgeArea}, fill: Color(0xFFC9B48E)),
    // Houses only once they're a few blocks big.
    const AreaLayer({MapKind.building},
        fill: Color(0xFFD0553F), pattern: 'roof', outline: Color(0xFF3B2027), outlineWidth: _block, outlineMinZoom: 17, minZoom: 16),
    const AreaLayer({MapKind.landmark},
        fill: Color(0xFF5B6EE1), pattern: 'roofBlue', outline: Color(0xFF1B1F3B), outlineWidth: _block, outlineMinZoom: 16, minZoom: 15),
    for (final (kind, width) in roadKinds)
      LineLayer({kind}, color: casing.withValues(alpha: 0.5), width: width, level: LevelFilter.tunnels, dash: const [_block, _block]),
    // Edges on the main roads only, once they're wide enough.
    for (final (kind, width) in roadKinds)
      if (_mainRoads.contains(kind)) LineLayer({kind}, color: casing, width: width.plus(2 * _block).from(15), cap: StrokeCap.square),
    LineLayer(const {MapKind.path}, color: const Color(0xFFA88A5E), width: pathWidth.from(17), dash: const [_block, _block]),
    for (final (kind, width) in roadKinds) LineLayer({kind}, color: roadFill[kind]!, width: width, cap: StrokeCap.square),
    LineLayer(const {MapKind.rail}, color: casing, width: railWidth.plus(1.5 * _block), dash: const [_block, _block], cap: StrokeCap.butt),
    const LineLayer({MapKind.rail}, color: Color(0xFF8A8FA3), width: railWidth, cap: StrokeCap.butt),
    for (final (kind, width) in roadKinds) ...[
      LineLayer({kind}, color: const Color(0xFF3B2027), width: width.plus(2 * _block), level: LevelFilter.bridges, cap: StrokeCap.butt),
      LineLayer({kind}, color: roadFill[kind]!, width: width, level: LevelFilter.bridges, cap: StrokeCap.butt),
    ],
  ];
  const halo = _navy;
  return MapStyle(
    id: 'pixel',
    background: const Color(0xFF64B348),
    pixel: _block,
    decor: PixelDecor(block: _block, patterns: _patterns, ground: 'grass'),
    layers: layers,
    labels: {
      LabelKind.street: LabelLook(
        color: _white,
        halo: halo,
        haloWidth: 1.8,
        fontFamily: 'VT323',
        size: const ZoomCurve([(15, 14), (16, 15), (17, 16), (18, 17)]).capped(17),
      ),
      LabelKind.majorRoad: LabelLook(
        color: _white,
        halo: halo,
        haloWidth: 1.8,
        fontFamily: 'VT323',
        size: const ZoomCurve([(13, 14), (15, 15), (17, 16.5), (18, 18)]).capped(18),
      ),
      LabelKind.water: LabelLook(
        color: const Color(0xFFE3F4FF),
        halo: halo,
        haloWidth: 1.8,
        fontFamily: 'VT323',
        size: const ZoomCurve([(13, 15), (16, 17)]).capped(17),
      ),
      // Press Start 2P is drawn on an 8-pixel grid.
      LabelKind.town: LabelLook(
        color: _yellow,
        halo: halo,
        haloWidth: 2.2,
        fontFamily: 'PressStart2P',
        size: const ZoomCurve([(11, 8), (13, 10), (14, 11)]).capped(11),
      ),
      LabelKind.suburb: LabelLook(
        color: _white,
        halo: halo,
        haloWidth: 2,
        fontFamily: 'PressStart2P',
        letterSpacing: 1,
        upperCase: true,
        size: const ZoomCurve([(13, 7), (15, 8), (16, 9)]).capped(9),
      ),
      LabelKind.neighbourhood: LabelLook(
        color: const Color(0xFFFFF1C2),
        halo: halo,
        haloWidth: 1.8,
        fontFamily: 'VT323',
        size: const ZoomCurve([(15, 15), (17, 17)]).capped(17),
      ),
      LabelKind.area: LabelLook(
        color: const Color(0xFFE6FFD6),
        halo: halo,
        haloWidth: 1.8,
        fontFamily: 'VT323',
        size: const ZoomCurve([(15, 14), (17, 16)]).capped(16),
      ),
    },
  );
}();

final _patterns = <String, (Sprite, Map<String, Color>)>{
  'grass': (
    const Sprite([
      '........',
      '.k......',
      '........',
      '....k.k.',
      '........',
      '........',
      '..k.....',
      '......k.',
    ]),
    {'k': const Color(0xFF4F9A3A)},
  ),
  'park': (
    const Sprite([
      '................',
      '..gg............',
      '.gGGg.......k...',
      '.GGGG...........',
      '..tt............',
      '..........k.....',
      '................',
      '.....k..........',
      '................',
      '..........gg....',
      '.........gGGg...',
      '..k......GGGG...',
      '..........tt....',
      '................',
      '......k.........',
      '................',
    ]),
    {'g': const Color(0xFF4CA35A), 'G': const Color(0xFF2B7A3B), 't': const Color(0xFF6B4226), 'k': const Color(0xFF55A83C)},
  ),
  'trees': (
    const Sprite([
      '.gg.....',
      'gGGg....',
      'GGGG....',
      '.tt.....',
      '.....gg.',
      '....gGGg',
      '....GGGG',
      '.....tt.',
    ]),
    {'g': const Color(0xFF4CA35A), 'G': const Color(0xFF1E5A2E), 't': const Color(0xFF6B4226)},
  ),
  'waves': (
    const Sprite([
      '........',
      '.ww.....',
      'w..w....',
      '........',
      '........',
      '.....ww.',
      '....w..w',
      '........',
    ]),
    {'w': const Color(0xFFA6D4FF)},
  ),
  'rows': (const Sprite(['kkkkkkkk', '........']), {'k': const Color(0xFF93AD4E)}),
  'roof': (const Sprite(['rrrr', '....']), {'r': const Color(0xFFA8402E)}),
  'roofBlue': (const Sprite(['rrrr', '....']), {'r': const Color(0xFF4352B8)}),
  'graves': (
    const Sprite([
      '........',
      '..g.....',
      '.ggg....',
      '..g.....',
      '......g.',
      '.....ggg',
      '......g.',
      '........',
    ]),
    {'g': const Color(0xFFDADADA)},
  ),
};

// ---------------------------------------------------------------------------
// Markers.

/// A bus seen from the side, facing left: line colour [L], its darker
/// shade [D], outline [K], windows [W] and [w], lights [Y] and [R], tyres
/// [T] and hubs [H].
const _bus = Sprite([
  '..KKKKKKKKKKKKKKKKK.',
  '.KLLLLLLLLLLLLLLLLLK',
  'KWWKWWWKWWWKWWWKWWLK',
  'KwWKwWWKwWWKwWWKwWLK',
  'KLLLLLLLLLLLLLLLLLLK',
  'KYLLLLLLLLLLLLLLLLLK',
  'KLLLLLLLLLLLLLLLLLRK',
  'KDDDDDDDDDDDDDDDDDDK',
  '.KKTTTKKKKKKKKTTTKK.',
  '...THT........THT...',
  '....T..........T....',
]);

const _ring = Sprite([
  '..KKK..',
  '.KFFFK.',
  'KFFFFFK',
  'KFFCFFK',
  'KFFFFFK',
  '.KFFFK.',
  '..KKK..',
]);

const _heart = Sprite([
  '.KK...KK.',
  'KRRK.KRRK',
  'KRwRKRRRK',
  'KRRRRRRRK',
  '.KRRRRRK.',
  '..KRRRK..',
  '...KRK...',
  '....K....',
]);

const _arrow = Sprite([
  '.....K.....',
  '....KRK....',
  '...KRRRK...',
  '..KRRRRRK..',
  '.KKKRRRKKK.',
  '...KRRRK...',
  '...KWWWK...',
  '...KWWWK...',
  '...KWWWK...',
  '...KWWWK...',
  '...KKKKK...',
]);

/// A treasure chest, shut: outline [K], wood [W] shaded [w], gold bands
/// [G] and a lock with a keyhole [g].
const _chest = Sprite([
  '..KKKKKKKKKKKK..',
  '.KWWWWWWWWWWWWK.',
  'KWGWWWWWWWWWWGWK',
  'KwGwwwwwwwwwwGwK',
  'KKKKKKKGGKKKKKKK',
  'KWGWWWKGGKWWWGWK',
  'KWGWWWKgGKWWWGWK',
  'KwGwwwwKKwwwwGwK',
  'KWGWWWWWWWWWWGWK',
  'KwGwwwwwwwwwwGwK',
  'KGGGGGGGGGGGGGGK',
  '.KKKKKKKKKKKKKK.',
]);

/// The chest open, two rows taller: its lid tipped back, gold heaped
/// inside [D, G, Y].
const _chestOpen = Sprite([
  '...KKKKKKKKKK...',
  '..KwwwwwwwwwwK..',
  '.KwwwwwwwwwwwwK.',
  'KKKKKKKKKKKKKKKK',
  'KDDDDDDDDDDDDDDK',
  'KDGYGDDGYGDDGGDK',
  'KKKKKKKGGKKKKKKK',
  'KWGWWWKGGKWWWGWK',
  'KWGWWWKgGKWWWGWK',
  'KwGwwwwKKwwwwGwK',
  'KWGWWWWWWWWWWGWK',
  'KwGwwwwwwwwwwGwK',
  'KGGGGGGGGGGGGGGK',
  '.KKKKKKKKKKKKKK.',
]);

/// A coin spinning: face on, turning, edge on.
const _coins = [
  Sprite(['.KKK.', 'KYGGK', 'KGGgK', 'KGggK', '.KKK.']),
  Sprite(['.K.', 'KGK', 'KGK', 'KgK', '.K.']),
  Sprite(['K', 'G', 'G', 'g', 'K']),
  Sprite(['.K.', 'KGK', 'KGK', 'KgK', '.K.']),
];

const _sparkle = Sprite(['.Y.', 'YWY', '.Y.']);

/// The treasure chest in Plaza Mayor, 100 units square. Every 8 seconds:
/// it rattles, springs open, a coin pops out and hangs spinning among
/// sparkles, then drops back in and the lid shuts. A whole cell at a time.
class _ChestPainter extends PartsPainter {
  _ChestPainter(super.time) : super(design: const Size.square(100));

  static const _cell = 4.4;

  /// Where the chest's top-left cell is.
  static const _origin = Offset(50 - 8 * _cell, 41);

  static const _palette = {
    'K': _navy,
    'W': Color(0xFFC0703A),
    'w': Color(0xFF8A4A22),
    'G': _yellow,
    'g': Color(0xFFC98A1A),
    'D': Color(0xFF3A2416),
    'Y': Color(0xFFFFF3B0),
  };

  static const _sparkles = [(-3.0, -8.0), (16.0, -5.0), (1.0, -12.0), (13.0, -11.0)];

  @override
  void paintParts(Canvas canvas, double t) {
    Offset at(double col, double row) => _origin + Offset(col * _cell, row * _cell);
    canvas.drawRect(Rect.fromPoints(at(1, 12), at(15, 13)), Paint()..color = const Color(0x401B1F3B));
    final into = t % 8;
    final open = into >= 4 && into < 7;
    if (!open) {
      // Rattling, side to side, before it opens.
      final shake = into >= 3 && into < 3.6 ? ((into * 10).floor().isEven ? -0.5 : 0.5) : 0.0;
      _chest.paint(canvas, at(shake, 0), _cell, _palette);
      return;
    }
    // Light streaming up out of it from behind the lid, fading in steps.
    for (final col in const [3.0, 7.0, 11.0]) {
      for (var k = 0; k < 3; k++) {
        canvas.drawRect(
          Rect.fromPoints(at(col, -1.0 - 3 * k), at(col + 2, 2.0 - 3 * k)),
          Paint()..color = _yellow.withValues(alpha: 0.42 - 0.12 * k),
        );
      }
    }
    _chestOpen.paint(canvas, at(0, -2), _cell, _palette);
    // The coin: up out of the chest, hanging there bobbing, back down.
    final since = into - 4;
    final double row;
    if (since < 0.4) {
      row = 3 - (since / 0.4 * 11).floor().toDouble();
    } else if (since > 2.6) {
      row = -8 + ((since - 2.6) / 0.4 * 11).floor().toDouble();
    } else {
      row = -8 - ((since * 3).floor() % 2).toDouble();
    }
    final coin = _coins[(since / 0.12).floor() % _coins.length];
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(0, 0, 100, at(0, 3).dy));
    coin.paint(canvas, at(8 - coin.width / 2, row), _cell, _palette);
    canvas.restore();
    // Sparkles blinking round it while it hangs there.
    if (since > 0.4 && since < 2.6) {
      for (final (i, (col, r)) in _sparkles.indexed) {
        if (((since * 4).floor() + i) % 3 == 0) continue;
        _sparkle.paint(canvas, at(col, r), _cell, const {'Y': _yellow, 'W': _white});
      }
    }
  }
}

const _cloud = Sprite([
  '.....WWWW.......',
  '...WWWWWWWW.WW..',
  '.WWWWWWWWWWWWWW.',
  'WWWWWWWWWWWWWWWW',
  '.WWWWWWWWWWWWW..',
]);

/// A few pixel clouds drifting across the screen, moving a whole cell at a
/// time.
class _CloudsPainter extends CustomPainter {
  _CloudsPainter(this.time) : super(repaint: time);

  final ValueListenable<double> time;

  static const _block = 4.0;

  // Each cloud: where it starts across and down (fractions of the screen)
  // and its speed in pixels a second.
  static const _clouds = [(0.1, 0.18, 6.0), (0.6, 0.5, 4.5), (0.3, 0.8, 7.5)];

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final width = _cloud.width * _block;
    for (final (x0, y0, speed) in _clouds) {
      final span = size.width + width;
      final x = (x0 * span + t * speed) % span - width;
      final at = Offset((x / _block).floorToDouble() * _block, (size.height * y0 / _block).floorToDouble() * _block);
      _cloud.paint(canvas, at + const Offset(0, _block), _block, const {'W': Color(0x2A1B1F3B)});
      _cloud.paint(canvas, at, _block, const {'W': Color(0x55F4F4F4)});
    }
  }

  @override
  bool shouldRepaint(_CloudsPainter old) => old.time != time;
}

/// [sprite] scaled to fit, centred.
class _SpritePainter extends CustomPainter {
  _SpritePainter(this.sprite, this.palette);

  final Sprite sprite;
  final Map<String, Color> palette;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = math.min(size.width / sprite.width, size.height / sprite.height);
    final offset = Offset((size.width - sprite.width * cell) / 2, (size.height - sprite.height * cell) / 2);
    sprite.paint(canvas, offset, cell, palette);
  }

  @override
  bool shouldRepaint(_SpritePainter old) => old.sprite != sprite || !_sameColors(old.palette, palette);

  static bool _sameColors(Map<String, Color> a, Map<String, Color> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);
}

/// The pixel bus in the line's colour with its number, facing the way it
/// goes: its body, or only its [wheels].
class _BusPainter extends CustomPainter {
  _BusPainter(this.lineRef, {required this.facingRight, required this.wheels});

  final String lineRef;
  final bool facingRight, wheels;

  static const _wheelColours = {'T': Color(0xFF2A2A2A), 'H': Color(0xFFA0A0A0)};

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / _bus.width;
    if (wheels) {
      _bus.paint(canvas, Offset.zero, cell, _wheelColours, mirror: facingRight);
      return;
    }
    final color = LineColors.of(lineRef);
    _bus.paint(
      canvas,
      Offset.zero,
      cell,
      {
        'K': _navy,
        'L': color,
        'D': shade(color, -0.15),
        'W': const Color(0xFF9BD4FF),
        'w': const Color(0xFFE8F6FF),
        'Y': const Color(0xFFFFE066),
        'R': const Color(0xFFFF4D4D),
      },
      mirror: facingRight,
    );
    // On the body, below the windows.
    paintCentredText(
      canvas,
      lineRef,
      Offset(size.width / 2, 6.1 * cell),
      TextStyle(fontFamily: 'PressStart2P', fontSize: 2.7 * cell, color: LineColors.onColor(lineRef)),
      maxWidth: 14 * cell,
    );
  }

  @override
  bool shouldRepaint(_BusPainter old) => old.lineRef != lineRef || old.facingRight != facingRight || old.wheels != wheels;
}
