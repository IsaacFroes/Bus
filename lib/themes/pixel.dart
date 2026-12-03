import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../l10n/app_localizations.dart';
import '../map/city_map.dart';
import '../map/map_style.dart';
import '../widgets/line_badge.dart';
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
  Widget bus(BuildContext context, String lineRef, double? bearing) {
    final heading = screenHeading(bearing ?? 90, MapCamera.of(context).rotationRad);
    return CustomPaint(painter: _BusPainter(lineRef, facingRight: math.sin(heading) >= 0));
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

  @override
  Widget user(BuildContext context, {required bool manual}) => CustomPaint(
        size: Size(_heart.width * _cell, _heart.height * _cell),
        painter: _SpritePainter(_heart, {'K': _navy, 'R': manual ? _yellow : _red, 'w': _white}),
      );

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
/// goes.
class _BusPainter extends CustomPainter {
  _BusPainter(this.lineRef, {required this.facingRight});

  final String lineRef;
  final bool facingRight;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / _bus.width;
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
        'T': const Color(0xFF2A2A2A),
        'H': const Color(0xFFA0A0A0),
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
  bool shouldRepaint(_BusPainter old) => old.lineRef != lineRef || old.facingRight != facingRight;
}
