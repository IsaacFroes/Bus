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
import 'kit.dart';
import 'pixel_decor.dart';

const _rock = Color(0xFF2A2522);
const _iron = Color(0xFF1E1A17);
const _bone = Color(0xFFEFE6D2);
const _torch = Color(0xFFF0A33C);
const _ore = Color(0xFF5FC9D6);

/// A mine under the city, in blocks: streets are lit tunnels with rails,
/// buildings solid rock with ore, buses mine carts. Always dark.
class MineLook extends AppLook {
  const MineLook();

  @override
  String get id => 'mine';

  @override
  String title(AppLocalizations t) => t.lookMine;

  @override
  String subtitle(AppLocalizations t) => t.lookMineSub;

  @override
  Brightness? get brightness => Brightness.dark;

  @override
  ThemeData theme(Brightness brightness) => withLook(_theme);

  @override
  MapStyle mapStyle(Brightness brightness) => _mapStyle;

  @override
  String? get numberFont => 'PixelifySans';

  static const _cell = 2.8;

  @override
  Size busSize({required bool heading}) => Size(_cart.width * _cell, _cart.height * _cell);

  @override
  bool get animated => true;

  /// The cart rattles on its rails, puffing dust.
  @override
  Widget bus(BuildContext context, String lineRef, double? bearing) {
    final heading = screenHeading(bearing ?? 90, MapCamera.of(context).rotationRad);
    final right = math.sin(heading) >= 0;
    final phase = Ambient.phase(lineRef);
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: _RailsPainter(facingRight: right)),
        AmbientMotion(
          transform: (t) => Matrix4.translationValues(0, _rattle(t + phase) ? -_cell / 2 : 0, 0),
          child: CustomPaint(painter: _CartPainter(lineRef, facingRight: right)),
        ),
        AmbientPaint((time) => _DustPainter(time, facingRight: right, phase: phase)),
      ],
    );
  }

  /// Whether a rattling cart is jolted up at [t] seconds: now and then, in
  /// steps, as pixel art moves.
  static bool _rattle(double t) {
    final step = (t * 6).floor();
    final noise = math.sin(step * 12.9898) * 43758.5453;
    return noise - noise.floorToDouble() < 0.3;
  }

  @override
  Widget stop(BuildContext context, {Color? color, required bool selected, required double size}) => CustomPaint(
        size: Size.square(size),
        painter: _SpritePainter(_sign, {
          'K': _iron,
          'B': color ?? const Color(0xFF8A5A30),
          'F': selected ? (color ?? _torch) : const Color(0xFFC9C0B0),
          'C': selected ? _bone : _torch,
        }),
      );

  /// A lantern, flickering.
  @override
  Widget user(BuildContext context, {required bool manual}) => SizedBox(
        width: 30,
        height: 36,
        child: AmbientPaint((time) => _LanternPainter(time, manual: manual)),
      );

  @override
  Widget compass(BuildContext context, {required double rotation, required bool locked}) => Transform.rotate(
        angle: rotation,
        child: CustomPaint(
          size: const Size.square(26),
          painter: _SpritePainter(_compass, {
            'B': const Color(0xFFC9A04A),
            'c': const Color(0xFFF2E8CF),
            'R': locked ? _ore : const Color(0xFFD94B3B),
            'W': const Color(0xFF8E8E96),
            'K': _iron,
          }),
        ),
      );

  /// The miners' canary in its cage, hopping about and now and then
  /// singing.
  @override
  Widget? plazaMayor(BuildContext context) => const AmbientPaint(_CanaryPainter.new);

  /// Darkness closing in at the edges, as in a mine, by flickering
  /// torchlight; dust floating in it.
  @override
  Widget? mapOverlay(BuildContext context) => const Stack(
        fit: StackFit.expand,
        children: [
          AmbientPaint(_TorchlightPainter.new),
          Drift(bit: _mote, density: 0.25, minSize: 1.6, maxSize: 3, speed: 5, sway: 12, step: 1.5),
        ],
      );
}

/// A speck of dust catching the light, square as pixel art.
void _mote(Canvas canvas, double size, double seed) {
  canvas.drawRect(
    Rect.fromCenter(center: Offset.zero, width: size, height: size),
    Paint()
      ..isAntiAlias = false
      ..color = Color.lerp(_torch, _bone, seed)!.withValues(alpha: 0.25 + 0.3 * seed),
  );
}

/// The dark at the edges, coming and going a little with the torches.
class _TorchlightPainter extends CustomPainter {
  _TorchlightPainter(this.time) : super(repaint: time);

  final ValueListenable<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final flicker = 0.5 * math.sin(t * 2.3) + 0.3 * math.sin(t * 5.1 + 1) + 0.2 * math.sin(t * 9.7 + 2);
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.radial(
          rect.center,
          size.shortestSide * 0.95,
          [const Color(0x00000000), const Color(0x00000000), Color.fromRGBO(0, 0, 0, 0.6 + 0.06 * flicker)],
          [0, 0.5 + 0.03 * flicker, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_TorchlightPainter old) => old.time != time;
}

// ---------------------------------------------------------------------------
// App theme.

final ThemeData _theme = () {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: _torch,
    onPrimary: Color(0xFF2E1A00),
    primaryContainer: Color(0xFF5C3A0A),
    onPrimaryContainer: Color(0xFFFFDDB0),
    secondary: Color(0xFF8DBF5A),
    onSecondary: Color(0xFF1C2A0A),
    secondaryContainer: Color(0xFF34501C),
    onSecondaryContainer: Color(0xFFD6F0B8),
    tertiary: _ore,
    onTertiary: Color(0xFF002A30),
    tertiaryContainer: Color(0xFF0F4A52),
    onTertiaryContainer: Color(0xFFBDF2F8),
    error: Color(0xFFE5533D),
    onError: Color(0xFF2E0500),
    errorContainer: Color(0xFF5E1A10),
    onErrorContainer: Color(0xFFFFD8D0),
    surface: _rock,
    onSurface: _bone,
    onSurfaceVariant: Color(0xFFBFB29C),
    surfaceContainerLowest: Color(0xFF211D1A),
    surfaceContainerLow: Color(0xFF312B26),
    surfaceContainer: Color(0xFF37302A),
    surfaceContainerHigh: Color(0xFF3F372F),
    surfaceContainerHighest: Color(0xFF473E35),
    outline: Color(0xFF7A6C5C),
    outlineVariant: Color(0xFF4A4036),
    inverseSurface: _bone,
    onInverseSurface: _rock,
    inversePrimary: Color(0xFF8A5200),
    surfaceTint: _torch,
  );
  return lookThemeData(
    scheme: scheme,
    font: 'PixelifySans',
    // Blocky boxes framed in timber.
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(2),
      side: const BorderSide(color: Color(0xFF6B5440), width: 2),
    ),
    text: lookTextTheme(
      brightness: Brightness.dark,
      body: 'PixelifySans',
      title: 'PixelifySans',
      color: _bone,
      titleWeight: FontWeight.w700,
      titleSpacing: 0.5,
    ),
  );
}();

// ---------------------------------------------------------------------------
// Map.

const _block = 4.0;

/// Sleepers across the main tunnels, and the rail down their middle.
const _sleepers = ZoomCurve([(16, 12), (18, 16), (40, 16)]);
const _rail = ZoomCurve([(16, _block), (40, _block)]);

final MapStyle _mapStyle = () {
  const wall = _iron;
  const floor = {
    MapKind.service: Color(0xFF6E5238),
    MapKind.pedestrian: Color(0xFF7D6146),
    MapKind.street: Color(0xFF75583B),
    MapKind.tertiary: Color(0xFF8A6A48),
    MapKind.secondary: Color(0xFF8A6A48),
    MapKind.primary: Color(0xFF94744F),
    MapKind.trunk: Color(0xFF94744F),
    MapKind.motorway: Color(0xFF94744F),
  };
  const tracks = {MapKind.tertiary, MapKind.secondary, MapKind.primary, MapKind.trunk, MapKind.motorway};
  const water = Color(0xFF1F4E7A), shore = Color(0xFF12304D);
  final layers = <MapLayer>[
    const AreaLayer({MapKind.farmland}, fill: Color(0xFF5A4330), pattern: 'rows'),
    const AreaLayer({MapKind.wood}, fill: Color(0xFF34502A), pattern: 'moss'),
    // Chambers between the tunnels.
    const AreaLayer({MapKind.residential}, fill: Color(0xFF3A322B)),
    const AreaLayer({MapKind.commercial}, fill: Color(0xFF3D342C)),
    const AreaLayer({MapKind.industrial}, fill: Color(0xFF37322D)),
    const AreaLayer({MapKind.institution}, fill: Color(0xFF3C3329)),
    const AreaLayer({MapKind.cemetery}, fill: Color(0xFF3C5A2A), pattern: 'moss'),
    const AreaLayer({MapKind.park}, fill: Color(0xFF3C5A2A), pattern: 'moss'),
    const AreaLayer({MapKind.sport}, fill: Color(0xFF33492A)),
    const AreaLayer({MapKind.parking}, fill: Color(0xFF3A3530)),
    const AreaLayer({MapKind.pedestrianArea}, fill: Color(0xFF4A3F34)),
    const AreaLayer({MapKind.water}, fill: water, pattern: 'glint', outline: shore, outlineWidth: _block, outlineMinZoom: 12),
    LineLayer(const {MapKind.river}, color: shore, width: riverWidth.plus(2 * _block)),
    const LineLayer({MapKind.river}, color: water, width: riverWidth),
    const LineLayer({MapKind.stream}, color: water, width: streamWidth),
    const AreaLayer({MapKind.bridgeArea}, fill: Color(0xFF5E4A36)),
    // Rock only once it's a few blocks big.
    const AreaLayer({MapKind.building},
        fill: Color(0xFF7A7067), pattern: 'stone', outline: Color(0xFF2E2823), outlineWidth: _block, outlineMinZoom: 17, minZoom: 16),
    const AreaLayer({MapKind.landmark},
        fill: Color(0xFF7E7468), pattern: 'gold', outline: Color(0xFFC9A04A), outlineWidth: _block, outlineMinZoom: 15, minZoom: 14),
    for (final (kind, width) in roadKinds)
      LineLayer({kind}, color: wall.withValues(alpha: 0.6), width: width, level: LevelFilter.tunnels, dash: const [_block, _block]),
    // Torchlight along the main tunnels.
    for (final (kind, width) in roadKinds)
      if (tracks.contains(kind)) LineLayer({kind}, color: const Color(0x2EFFB347), width: width.plus(5 * _block).from(15), blur: 5),
    // Walls along the main tunnels, once they're wide enough.
    for (final (kind, width) in roadKinds)
      if (tracks.contains(kind)) LineLayer({kind}, color: wall, width: width.plus(2 * _block).from(15), cap: StrokeCap.square),
    LineLayer(const {MapKind.path}, color: const Color(0xFF6E5A44), width: pathWidth.from(17), dash: const [_block, _block]),
    for (final (kind, width) in roadKinds) LineLayer({kind}, color: floor[kind]!, width: width, cap: StrokeCap.square),
    for (final kind in tracks) ...[
      LineLayer({kind}, color: const Color(0xFF4A2F1C), width: _sleepers, dash: const [_block, _block], cap: StrokeCap.butt),
      LineLayer({kind}, color: const Color(0xFFA9ADB9), width: _rail, cap: StrokeCap.butt),
    ],
    LineLayer(const {MapKind.rail}, color: const Color(0xFF4A2F1C), width: railWidth.plus(2 * _block), dash: const [_block, _block], cap: StrokeCap.butt),
    const LineLayer({MapKind.rail}, color: Color(0xFFD5D8E2), width: railWidth, cap: StrokeCap.butt),
    for (final (kind, width) in roadKinds) ...[
      LineLayer({kind}, color: const Color(0xFF5A3A22), width: width.plus(2 * _block), level: LevelFilter.bridges, cap: StrokeCap.butt),
      LineLayer({kind}, color: floor[kind]!, width: width, level: LevelFilter.bridges, cap: StrokeCap.butt),
    ],
  ];
  final halo = _rock.withValues(alpha: 0.9);
  return MapStyle(
    id: 'mine',
    background: _rock,
    pixel: _block,
    decor: PixelDecor(block: _block, patterns: _patterns, ground: 'gravel', grain: 0.16),
    layers: layers,
    labels: {
      LabelKind.street: LabelLook(
        color: _bone,
        halo: halo,
        fontFamily: 'PixelifySans',
        size: const ZoomCurve([(15, 10.5), (16, 11.5), (17, 12.5), (18, 13.5)]).capped(13.5),
      ),
      LabelKind.majorRoad: LabelLook(
        color: _bone,
        halo: halo,
        fontFamily: 'PixelifySans',
        weight: FontWeight.w600,
        size: const ZoomCurve([(13, 10.5), (15, 11.5), (17, 13), (18, 14)]).capped(14),
      ),
      LabelKind.water: LabelLook(
        color: const Color(0xFFA8D8FF),
        halo: halo,
        fontFamily: 'PixelifySans',
        size: const ZoomCurve([(13, 11.5), (16, 13.5)]).capped(14),
      ),
      LabelKind.town: LabelLook(
        color: _torch,
        halo: halo,
        haloWidth: 2,
        fontFamily: 'PixelifySans',
        weight: FontWeight.w700,
        size: const ZoomCurve([(11, 12), (13, 15), (14, 16)]).capped(17),
      ),
      LabelKind.suburb: LabelLook(
        color: const Color(0xFFD9CBB0),
        halo: halo,
        haloWidth: 2,
        fontFamily: 'PixelifySans',
        weight: FontWeight.w600,
        letterSpacing: 1.5,
        upperCase: true,
        size: const ZoomCurve([(13, 10.5), (15, 12), (16, 13)]).capped(13),
      ),
      LabelKind.neighbourhood: LabelLook(
        color: const Color(0xFFCDBFA4),
        halo: halo,
        haloWidth: 2,
        fontFamily: 'PixelifySans',
        size: const ZoomCurve([(15, 11), (17, 12.5)]).capped(12.5),
      ),
      LabelKind.area: LabelLook(
        color: const Color(0xFF9CCF6B),
        halo: halo,
        fontFamily: 'PixelifySans',
        size: const ZoomCurve([(15, 10.5), (17, 12)]).capped(12.5),
      ),
    },
  );
}();

final _patterns = <String, (Sprite, Map<String, Color>)>{
  'gravel': (
    const Sprite([
      '........',
      '..k.....',
      '......l.',
      '........',
      '.l......',
      '....k...',
      '........',
      '.......k',
    ]),
    {'k': const Color(0xFF221E1B), 'l': const Color(0xFF3A332E)},
  ),
  'stone': (
    const Sprite([
      'cccc.....c......',
      '...c.....c......',
      '...c.....cccccc.',
      '...cccc.........',
      '......c....g....',
      '......c.........',
      '..o...cccc......',
      '.........c......',
      'c........c....b.',
      'ccccc....c......',
      '....c....ccccc..',
      '....c........c..',
      '....c........c..',
      '.....ccccc...ccc',
      '.........c......',
      '.........c......',
    ]),
    {
      'c': const Color(0xFF61584F),
      'g': const Color(0xFFE5B53A),
      'o': const Color(0xFFC46A3A),
      'b': _ore,
    },
  ),
  'gold': (
    const Sprite([
      '........',
      '.gg.....',
      '.g......',
      '.....g..',
      '....gg..',
      '........',
      '..g.....',
      '........',
    ]),
    {'g': const Color(0xFFE5B53A)},
  ),
  'moss': (
    const Sprite([
      '........',
      '.m....m.',
      '........',
      '...m....',
      '......r.',
      '.m......',
      '....m...',
      '........',
    ]),
    {'m': const Color(0xFF5E8C3A), 'r': const Color(0xFFC0392B)},
  ),
  'glint': (
    const Sprite([
      '........',
      '.ww.....',
      '........',
      '........',
      '.....ww.',
      '........',
      '........',
      '........',
    ]),
    {'w': const Color(0xFF5FA8E0)},
  ),
  'rows': (const Sprite(['kkkkkkkk', '........']), {'k': const Color(0xFF4A3524)}),
};

// ---------------------------------------------------------------------------
// Markers.

/// A mine cart from the side, facing left, on its rail: ore [O] and [o] in
/// the line's colour, iron [S], metal [M] and [m], rivets [r], wheels [T]
/// and hubs [H], rail [=], sleepers [t], dust behind it [-].
const _cart = Sprite([
  '....OoOOOoOOOo........',
  '..OOOOoOOOOOoOOO......',
  '.SSSSSSSSSSSSSSSSS....',
  '.SMMMMMMMMMMMMMMMS..--',
  '.SMrMMMMMMMMMMMrMS....',
  '.SMMMMMMMMMMMMMMMS.---',
  '..SmmmmmmmmmmmmmS.....',
  '...SSSSSSSSSSSSS......',
  '...TTT.......TTT......',
  '..THHHT.....THHHT.....',
  '...TTT.......TTT......',
  '======================',
  '.t...t...t...t...t...t',
]);

const _sign = Sprite([
  'KKKKKKK',
  'KBBBBBK',
  'KBFFFBK',
  'KBFCFBK',
  'KBFFFBK',
  'KBBBBBK',
  'KKKKKKK',
]);

/// A lantern: iron [K], glass [y] lit by a flame [O] with a hot core [Y].
const _lantern = Sprite([
  '....KK....',
  '...K..K...',
  '..KKKKKK..',
  '.KKKKKKKK.',
  '..KyyyyK..',
  '..KyOOyK..',
  '..KyOYyK..',
  '..KyOYyK..',
  '..KyyyyK..',
  '.KKKKKKKK.',
  '..KKKKKK..',
]);

const _compass = Sprite([
  '...BBBBB...',
  '.BBcccccBB.',
  '.BcccRcccB.',
  'BcccRRRcccB',
  'BcccRRRcccB',
  'BccccKccccB',
  'BcccWWWcccB',
  'BcccWWWcccB',
  '.BcccWcccB.',
  '.BBcccccBB.',
  '...BBBBB...',
]);

/// A birdcage: a hook, a brass dome, bars and a base [B], shaded [b].
const _cage = Sprite([
  '.....bBb.....',
  '....b...b....',
  '.....bBb.....',
  '......B......',
  '...BBBBBBB...',
  '.BBbbbbbbbBB.',
  'BBbbbbbbbbbBB',
  'B..B..B..B..B',
  'B..B..B..B..B',
  'B..B..B..B..B',
  'B..B..B..B..B',
  'B..B..B..B..B',
  'B..B..B..B..B',
  'B..B..B..B..B',
  'B..B..B..B..B',
  'B..B..B..B..B',
  'B..B..B..B..B',
  'B..B..B..B..B',
  'BBBBBBBBBBBBB',
  'bbbbbbbbbbbbb',
  '.bbbbbbbbbbb.',
]);

/// A canary, facing right: yellow [Y], wing and tail [y], eye [K], beak
/// [O], feet [o].
const _canary = Sprite([
  '...YY.',
  '..YYKO',
  'yYYYY.',
  '.YyyY.',
  '..o.o.',
]);

/// A note of its song.
const _note = Sprite([
  '.NN',
  '.N.',
  'NN.',
  'NN.',
]);

/// The canary in Plaza Mayor, 100 units square: in its cage, on a perch,
/// hopping and turning round now and then, and singing (notes floating up
/// out of the cage); a warm light round it. Moving a whole cell at a time,
/// as pixel art does.
class _CanaryPainter extends PartsPainter {
  _CanaryPainter(super.time) : super(design: const Size.square(100));

  static const _cell = 4.2;
  static const _origin = Offset(50 - 13 * _cell / 2, 4);
  static const _palette = {
    'B': Color(0xFFD9B24C),
    'b': Color(0xFF8F6B26),
    'Y': Color(0xFFFFD43B),
    'y': Color(0xFFE0A21B),
    'K': _iron,
    'O': Color(0xFFF28C28),
    'o': Color(0xFFB4652A),
  };

  @override
  void paintParts(Canvas canvas, double t) {
    paintGlow(canvas, const Offset(50, 50), 52, _torch.withValues(alpha: 0.22));
    Offset at(double col, double row) => _origin + Offset(col * _cell, row * _cell);
    canvas.drawRect(Rect.fromPoints(at(1, 21), at(12, 22)), Paint()..color = const Color(0x59000000));
    // Shadowy inside, so the bird stands out.
    canvas.drawRect(Rect.fromPoints(at(1, 7), at(12, 18)), Paint()..color = const Color(0x7A120E0C));
    _cage.paint(canvas, _origin, _cell, _palette);
    // The perch, across the bars.
    canvas.drawRect(Rect.fromPoints(at(1, 14), at(12, 15)), Paint()..color = const Color(0xFF7A5232));
    // A hop every 2.6 seconds, turning round every other one.
    const hop = 2.6;
    final n = (t / hop).floor();
    final up = (t % hop) < 0.25 ? 1 : 0;
    final right = n.isEven;
    final birdCol = right ? 3.0 : 4.0;
    _canary.paint(canvas, at(birdCol, 9.0 - up), _cell, _palette, mirror: !right);
    // Singing for a while every 9 seconds: notes rising out of the cage.
    const song = 9.0, life = 1.8;
    final into = t % song;
    for (var i = 0; i < 3; i++) {
      final age = into - 1 - i * 0.7;
      if (age < 0 || age > life) continue;
      final step = (age / life * 8).floor();
      final beak = right ? birdCol + 6 : birdCol - 1;
      final col = beak + (right ? 1 : -3) + (right ? 1 : -1) * (step ~/ 2);
      final alpha = step < 5 ? 1.0 : (step < 7 ? 0.6 : 0.3);
      _note.paint(canvas, at(col, 7.0 - step), _cell, {'N': const Color(0xFFEFE6D2).withValues(alpha: alpha)});
    }
  }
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
  bool shouldRepaint(_SpritePainter old) =>
      old.sprite != sprite || old.palette.length != palette.length || old.palette.entries.any((e) => palette[e.key] != e.value);
}

/// A lantern with its glow flickering: warm for the user, blue for a picked
/// spot.
class _LanternPainter extends CustomPainter {
  _LanternPainter(this.time, {required this.manual}) : super(repaint: time);

  final ValueListenable<double> time;
  final bool manual;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final flicker = 0.75 + 0.15 * math.sin(t * 11) + 0.1 * math.sin(t * 17 + 2);
    // The flame flares in steps, as pixel art does.
    final flare = (t * 5).floor() % 3 == 0;
    final light = manual ? _ore : const Color(0xFFFFD166);
    final cell = math.min(size.width / _lantern.width, size.height / _lantern.height);
    final offset = Offset((size.width - _lantern.width * cell) / 2, (size.height - _lantern.height * cell) / 2);
    paintGlow(canvas, offset + Offset(_lantern.width * cell / 2, 6.5 * cell), size.width * (0.75 + 0.1 * flicker), light.withValues(alpha: 0.6 * flicker));
    _lantern.paint(canvas, offset, cell, {
      'K': _iron,
      'y': Color.lerp(light, Colors.white, 0.55)!,
      'O': manual ? const Color(0xFF2E8FA0) : const Color(0xFFE8792B),
      'Y': flare ? Color.lerp(light, Colors.white, 0.45)! : light,
    });
  }

  @override
  bool shouldRepaint(_LanternPainter old) => old.time != time || old.manual != manual;
}

/// The rails under a cart.
class _RailsPainter extends CustomPainter {
  const _RailsPainter({required this.facingRight});

  final bool facingRight;

  @override
  void paint(Canvas canvas, Size size) => _cart.paint(
        canvas,
        Offset.zero,
        size.width / _cart.width,
        const {'=': Color(0xFFB8BCC8), 't': Color(0xFF5A3A22)},
        mirror: facingRight,
      );

  @override
  bool shouldRepaint(_RailsPainter old) => old.facingRight != facingRight;
}

/// Puffs of dust trailing behind a cart, in its cells.
class _DustPainter extends PartsPainter {
  _DustPainter(super.time, {required super.facingRight, required super.phase})
      : super(design: Size(_cart.width.toDouble(), _cart.height.toDouble()));

  @override
  void paintParts(Canvas canvas, double t) {
    final puff = Paint()..isAntiAlias = false;
    for (var i = 0; i < 3; i++) {
      final age = (t / 0.9 + i / 3) % 1;
      // In whole cells, as pixel art moves.
      final x = 18 + (age * 4).floorToDouble();
      final y = 3.0 + 2 * (i % 2);
      canvas.drawRect(Rect.fromLTWH(x, y, age < 0.5 ? 3 : 2, 1), puff..color = const Color(0xFFE8DCC0).withValues(alpha: 0.6 * (1 - age)));
    }
  }
}

/// The cart with ore in the line's colour and its number on the side; its
/// rails and dust are [_RailsPainter]'s and [_DustPainter]'s.
class _CartPainter extends CustomPainter {
  _CartPainter(this.lineRef, {required this.facingRight});

  final String lineRef;
  final bool facingRight;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / _cart.width;
    final color = LineColors.of(lineRef);
    _cart.paint(
      canvas,
      Offset.zero,
      cell,
      {
        'O': color,
        'o': shade(color, 0.18),
        'S': const Color(0xFF3A3A42),
        'M': const Color(0xFF8E8E96),
        'm': const Color(0xFF6E6E76),
        'r': const Color(0xFFD0D2DA),
        'T': const Color(0xFF1E1E22),
        'H': const Color(0xFFA0A0A8),
      },
      mirror: facingRight,
    );
    // On the side, between the rivets.
    final middle = (1 + 18) / 2 * cell;
    paintCentredText(
      canvas,
      lineRef,
      Offset(facingRight ? size.width - middle : middle, 5 * cell),
      TextStyle(fontFamily: 'PixelifySans', fontWeight: FontWeight.w700, fontSize: 4.2 * cell, color: Colors.white),
      maxWidth: 11 * cell,
      outline: _iron,
      outlineWidth: 1.4,
    );
  }

  @override
  bool shouldRepaint(_CartPainter old) => old.lineRef != lineRef || old.facingRight != facingRight;
}
