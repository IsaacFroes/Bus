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
import 'glyph.dart';
import 'glyphs.dart' as glyphs;
import 'kit.dart';
import 'vector_decor.dart';

/// A season of the year, as in Salamanca (the northern hemisphere).
enum Season {
  spring,
  summer,
  autumn,
  winter;

  /// The season on [date], from the usual dates of the equinoxes and
  /// solstices: spring from 20 March, summer from 21 June, autumn from 22
  /// September, winter from 21 December.
  static Season on(DateTime date) {
    final day = date.month * 100 + date.day;
    if (day >= 1221 || day < 320) return winter;
    if (day < 621) return spring;
    if (day < 922) return summer;
    return autumn;
  }

  String label(AppLocalizations t) => switch (this) {
        spring => t.seasonSpring,
        summer => t.seasonSummer,
        autumn => t.seasonAutumn,
        winter => t.seasonWinter,
      };
}

/// A light look that follows the year: blossom in spring, sun in summer,
/// falling leaves in autumn, snow in winter, each with its own colours and
/// map, and a bus dressed for the season.
class SeasonsLook extends AppLook {
  /// The look of the season it is, or of [fixed] when given.
  const SeasonsLook([this.fixed]);

  final Season? fixed;

  Season get season => fixed ?? Season.on(DateTime.now());

  _Art get _art => _arts[season]!;

  @override
  String get id => 'seasons';

  @override
  String title(AppLocalizations t) => t.lookSeasons;

  @override
  String subtitle(AppLocalizations t) => t.lookSeasonsSub(season.label(t));

  @override
  Brightness? get brightness => Brightness.light;

  @override
  ThemeData theme(Brightness brightness) => withLook(_art.theme);

  @override
  MapStyle mapStyle(Brightness brightness) => _art.map;

  @override
  Size busSize({required bool heading}) => _BusPainter.design * 0.82;

  @override
  bool get animated => true;

  /// The wheels turn.
  @override
  Widget bus(BuildContext context, String lineRef, double? bearing) {
    final right = facesRight(bearing, MapCamera.of(context).rotationRad);
    return MovingParts(
      still: _BusPainter(lineRef, season, facingRight: right),
      over: (time) => _WheelsPainter(time, facingRight: right, phase: Ambient.phase(lineRef)),
    );
  }

  @override
  Widget stop(BuildContext context, {Color? color, required bool selected, required double size}) => CustomPaint(
        size: Size.square(size),
        painter: _StopPainter(season, color: color ?? _art.stop, selected: selected),
      );

  /// The season's sign, moving its own way: the blossom and the sun turning
  /// slowly, the leaf swaying, the snowman rocking.
  @override
  Widget user(BuildContext context, {required bool manual}) {
    final art = _art;
    final fill = manual ? art.manualFill : art.userFill;
    final season = this.season;
    return AmbientMotion(
      transform: (t) => switch (season) {
        Season.spring => Matrix4.rotationZ(t * 0.35),
        Season.summer => Matrix4.rotationZ(t * 0.25)..scaleByDouble(1 + 0.04 * math.sin(t * 1.5), 1 + 0.04 * math.sin(t * 1.5), 1, 1),
        Season.autumn => Matrix4.rotationZ(0.16 * math.sin(t * 1.2)),
        Season.winter => Matrix4.rotationZ(0.06 * math.sin(t * 1.8)),
      },
      child: CustomPaint(
        size: const Size.square(34),
        painter: GlyphPainter(art.userGlyph, fill: fill, ink: art.ink, halo: shade(fill, -0.05).withValues(alpha: 0.55)),
      ),
    );
  }

  @override
  Widget compass(BuildContext context, {required double rotation, required bool locked}) => Transform.rotate(
        angle: rotation,
        child: CustomPaint(
          size: const Size.square(28),
          painter: NeedlePainter(north: locked ? _art.ink : _art.stop, south: const Color(0xFFB8BCC4)),
        ),
      );

  @override
  Widget? mapOverlay(BuildContext context) => _art.overlay;

  /// Something for the season: tulips swaying with a bee about them, a
  /// beach umbrella with a ball bouncing, a hedgehog pottering by a pile
  /// of leaves, a penguin skating round a rink.
  @override
  Widget? plazaMayor(BuildContext context) {
    final season = this.season;
    return AmbientPaint((time) => _PlazaPainter(time, season));
  }
}

/// What a season looks like.
class _Art {
  _Art({
    required this.accent,
    required this.paper,
    required this.ink,
    required this.stop,
    required this.userGlyph,
    required this.userFill,
    required this.manualFill,
    required this.map,
    required this.overlay,
  });

  final Color accent, paper, ink, stop;
  final Glyph userGlyph;
  final Color userFill, manualFill;
  final MapStyle map;
  final Widget? overlay;

  late final ThemeData theme = () {
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    ).copyWith(surface: paper, onSurface: ink);
    return lookThemeData(
      scheme: scheme,
      font: 'Nunito',
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      text: lookTextTheme(
        brightness: Brightness.light,
        body: 'Nunito',
        title: 'Fredoka',
        color: ink,
        titleWeight: FontWeight.w600,
      ),
    );
  }();
}

final _arts = <Season, _Art>{
  Season.spring: _Art(
    accent: const Color(0xFFD6467A),
    paper: const Color(0xFFFFF8FA),
    ink: const Color(0xFF3A2E36),
    stop: const Color(0xFFC2185B),
    userGlyph: glyphs.blossom,
    userFill: const Color(0xFFF8A5C2),
    manualFill: const Color(0xFFB39DDB),
    map: _seasonMap('seasons-spring', _spring, _springArt),
    overlay: const Stack(
      fit: StackFit.expand,
      children: [
        Drift(bit: _petal, density: 0.3, minSize: 5, maxSize: 9, speed: 16, sway: 16, spin: 1.2, wind: 6, gusts: 22),
        AmbientPaint(_ButterflyPainter.new),
      ],
    ),
  ),
  Season.summer: _Art(
    accent: const Color(0xFFEF7D00),
    paper: const Color(0xFFFFFAEE),
    ink: const Color(0xFF3A2E1E),
    stop: const Color(0xFFE65100),
    userGlyph: glyphs.sun,
    userFill: const Color(0xFFFFD54F),
    manualFill: const Color(0xFFFF8A65),
    map: _seasonMap('seasons-summer', _summer, _summerArt),
    overlay: const AmbientPaint(_GlarePainter.new),
  ),
  Season.autumn: _Art(
    accent: const Color(0xFFB5501C),
    paper: const Color(0xFFFCF4EA),
    ink: const Color(0xFF3A2A1C),
    stop: const Color(0xFFBF360C),
    userGlyph: glyphs.maple,
    userFill: const Color(0xFFF57C00),
    manualFill: const Color(0xFFC62828),
    map: _seasonMap('seasons-autumn', _autumn, _autumnArt),
    overlay: const Drift(bit: _leaf, density: 0.2, minSize: 7, maxSize: 11, speed: 22, sway: 20, spin: 1.4, wind: 8, gusts: 34),
  ),
  Season.winter: _Art(
    accent: const Color(0xFF2F6FA8),
    paper: const Color(0xFFF6FAFD),
    ink: const Color(0xFF22303C),
    stop: const Color(0xFF1565C0),
    userGlyph: glyphs.snowman,
    userFill: Colors.white,
    manualFill: const Color(0xFFB3E5FC),
    map: _seasonMap('seasons-winter', _winter, _winterArt),
    overlay: Stack(
      fit: StackFit.expand,
      children: [
        vignette(const Color(0x80FFFFFF), from: 0.6),
        const Drift(bit: _snowflake, density: 0.8, minSize: 2, maxSize: 4.5, speed: 20, sway: 10, wind: 3, gusts: 16),
      ],
    ),
  ),
};

// ---------------------------------------------------------------------------
// Drifting bits and overlays.

const _leafColours = [Color(0xFFD84315), Color(0xFFEF6C00), Color(0xFFF9A825), Color(0xFF8D6E63)];

/// A leaf's outline, [length] long, pointing up from the origin's centre.
Path _leafPath(double length) {
  final l = length / 2, w = length * 0.42;
  return Path()
    ..moveTo(0, -l)
    ..quadraticBezierTo(w, -l * 0.1, 0, l)
    ..quadraticBezierTo(-w, -l * 0.1, 0, -l)
    ..close();
}

void _petal(Canvas canvas, double size, double seed) {
  canvas.drawOval(
    Rect.fromCenter(center: Offset.zero, width: size, height: size * 0.6),
    Paint()..color = (seed < 0.5 ? const Color(0xFFF48FB1) : const Color(0xFFF8BBD0)).withValues(alpha: 0.9),
  );
}

void _leaf(Canvas canvas, double size, double seed) {
  final color = _leafColours[(seed * _leafColours.length).floor()];
  canvas
    ..drawPath(_leafPath(size), Paint()..color = color.withValues(alpha: 0.9))
    ..drawLine(
      Offset(0, -size * 0.35),
      Offset(0, size * 0.55),
      Paint()
        ..color = shade(color, -0.2)
        ..strokeWidth = 0.6,
    );
}

void _snowflake(Canvas canvas, double size, double seed) {
  canvas
    ..drawCircle(Offset.zero, size / 2 + 0.5, Paint()..color = const Color(0x667D97B3))
    ..drawCircle(Offset.zero, size / 2, Paint()..color = Colors.white);
}

/// Summer sun glaring from a corner, shimmering, and the shadows of a few
/// clouds drifting over the town.
class _GlarePainter extends CustomPainter {
  _GlarePainter(this.time) : super(repaint: time);

  final ValueListenable<double> time;

  // Each cloud's shadow: where it starts across and down (fractions of the
  // screen), its size, and its speed in pixels a second.
  static const _clouds = [(0.1, 0.25, 260.0, 7.0), (0.65, 0.7, 200.0, 9.0)];

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    for (final (x0, y0, r, speed) in _clouds) {
      // Drifting right and a little down, round and round.
      final span = size.width + 2 * r;
      final x = (x0 * span + t * speed) % span - r;
      final c = Offset(x, size.height * y0 + 0.25 * (x - x0 * span));
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..scale(1, 0.55)
        ..drawCircle(
          Offset.zero,
          r / 2,
          Paint()..shader = ui.Gradient.radial(Offset.zero, r / 2, [const Color(0x223A4A5A), const Color(0x183A4A5A), const Color(0x003A4A5A)], [0, 0.55, 1]),
        )
        ..restore();
    }

    final c = Offset(size.width, 0);
    final r = size.shortestSide * (0.9 + 0.03 * math.sin(t * 0.8));
    final shimmer = 0.85 + 0.15 * math.sin(t * 1.3);
    canvas
      ..drawCircle(c, r, Paint()..shader = ui.Gradient.radial(c, r, [const Color(0xFFFFE9A8).withValues(alpha: 0.33 * shimmer), const Color(0x00FFE9A8)]))
      ..drawCircle(c + Offset(-r * 0.55, r * 0.5), 10, Paint()..color = Colors.white.withValues(alpha: 0.09 * shimmer))
      ..drawCircle(c + Offset(-r * 0.75, r * 0.68), 5, Paint()..color = Colors.white.withValues(alpha: 0.08 * shimmer));
  }

  @override
  bool shouldRepaint(_GlarePainter old) => old.time != time;
}

/// Now and then a butterfly fluttering across the screen in spring.
class _ButterflyPainter extends CustomPainter {
  _ButterflyPainter(this.time) : super(repaint: time);

  final ValueListenable<double> time;

  static const _wings = [Color(0xFFFFD54F), Color(0xFFB39DDB), Color(0xFFFFFFFF)];

  @override
  void paint(Canvas canvas, Size size) {
    // Twelve seconds across, of every forty; the first six seconds in.
    const every = 40.0, crossing = 12.0;
    final t = time.value;
    final n = ((t + every - 6) / every).floor();
    final into = (t + every - 6) % every;
    if (into > crossing) return;
    final rightward = n.isEven;
    final f = into / crossing;
    final x = rightward ? -20 + (size.width + 40) * f : size.width + 20 - (size.width + 40) * f;
    final y = size.height * (0.3 + 0.35 * ((n * 0.618) % 1)) + 30 * math.sin(f * 7) + 8 * math.sin(t * 5);
    final wing = _wings[n % _wings.length];
    final open = 0.25 + 0.75 * math.cos(t * 14).abs();
    final ink = Paint()..color = const Color(0xFF3A2E36);
    canvas
      ..save()
      ..translate(x, y)
      ..rotate(rightward ? 0.3 : -0.3);
    for (final side in const [-1.0, 1.0]) {
      canvas
        ..save()
        ..scale(side * open, 1)
        ..drawOval(const Rect.fromLTRB(0, -6, 6.5, 0.5), Paint()..color = wing)
        ..drawOval(const Rect.fromLTRB(0, -0.5, 4.5, 4.5), Paint()..color = shade(wing, -0.1))
        ..drawOval(
          const Rect.fromLTRB(0, -6, 6.5, 0.5),
          Paint()
            ..color = ink.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.6,
        )
        ..restore();
    }
    canvas
      ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-0.8, -5, 0.8, 4), const Radius.circular(0.8)), ink)
      ..restore();
  }

  @override
  bool shouldRepaint(_ButterflyPainter old) => old.time != time;
}

// ---------------------------------------------------------------------------
// Maps.

/// The colours of a season's map.
class _Land {
  const _Land({
    required this.background,
    required this.farmland,
    required this.wood,
    required this.residential,
    required this.commercial,
    required this.industrial,
    required this.institution,
    required this.cemetery,
    required this.park,
    required this.sport,
    required this.parking,
    required this.plaza,
    required this.bridge,
    required this.building,
    required this.buildingLine,
    required this.landmark,
    required this.water,
    required this.waterLine,
    required this.roads,
    required this.casings,
    required this.path,
    required this.text,
    required this.waterText,
    required this.areaText,
  });

  final Color background, farmland, wood, residential, commercial, industrial, institution, cemetery, park, sport;
  final Color parking, plaza, bridge, building, buildingLine, landmark, water, waterLine, path;

  /// Minor roads, then secondary, primary and major ones.
  final (Color, Color, Color, Color) roads, casings;
  final Color text, waterText, areaText;
}

Color _road((Color, Color, Color, Color) c, MapKind kind) => switch (kind) {
      MapKind.secondary => c.$2,
      MapKind.primary => c.$3,
      MapKind.trunk || MapKind.motorway => c.$4,
      _ => c.$1,
    };

MapStyle _seasonMap(String id, _Land l, List<PatternArt> art) {
  final layers = <MapLayer>[
    AreaLayer(const {MapKind.farmland}, fill: l.farmland),
    AreaLayer(const {MapKind.wood}, fill: l.wood, pattern: 'wood'),
    AreaLayer(const {MapKind.residential}, fill: l.residential),
    AreaLayer(const {MapKind.commercial}, fill: l.commercial),
    AreaLayer(const {MapKind.industrial}, fill: l.industrial),
    AreaLayer(const {MapKind.institution}, fill: l.institution),
    AreaLayer(const {MapKind.cemetery}, fill: l.cemetery, pattern: 'park'),
    AreaLayer(const {MapKind.park}, fill: l.park, pattern: 'park'),
    AreaLayer(const {MapKind.sport}, fill: l.sport),
    AreaLayer(const {MapKind.parking}, fill: l.parking),
    AreaLayer(const {MapKind.pedestrianArea}, fill: l.plaza, outline: l.buildingLine, outlineWidth: 0.6),
    AreaLayer(const {MapKind.water}, fill: l.water, pattern: 'water', outline: l.waterLine, outlineWidth: 0.8, outlineMinZoom: 13),
    LineLayer(const {MapKind.river}, color: l.water, width: riverWidth),
    LineLayer(const {MapKind.stream}, color: l.waterLine, width: streamWidth),
    AreaLayer(const {MapKind.bridgeArea}, fill: l.bridge),
    AreaLayer(const {MapKind.building}, fill: l.building, outline: l.buildingLine, outlineWidth: 0.6, minZoom: 14),
    AreaLayer(const {MapKind.landmark}, fill: l.landmark, outline: shade(l.buildingLine, -0.1), outlineWidth: 0.8, minZoom: 13),
    for (final (kind, width) in roadKinds)
      LineLayer({kind}, color: _road(l.casings, kind).withValues(alpha: 0.35), width: width, level: LevelFilter.tunnels),
    for (final (kind, width) in roadKinds) LineLayer({kind}, color: _road(l.casings, kind), width: width.plus(1.6)),
    LineLayer(const {MapKind.path}, color: l.path, width: pathWidth, dash: const [2.5, 2]),
    for (final (kind, width) in roadKinds) LineLayer({kind}, color: _road(l.roads, kind), width: width),
    LineLayer(const {MapKind.rail}, color: l.text.withValues(alpha: 0.5), width: railWidth, cap: StrokeCap.butt),
    LineLayer(const {MapKind.path}, color: l.path, width: pathWidth, level: LevelFilter.bridges, dash: const [2.5, 2]),
    for (final (kind, width) in roadKinds) ...[
      LineLayer({kind}, color: shade(_road(l.casings, kind), -0.15), width: width.plus(2.4), level: LevelFilter.bridges, cap: StrokeCap.butt),
      LineLayer({kind}, color: _road(l.roads, kind), width: width, level: LevelFilter.bridges),
    ],
  ];
  final halo = Colors.white.withValues(alpha: 0.9);
  return MapStyle(
    id: id,
    background: l.background,
    decor: VectorDecor(patterns: art),
    layers: layers,
    labels: {
      LabelKind.street: LabelLook(
        color: l.text,
        halo: halo,
        fontFamily: 'Nunito',
        weight: FontWeight.w600,
        size: const ZoomCurve([(15, 10), (16, 11), (17, 12), (18, 13)]).capped(13),
      ),
      LabelKind.majorRoad: LabelLook(
        color: l.text,
        halo: halo,
        fontFamily: 'Nunito',
        weight: FontWeight.w800,
        size: const ZoomCurve([(13, 10), (15, 11), (17, 12.5), (18, 13.5)]).capped(13.5),
      ),
      LabelKind.water: LabelLook(
        color: l.waterText,
        halo: halo,
        fontFamily: 'Nunito',
        italic: true,
        weight: FontWeight.w600,
        size: const ZoomCurve([(13, 11), (16, 13)]).capped(14),
      ),
      LabelKind.town: LabelLook(
        color: l.text,
        halo: halo,
        haloWidth: 2,
        fontFamily: 'Fredoka',
        weight: FontWeight.w600,
        size: const ZoomCurve([(11, 12), (13, 15), (14, 16)]).capped(17),
      ),
      LabelKind.suburb: LabelLook(
        color: l.text.withValues(alpha: 0.75),
        halo: halo,
        haloWidth: 2,
        fontFamily: 'Fredoka',
        weight: FontWeight.w500,
        letterSpacing: 1.2,
        upperCase: true,
        size: const ZoomCurve([(13, 10.5), (15, 12), (16, 13)]).capped(13),
      ),
      LabelKind.neighbourhood: LabelLook(
        color: l.text.withValues(alpha: 0.7),
        halo: halo,
        haloWidth: 2,
        fontFamily: 'Nunito',
        weight: FontWeight.w600,
        letterSpacing: 0.6,
        size: const ZoomCurve([(15, 10.5), (17, 12)]).capped(12),
      ),
      LabelKind.area: LabelLook(
        color: l.areaText,
        halo: halo,
        fontFamily: 'Nunito',
        italic: true,
        weight: FontWeight.w600,
        size: const ZoomCurve([(15, 10), (17, 11.5)]).capped(12),
      ),
    },
  );
}

const _spring = _Land(
  background: Color(0xFFF3F6EA),
  farmland: Color(0xFFE6F0CC),
  wood: Color(0xFFC4E3A8),
  residential: Color(0xFFEEEFE6),
  commercial: Color(0xFFF7E8EC),
  industrial: Color(0xFFECE6EE),
  institution: Color(0xFFF6F1DC),
  cemetery: Color(0xFFCFE6C2),
  park: Color(0xFFD3EFB8),
  sport: Color(0xFFC2E8C4),
  parking: Color(0xFFEDEDE8),
  plaza: Color(0xFFF4EDF0),
  bridge: Color(0xFFDAD6D8),
  building: Color(0xFFE9DDE3),
  buildingLine: Color(0xFFD2BCC8),
  landmark: Color(0xFFEBC9D8),
  water: Color(0xFFA9DDEE),
  waterLine: Color(0xFF7CC3DC),
  roads: (Colors.white, Color(0xFFFFF1C9), Color(0xFFFFDCE6), Color(0xFFF8C3D3)),
  casings: (Color(0xFFD3CDD0), Color(0xFFE0C98A), Color(0xFFE3A3B8), Color(0xFFD9899F)),
  path: Color(0xFFE38DA8),
  text: Color(0xFF3A3340),
  waterText: Color(0xFF2F6F93),
  areaText: Color(0xFF3F7A3A),
);

const _summer = _Land(
  background: Color(0xFFF7F0D8),
  farmland: Color(0xFFF1E3A6),
  wood: Color(0xFFA9D483),
  residential: Color(0xFFF4ECD8),
  commercial: Color(0xFFF9E3CF),
  industrial: Color(0xFFEFE4D8),
  institution: Color(0xFFF8EDC4),
  cemetery: Color(0xFFBFDB9C),
  park: Color(0xFFADE07E),
  sport: Color(0xFFA8DCA0),
  parking: Color(0xFFEFEADF),
  plaza: Color(0xFFF6E9D2),
  bridge: Color(0xFFE0D6C2),
  building: Color(0xFFF5E3C4),
  buildingLine: Color(0xFFDDB98A),
  landmark: Color(0xFFF2C77A),
  water: Color(0xFF7DD3E3),
  waterLine: Color(0xFF3FB4CC),
  roads: (Colors.white, Color(0xFFFFF5B8), Color(0xFFFFE57A), Color(0xFFFFD447)),
  casings: (Color(0xFFD8CCB6), Color(0xFFD9BC5A), Color(0xFFCFA62A), Color(0xFFC4921A)),
  path: Color(0xFFE0904A),
  text: Color(0xFF3A2E1E),
  waterText: Color(0xFF0F6F86),
  areaText: Color(0xFF3F7322),
);

const _autumn = _Land(
  background: Color(0xFFF2E8D6),
  farmland: Color(0xFFEBDDB2),
  wood: Color(0xFFE0B36A),
  residential: Color(0xFFEFE6D8),
  commercial: Color(0xFFF3E0D2),
  industrial: Color(0xFFE9E0D6),
  institution: Color(0xFFF2E7C8),
  cemetery: Color(0xFFD9C79A),
  park: Color(0xFFEACB8E),
  sport: Color(0xFFD8D29A),
  parking: Color(0xFFEAE4DA),
  plaza: Color(0xFFF1E5D6),
  bridge: Color(0xFFDCCFBF),
  building: Color(0xFFDDC5AE),
  buildingLine: Color(0xFFBF9F84),
  landmark: Color(0xFFD39A78),
  water: Color(0xFF9DBFCC),
  waterLine: Color(0xFF6F9DB0),
  roads: (Color(0xFFFFFCF5), Color(0xFFF6D9B4), Color(0xFFEDB295), Color(0xFFDE8A6E)),
  casings: (Color(0xFFCFC3B3), Color(0xFFC29A6A), Color(0xFFAE6A4C), Color(0xFF9A4632)),
  path: Color(0xFFC07850),
  text: Color(0xFF3A2A1C),
  waterText: Color(0xFF3B6378),
  areaText: Color(0xFF7A4A1A),
);

const _winter = _Land(
  background: Color(0xFFF3F7FA),
  farmland: Color(0xFFEEF3F6),
  wood: Color(0xFFDCE7E6),
  residential: Color(0xFFEDF1F5),
  commercial: Color(0xFFF0EEF4),
  industrial: Color(0xFFE9ECF1),
  institution: Color(0xFFF1F3F0),
  cemetery: Color(0xFFE1EAE6),
  park: Color(0xFFE6EFEE),
  sport: Color(0xFFE0ECEE),
  parking: Color(0xFFE9EDF1),
  plaza: Color(0xFFEDEFF6),
  bridge: Color(0xFFD5DCE4),
  building: Color(0xFFDDE5EE),
  buildingLine: Color(0xFFB9C6D4),
  landmark: Color(0xFFCFD8E6),
  water: Color(0xFFB9D9EA),
  waterLine: Color(0xFF8DB8D2),
  roads: (Colors.white, Color(0xFFE6F0F8), Color(0xFFD6E6F5), Color(0xFFC6DCF0)),
  casings: (Color(0xFFB8C4D0), Color(0xFF9FB6CC), Color(0xFF8AA8C6), Color(0xFF7896B8)),
  path: Color(0xFF8FA3B8),
  text: Color(0xFF2A3440),
  waterText: Color(0xFF2F6688),
  areaText: Color(0xFF3E6658),
);

/// Water's ripples, for patterns.
void _ripples(Canvas c, Color color) {
  final p = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.6
    ..strokeCap = StrokeCap.round;
  c
    ..drawArc(Rect.fromCenter(center: const Offset(8, 6), width: 6, height: 3), math.pi * 1.1, math.pi * 0.8, false, p)
    ..drawArc(Rect.fromCenter(center: const Offset(24, 22), width: 6, height: 3), math.pi * 1.1, math.pi * 0.8, false, p);
}

/// Round tree crowns in [colours], for woods.
void _crowns(Canvas c, List<Color> colours) {
  for (final (i, o) in const [Offset(4, 5), Offset(12, 13)].indexed) {
    final color = colours[i % colours.length];
    c
      ..drawCircle(o, 2.5, Paint()..color = color.withValues(alpha: 0.55))
      ..drawCircle(
        o,
        2.5,
        Paint()
          ..color = shade(color, -0.2).withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.5,
      );
  }
}

/// Snowy pines at [spots].
void _pines(Canvas c, List<Offset> spots) {
  final tree = Paint()..color = const Color(0xFF2E5E4A);
  final snow = Paint()..color = Colors.white;
  for (final o in spots) {
    c
      ..drawPath(Path()..addPolygon([o, o + const Offset(-2.6, 5), o + const Offset(2.6, 5)], true), tree)
      ..drawPath(Path()..addPolygon([o, o + const Offset(-1.2, 2.3), o + const Offset(1.2, 2.3)], true), snow);
  }
}

final _springArt = <PatternArt>[
  (
    'park',
    const Size(16, 16),
    (c) {
      for (final (o, color) in const [(Offset(4, 4), Color(0xFFF48FB1)), (Offset(12, 12), Color(0xFFF8BBD0)), (Offset(12, 4), Colors.white)]) {
        final petal = Paint()..color = color.withValues(alpha: 0.85);
        for (var k = 0; k < 5; k++) {
          final a = k * 2 * math.pi / 5 - math.pi / 2;
          c.drawCircle(o + Offset(math.cos(a), math.sin(a)) * 0.9, 0.75, petal);
        }
        c.drawCircle(o, 0.4, Paint()..color = const Color(0xFFFFC107));
      }
    },
  ),
  ('wood', const Size(16, 16), (c) => _crowns(c, const [Color(0xFFF8BBD0), Color(0xFF8BC34A)])),
  ('water', const Size(32, 32), (c) => _ripples(c, Colors.white.withValues(alpha: 0.6))),
];

final _summerArt = <PatternArt>[
  (
    'park',
    const Size(16, 16),
    (c) {
      final blade = Paint()
        ..color = const Color(0xFF4E8F2A).withValues(alpha: 0.5)
        ..strokeWidth = 0.5
        ..strokeCap = StrokeCap.round;
      for (final o in const [Offset(4, 6), Offset(12, 13)]) {
        c
          ..drawLine(o, o + const Offset(-0.8, -1.8), blade)
          ..drawLine(o, o + const Offset(0, -2.2), blade)
          ..drawLine(o, o + const Offset(0.8, -1.8), blade);
      }
    },
  ),
  ('wood', const Size(16, 16), (c) => _crowns(c, const [Color(0xFF5E9E36), Color(0xFF7CB342)])),
  (
    'water',
    const Size(32, 32),
    (c) {
      final glint = Paint()..color = Colors.white.withValues(alpha: 0.85);
      for (final (o, r) in const [(Offset(6, 6), 1.8), (Offset(22, 20), 1.3)]) {
        c.drawPath(
          Path()
            ..moveTo(o.dx, o.dy - r)
            ..lineTo(o.dx + r * 0.25, o.dy - r * 0.25)
            ..lineTo(o.dx + r, o.dy)
            ..lineTo(o.dx + r * 0.25, o.dy + r * 0.25)
            ..lineTo(o.dx, o.dy + r)
            ..lineTo(o.dx - r * 0.25, o.dy + r * 0.25)
            ..lineTo(o.dx - r, o.dy)
            ..lineTo(o.dx - r * 0.25, o.dy - r * 0.25)
            ..close(),
          glint,
        );
      }
    },
  ),
];

final _autumnArt = <PatternArt>[
  (
    'park',
    const Size(16, 16),
    (c) {
      for (final (o, a, color) in const [
        (Offset(4, 4), 0.6, Color(0xFFD84315)),
        (Offset(12, 11), -0.9, Color(0xFFF9A825)),
        (Offset(6, 13), 2.2, Color(0xFFEF6C00)),
      ]) {
        c
          ..save()
          ..translate(o.dx, o.dy)
          ..rotate(a)
          ..drawPath(_leafPath(3.2), Paint()..color = color.withValues(alpha: 0.75))
          ..restore();
      }
    },
  ),
  ('wood', const Size(16, 16), (c) => _crowns(c, const [Color(0xFFE07B26), Color(0xFFC0392B)])),
  ('water', const Size(32, 32), (c) => _ripples(c, Colors.white.withValues(alpha: 0.55))),
];

final _winterArt = <PatternArt>[
  ('park', const Size(32, 32), (c) => _pines(c, const [Offset(8, 6), Offset(24, 21)])),
  ('wood', const Size(16, 16), (c) => _pines(c, const [Offset(4, 3), Offset(12, 11)])),
  (
    'water',
    const Size(32, 32),
    (c) {
      final crack = Paint()
        ..color = Colors.white.withValues(alpha: 0.7)
        ..strokeWidth = 0.5
        ..style = PaintingStyle.stroke;
      c.drawPath(
        Path()
          ..moveTo(3, 6)
          ..lineTo(9, 9)
          ..lineTo(12, 15)
          ..moveTo(9, 9)
          ..lineTo(15, 7)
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

// ---------------------------------------------------------------------------
// Markers.

/// A bus seen from the side in the line's colour, its number on a plate,
/// dressed for [season] on its roof; facing the way it goes.
class _BusPainter extends CustomPainter {
  _BusPainter(this.lineRef, this.season, {required this.facingRight});

  final String lineRef;
  final Season season;
  final bool facingRight;

  static const design = Size(72, 40);

  /// Where the wheels are across; they turn round a point 34 down.
  static const _wheels = [17.0, 56.0];

  @override
  void paint(Canvas canvas, Size size) {
    final w = design.width;
    canvas
      ..save()
      ..scale(size.width / w, size.height / design.height);
    final art = _arts[season]!;
    final color = LineColors.of(lineRef);
    final ink = Paint()
      ..color = art.ink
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
    canvas.drawOval(const Rect.fromLTRB(6, 35, 68, 39.5), Paint()..color = Colors.black.withValues(alpha: 0.2));
    final body = RRect.fromRectAndCorners(
      const Rect.fromLTRB(3, 12, 69, 34),
      topLeft: const Radius.circular(7),
      bottomLeft: const Radius.circular(4),
      topRight: const Radius.circular(4),
      bottomRight: const Radius.circular(3),
    );
    canvas
      ..drawRRect(body, Paint()..color = color)
      ..drawRRect(
        body,
        Paint()
          ..shader = ui.Gradient.linear(const Offset(0, 12), const Offset(0, 34), [Colors.white.withValues(alpha: 0.3), Colors.transparent, Colors.black.withValues(alpha: 0.12)], [0, 0.5, 1]),
      )
      ..drawRRect(body, ink);
    final glass = Paint()..color = const Color(0xFFDDF0FA);
    final frame = Paint()
      ..color = art.ink.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    final windows = [
      RRect.fromLTRBR(5.5, 14.5, 13, 24, const Radius.circular(2.5)),
      for (var x = 16.0; x < 64; x += 12) RRect.fromLTRBR(x, 14.5, x + 9, 21.5, const Radius.circular(1.5)),
    ];
    for (final r in windows) {
      canvas
        ..drawRRect(r, glass)
        ..drawRRect(r, frame);
    }
    canvas.drawOval(const Rect.fromLTRB(3.5, 27, 7, 30), Paint()..color = const Color(0xFFFFE082));
    // The tyres; their hubs are [_WheelsPainter]'s.
    for (final cx in _wheels) {
      canvas.drawCircle(Offset(cx, 34), 5.2, Paint()..color = const Color(0xFF2B2B2B));
    }
    _roof(canvas, art);
    canvas.restore();

    // The number on a plate, never mirrored.
    final plate = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(facingRight ? w - 40 : 40, 25), width: 24, height: 12.5), const Radius.circular(6));
    canvas
      ..drawRRect(plate, Paint()..color = Colors.white)
      ..drawRRect(plate, ink..strokeWidth = 0.9);
    paintCentredText(
      canvas,
      lineRef,
      plate.center + const Offset(0, 0.3),
      TextStyle(fontFamily: 'Fredoka', fontWeight: FontWeight.w600, fontSize: 11, color: art.ink),
      maxWidth: 21,
    );
    canvas.restore();
  }

  /// What the season puts on the roof.
  void _roof(Canvas canvas, _Art art) {
    switch (season) {
      case Season.spring:
        final leaf = Paint()..color = const Color(0xFF7CB342);
        for (final (i, x) in const [12.0, 24.0, 36.0, 48.0, 60.0].indexed) {
          canvas.drawOval(Rect.fromCenter(center: Offset(x + 5.5, 11), width: 5, height: 2.2), leaf);
          final petal = Paint()..color = i.isEven ? const Color(0xFFF48FB1) : Colors.white;
          for (var k = 0; k < 5; k++) {
            final a = k * 2 * math.pi / 5 - math.pi / 2;
            canvas.drawCircle(Offset(x, 9) + Offset(math.cos(a), math.sin(a)) * 2, 1.7, petal);
          }
          canvas.drawCircle(Offset(x, 9), 1.1, Paint()..color = const Color(0xFFFFC107));
        }
      case Season.summer:
        final rack = Paint()
          ..color = art.ink
          ..strokeWidth = 1.2;
        canvas
          ..drawLine(const Offset(20, 12), const Offset(20, 8), rack)
          ..drawLine(const Offset(52, 12), const Offset(52, 8), rack);
        final board = Path()
          ..moveTo(6, 6.5)
          ..quadraticBezierTo(10, 3, 22, 3)
          ..lineTo(62, 3.5)
          ..quadraticBezierTo(67, 4.5, 67, 6.5)
          ..quadraticBezierTo(67, 8.5, 62, 9)
          ..lineTo(22, 9.5)
          ..quadraticBezierTo(10, 10, 6, 6.5)
          ..close();
        canvas
          ..drawPath(board, Paint()..color = const Color(0xFF26C6DA))
          ..drawLine(const Offset(10, 6.4), const Offset(65, 6.3), Paint()
            ..color = const Color(0xFFFFD54F)
            ..strokeWidth = 1.6)
          ..drawPath(board, Paint()
            ..color = art.ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.9);
      case Season.autumn:
        for (final (x, a, color) in const [
          (12.0, 1.35, Color(0xFFD84315)),
          (27.0, -1.45, Color(0xFFF9A825)),
          (43.0, 1.65, Color(0xFFEF6C00)),
          (58.0, -1.3, Color(0xFF8D6E63)),
        ]) {
          canvas
            ..save()
            ..translate(x, 10)
            ..rotate(a)
            ..drawPath(_leafPath(8), Paint()..color = color)
            ..drawLine(const Offset(0, -2.5), const Offset(0, 4.5), Paint()
              ..color = shade(color, -0.25)
              ..strokeWidth = 0.7)
            ..restore();
        }
      case Season.winter:
        final snow = Path()
          ..moveTo(3, 14)
          ..cubicTo(3, 8, 8, 6, 14, 8)
          ..cubicTo(20, 5, 28, 6, 32, 8)
          ..cubicTo(38, 5, 47, 6, 50, 8)
          ..cubicTo(56, 5, 66, 6, 69, 10)
          ..lineTo(69, 14)
          ..close();
        final icicles = Path();
        for (final x in const [9.0, 24.0, 44.0, 63.0]) {
          icicles.addPolygon([Offset(x - 1.5, 13.5), Offset(x + 1.5, 13.5), Offset(x, 17.5)], true);
        }
        canvas
          ..drawPath(icicles, Paint()..color = const Color(0xFFE3F2FD))
          ..drawPath(snow, Paint()..color = Colors.white)
          ..drawPath(snow, Paint()
            ..color = const Color(0xFF9FB6CC)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8);
    }
  }

  @override
  bool shouldRepaint(_BusPainter old) => old.lineRef != lineRef || old.season != season || old.facingRight != facingRight;
}

/// A bus's hubs turning.
class _WheelsPainter extends PartsPainter {
  _WheelsPainter(super.time, {required super.facingRight, required super.phase}) : super(design: _BusPainter.design);

  @override
  void paintParts(Canvas canvas, double t) {
    final hub = Paint()..color = const Color(0xFFBDBDBD);
    final spoke = Paint()
      ..color = const Color(0xFF5A5A5A)
      ..strokeWidth = 0.8
      ..strokeCap = StrokeCap.round;
    // Rolling forwards: anticlockwise, facing left.
    final a = -t * 3;
    for (final cx in _BusPainter._wheels) {
      final c = Offset(cx, 34);
      canvas.drawCircle(c, 2.6, hub);
      for (var k = 0; k < 3; k++) {
        final d = Offset(math.cos(a + k * 2 * math.pi / 3), math.sin(a + k * 2 * math.pi / 3));
        canvas.drawLine(c + d * 0.6, c + d * 2.4, spoke);
      }
    }
  }
}

/// A stop shaped for the season: a flower, a sun, a leaf or a snowflake;
/// white edged in [color], or in that colour when selected.
class _StopPainter extends CustomPainter {
  _StopPainter(this.season, {required this.color, required this.selected});

  final Season season;
  final Color color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final s = size.shortestSide;
    final r = s / 2 - 1;
    final fill = Paint()..color = selected ? color : Colors.white;
    final edge = Paint()
      ..color = selected ? Colors.white : color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s > 18 ? 1.6 : 1.3
      ..strokeJoin = StrokeJoin.round;
    final mark = Paint()
      ..color = selected ? Colors.white : color
      ..strokeWidth = s > 18 ? 1.4 : 1.1
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(c, r, Paint()
      ..color = Colors.black.withValues(alpha: 0.2)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
    switch (season) {
      case Season.spring:
        final petals = Path();
        for (var k = 0; k < 5; k++) {
          final a = k * 2 * math.pi / 5 - math.pi / 2;
          petals.addOval(Rect.fromCircle(center: c + Offset(math.cos(a), math.sin(a)) * r * 0.5, radius: r * 0.48));
        }
        canvas
          ..drawPath(petals, Paint()..color = color)
          ..drawPath(petals, edge..color = selected ? Colors.white : color);
        if (!selected) {
          for (var k = 0; k < 5; k++) {
            final a = k * 2 * math.pi / 5 - math.pi / 2;
            canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * r * 0.5, r * 0.3, Paint()..color = Colors.white);
          }
        }
        canvas
          ..drawCircle(c, r * 0.3, Paint()..color = const Color(0xFFFFC107))
          ..drawCircle(c, r * 0.3, Paint()
            ..color = shade(color, -0.1)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.7);
      case Season.summer:
        final rays = Path();
        for (var k = 0; k < 8; k++) {
          final a = k * math.pi / 4;
          Offset at(double d, double da) => c + Offset(math.cos(a + da), math.sin(a + da)) * d;
          rays.addPolygon([at(r * 0.55, -0.32), at(r * 1.02, 0), at(r * 0.55, 0.32)], true);
        }
        canvas
          ..drawPath(rays, Paint()..color = color)
          ..drawCircle(c, r * 0.62, fill)
          ..drawCircle(c, r * 0.62, edge..color = color);
        if (selected) canvas.drawCircle(c, r * 0.22, Paint()..color = Colors.white);
      case Season.autumn:
        canvas
          ..save()
          ..translate(c.dx, c.dy)
          ..rotate(-math.pi / 4);
        final leaf = _leafPath(s * 0.98);
        canvas
          ..drawPath(leaf, fill)
          ..drawPath(leaf, edge)
          ..drawLine(Offset(0, -s * 0.3), Offset(0, s * 0.42), mark)
          ..restore();
      case Season.winter:
        canvas
          ..drawCircle(c, r, fill)
          ..drawCircle(c, r, edge);
        for (var k = 0; k < 3; k++) {
          final a = k * math.pi / 3 + math.pi / 2;
          final d = Offset(math.cos(a), math.sin(a)) * r * 0.62;
          canvas.drawLine(c - d, c + d, mark);
        }
    }
  }

  @override
  bool shouldRepaint(_StopPainter old) => old.season != season || old.color != color || old.selected != selected;
}

/// The season's surprise in Plaza Mayor ([SeasonsLook.plazaMayor]), 100
/// units square.
class _PlazaPainter extends PartsPainter {
  _PlazaPainter(super.time, this.season) : super(design: const Size.square(100), tag: season);

  final Season season;

  Color get _ink => _arts[season]!.ink;

  /// [glyph] [height] high, standing on [foot] (its bottom middle), filled
  /// with [top] above [split] (a fraction of its height) and [bottom]
  /// below; mirrored when [mirror].
  void _twoTone(Canvas canvas, Glyph glyph, Offset foot, double height, Color top, Color bottom, double split, {bool mirror = false}) {
    final width = glyph.width * height / glyph.height;
    final at = foot - Offset(width / 2, height);
    final cut = at.dy + height * split;
    for (final (rect, fill) in [(Rect.fromLTRB(-50, -50, 150, cut), top), (Rect.fromLTRB(-50, cut, 150, 150), bottom)]) {
      canvas
        ..save()
        ..clipRect(rect);
      glyph.paint(canvas, at, height, fill: fill, line: _ink, mirror: mirror);
      canvas.restore();
    }
  }

  @override
  void paintParts(Canvas canvas, double t) {
    switch (season) {
      case Season.spring:
        _spring(canvas, t);
      case Season.summer:
        _summer(canvas, t);
      case Season.autumn:
        _autumn(canvas, t);
      case Season.winter:
        _winter(canvas, t);
    }
  }

  static const _tulips = [
    (40.0, 84.0, 40.0, Color(0xFFF48FB1)),
    (64.0, 84.0, 38.0, Color(0xFFB39DDB)),
    (27.0, 88.0, 34.0, Color(0xFFE53950)),
    (52.0, 89.0, 44.0, Color(0xFFFFD54F)),
    (75.0, 89.0, 33.0, Color(0xFFFF8A50)),
  ];

  /// A flowerbed of tulips swaying, a bee looping over them.
  void _spring(Canvas canvas, double t) {
    canvas
      ..drawOval(Rect.fromCenter(center: const Offset(50, 86), width: 84, height: 20), Paint()..color = const Color(0xFF7CB342))
      ..drawOval(Rect.fromCenter(center: const Offset(50, 87), width: 72, height: 13), Paint()..color = const Color(0xFF7A5A3C));
    for (final (i, (x, y, height, color)) in _tulips.indexed) {
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(0.09 * math.sin(t * 1.3 + i * 1.1))
        ..translate(-x, -y);
      _twoTone(canvas, glyphs.tulip, Offset(x, y), height, color, const Color(0xFF66BB6A), 0.56);
      canvas.restore();
    }
    // The bee, in a figure of eight, wings a blur.
    final bee = Offset(50 + 30 * math.sin(t * 0.7), 30 + 9 * math.sin(t * 1.4));
    final right = math.cos(t * 0.7) > 0;
    canvas
      ..save()
      ..translate(bee.dx, bee.dy)
      ..scale(right ? 1.5 : -1.5, 1.5)
      ..drawOval(Rect.fromCenter(center: Offset(-0.5, -2.6 + 0.6 * math.sin(t * 40)), width: 3.6, height: 4.4), Paint()..color = Colors.white.withValues(alpha: 0.75))
      ..drawOval(Rect.fromCenter(center: Offset.zero, width: 7, height: 4.6), Paint()..color = const Color(0xFFFFC928));
    final stripe = Paint()
      ..color = _ink
      ..strokeWidth = 1;
    canvas
      ..drawLine(const Offset(-1.2, -2), const Offset(-1.2, 2), stripe)
      ..drawLine(const Offset(1, -2.1), const Offset(1, 2.1), stripe)
      ..restore();
  }

  /// A beach umbrella in the sand, a ball bouncing beside it.
  void _summer(Canvas canvas, double t) {
    canvas
      ..save()
      ..translate(42, 90)
      ..rotate(0.03 * math.sin(t * 0.9))
      ..translate(-42, -90);
    _twoTone(canvas, glyphs.parasol, const Offset(42, 92), 70, const Color(0xFFFF7043), const Color(0xFFF4D58D), 0.58);
    canvas.restore();
    // The ball, bouncing: high, slow at the top; its shadow shrinking.
    final h = 18 * math.sin(t * 2.4).abs();
    const r = 8.5;
    canvas.drawOval(Rect.fromCenter(center: const Offset(81, 92), width: 18 - h * 0.3, height: 3.5 - h * 0.08), Paint()..color = _ink.withValues(alpha: 0.25));
    final c = Offset(81, 92 - r - h);
    const colours = [Color(0xFFE53935), Colors.white, Color(0xFF1E88E5), Colors.white, Color(0xFFFDD835), Colors.white];
    final rect = Rect.fromCircle(center: c, radius: r);
    for (final (i, colour) in colours.indexed) {
      canvas.drawArc(rect, t * 2 + i * math.pi / 3, math.pi / 3, true, Paint()..color = colour);
    }
    canvas
      ..drawCircle(c, r, Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9)
      ..drawCircle(c + const Offset(-2.4, -2.4), 1.6, Paint()..color = Colors.white.withValues(alpha: 0.7));
  }

  static const _pile = [
    (64.0, 90.0, 1.2, 0),
    (73.0, 88.0, -0.6, 1),
    (83.0, 90.0, 0.4, 2),
    (91.0, 88.0, 1.9, 2),
    (68.0, 83.0, 2.2, 3),
    (78.0, 82.0, -1.6, 0),
    (87.0, 83.0, 2.6, 1),
    (73.0, 76.0, 0.9, 1),
    (82.0, 75.0, -2.4, 0),
    (78.0, 70.0, 0.2, 2),
  ];

  /// A hedgehog pottering to and fro by a pile of leaves, one leaf stuck
  /// on its spines.
  void _autumn(Canvas canvas, double t) {
    canvas.drawOval(Rect.fromCenter(center: const Offset(52, 92), width: 90, height: 9), Paint()..color = _ink.withValues(alpha: 0.15));
    for (final (x, y, turn, colour) in _pile) {
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(turn)
        ..drawPath(_leafPath(17), Paint()..color = _leafColours[colour])
        ..drawLine(const Offset(0, -6), const Offset(0, 8.5), Paint()
          ..color = shade(_leafColours[colour], -0.2)
          ..strokeWidth = 0.7)
        ..restore();
    }
    // Ambling over and back, stopping to sniff at each end.
    final walk = math.sin(t * 0.45);
    final x = 32 + 12 * (walk.clamp(-0.8, 0.8) / 0.8);
    final moving = walk.abs() < 0.8;
    final right = math.cos(t * 0.45) > 0;
    final bob = moving ? 0.8 * math.sin(t * 9).abs() : 0.0;
    final glyph = glyphs.hedgehog;
    const height = 38.0;
    final width = glyph.width * height / glyph.height;
    final at = Offset(x - width / 2, 92 - height - bob);
    glyph.paint(canvas, at, height, fill: const Color(0xFFD9B88A), line: _ink, mirror: right);
    // The leaf on its back.
    final back = at + Offset(width * (right ? 0.38 : 0.62), height * 0.18);
    canvas
      ..save()
      ..translate(back.dx, back.dy)
      ..rotate(right ? -0.7 : 0.7)
      ..drawPath(_leafPath(11), Paint()..color = _leafColours[0])
      ..restore();
  }

  /// A penguin skating round an ice rink, leaving a trail.
  void _winter(Canvas canvas, double t) {
    const centre = Offset(50, 78);
    final rink = Rect.fromCenter(center: centre, width: 88, height: 30);
    canvas
      ..drawOval(rink.inflate(2).shift(const Offset(0, 1.5)), Paint()..color = const Color(0xFF6F93AD))
      ..drawOval(rink, Paint()..color = Colors.white)
      ..drawOval(
        rink.deflate(3.5),
        Paint()..shader = ui.Gradient.linear(rink.topCenter, rink.bottomCenter, [const Color(0xFFB4DAF2), const Color(0xFFE3F3FC)]),
      );
    final scratch = Paint()
      ..color = const Color(0xFFB8D8EC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;
    for (final (dx, dy, w) in const [(-14.0, 4.0, 30.0), (12.0, -3.0, 26.0), (2.0, 6.0, 38.0)]) {
      canvas.drawArc(Rect.fromCenter(center: centre + Offset(dx, dy), width: w, height: w * 0.25), 3.6, 2.2, false, scratch);
    }
    // Round and round, anticlockwise on the screen.
    const ax = 26.0, ay = 7.0;
    final a = -t * 0.9;
    Offset on(double angle) => centre + Offset(ax * math.cos(angle), ay * math.sin(angle));
    // Its trail, fading behind it.
    for (var k = 0; k < 8; k++) {
      canvas.drawLine(on(a + k * 0.1), on(a + (k + 1) * 0.1), Paint()
        ..color = Colors.white.withValues(alpha: 0.9 * (1 - k / 8))
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round);
    }
    final feet = on(a);
    // Heading right along the front of the rink, left along the back,
    // smaller there.
    final right = math.sin(a) > 0;
    final scale = 0.9 + 0.1 * math.sin(a);
    final glyph = glyphs.penguin;
    final height = 40 * scale;
    final width = glyph.width * height / glyph.height;
    canvas
      ..save()
      ..translate(feet.dx, feet.dy)
      ..scale(right ? -1 : 1, 1)
      ..rotate(-0.14);
    glyph.paint(canvas, Offset(-width / 2, -height), height, fill: Colors.white, line: _ink);
    canvas.restore();
    // Glints on the ice.
    for (final (i, spot) in const [Offset(24, 76), Offset(72, 85)].indexed) {
      final on = math.max(0.0, math.sin(t * 1.7 + i * 2.5));
      final ray = Paint()
        ..color = Colors.white.withValues(alpha: on)
        ..strokeWidth = 0.8;
      canvas
        ..drawLine(spot - Offset(3 * on, 0), spot + Offset(3 * on, 0), ray)
        ..drawLine(spot - Offset(0, 3 * on), spot + Offset(0, 3 * on), ray);
    }
  }
}
