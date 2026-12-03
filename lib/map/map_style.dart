import 'dart:math' as math;
import 'dart:ui';

import 'city_map.dart';

/// A size that changes with the zoom: given at some zoom levels, growing
/// geometrically in between, doubling per level past the last one (as the
/// map itself does), and absent (0) before the first.
class ZoomCurve {
  const ZoomCurve(this.stops);

  /// Zoom level to size, in increasing zoom order.
  final List<(int, double)> stops;

  double at(int z) {
    if (stops.isEmpty || z < stops.first.$1) return 0;
    for (var i = 0; i < stops.length - 1; i++) {
      final (z0, a) = stops[i];
      final (z1, b) = stops[i + 1];
      if (z <= z1) return a == 0 ? b * (z - z0) / (z1 - z0) : a * math.pow(b / a, (z - z0) / (z1 - z0));
    }
    final (zl, last) = stops.last;
    return last * math.pow(2, z - zl);
  }

  /// This curve plus [extra] at every zoom it shows at (a road's casing).
  ZoomCurve plus(double extra) => ZoomCurve([for (final (z, w) in stops) (z, w + extra)]);

  /// The same sizes, but no bigger than [max] (text).
  ZoomCurve capped(double max) => _Capped(this, max);

  /// The same sizes, but only from [zoom] on.
  ZoomCurve from(int zoom) => ZoomCurve([(zoom, at(zoom)), ...stops.where((s) => s.$1 > zoom)]);
}

class _Capped extends ZoomCurve {
  _Capped(this.curve, this.max) : super(curve.stops);
  final ZoomCurve curve;
  final double max;

  @override
  double at(int z) => math.min(curve.at(z), max);
}

/// One drawing step of a [MapStyle]: features of some kinds, drawn the same
/// way.
sealed class MapLayer {
  const MapLayer(this.kinds);
  final Set<MapKind> kinds;
}

/// Filled areas, optionally patterned and outlined.
class AreaLayer extends MapLayer {
  const AreaLayer(
    super.kinds, {
    this.fill,
    this.pattern,
    this.outline,
    this.outlineWidth = 1,
    this.outlineMinZoom = 15,
    this.outlineBlur = 0,
    this.minZoom = 0,
  });

  /// Null leaves the inside unpainted (an outline only).
  final Color? fill;

  /// A [MapDecor.pattern] painted over the fill.
  final String? pattern;
  final Color? outline;
  final double outlineWidth;
  final int outlineMinZoom;

  /// Blurs the outline this much (a glow); 0 keeps it sharp.
  final double outlineBlur;
  final int minZoom;
}

/// Which lines a [LineLayer] takes, by the bridge and tunnel flags.
enum LevelFilter { ground, bridges, tunnels }

/// Lines of a given width and colour.
class LineLayer extends MapLayer {
  const LineLayer(
    super.kinds, {
    required this.color,
    required this.width,
    this.level = LevelFilter.ground,
    this.cap = StrokeCap.round,
    this.dash,
    this.dashOffset = 0,
    this.blur = 0,
  });

  final Color color;
  final ZoomCurve width;
  final LevelFilter level;
  final StrokeCap cap;

  /// Dash and gap lengths in pixels, repeating; null for a solid line.
  final List<double>? dash;

  /// How far along the [dash] pattern lines start: lines dashed alike but
  /// offset take turns (fairy lights in three colours).
  final double dashOffset;

  /// Blurs the line this much (a glow); 0 keeps it sharp.
  final double blur;
}

/// How names of one kind look.
class LabelLook {
  const LabelLook({
    required this.color,
    required this.halo,
    required this.size,
    this.haloWidth = 1.6,
    this.weight = FontWeight.normal,
    this.italic = false,
    this.letterSpacing = 0,
    this.upperCase = false,
    this.fontFamily,
    this.haloBlur = 0,
  });

  final Color color, halo;

  /// Font size by zoom; 0 hides the name at that zoom.
  final ZoomCurve size;
  final double haloWidth;

  /// Blurs the halo this much, so it glows; 0 keeps it sharp.
  final double haloBlur;
  final FontWeight weight;
  final bool italic;
  final double letterSpacing;
  final bool upperCase;
  final String? fontFamily;
}

/// How the offline map looks: its colours, line widths and the order things
/// are drawn in, and its names. Themes bring their own.
class MapStyle {
  const MapStyle({
    required this.id,
    required this.background,
    required this.layers,
    required this.labels,
    this.wobble = 0,
    this.pixel = 0,
    this.decor,
  });

  /// Distinguishes rendered tiles between styles.
  final String id;
  final Color background;
  final List<MapLayer> layers;
  final Map<LabelKind, LabelLook> labels;

  /// How far, in pixels, lines stray from their path, as if drawn by hand
  /// (0: exact).
  final double wobble;

  /// Draws the map in square blocks this many pixels wide, as pixel art,
  /// with sharp names on top. It must divide the tile size (256); 0 draws
  /// smoothly. Such styles' [MapDecor] patterns and drawing work in blocks
  /// too.
  final double pixel;

  /// Textures and extra drawing, for styles that need them.
  final MapDecor? decor;

  static MapStyle classic(Brightness brightness) => brightness == Brightness.dark ? _classicDark : _classicLight;
}

/// What a style draws besides features: fill patterns, and anything over
/// each tile (a paper texture...). Positions are tile pixels, [tileSize]
/// wide, so what's drawn must line up from one tile to the next.
abstract class MapDecor {
  /// Makes the images it needs; tiles wait for it.
  Future<void> prepare();

  /// The fill pattern called [name], once prepared.
  Shader? pattern(String name);

  /// Paints on tile [tx], [ty] at zoom [z] after its background, before
  /// anything else.
  void paintUnder(Canvas canvas, int z, int tx, int ty) {}

  /// Paints over tile [tx], [ty] at zoom [z], under the names.
  void paintOver(Canvas canvas, int z, int tx, int ty) {}
}

// ---------------------------------------------------------------------------
// Classic: close to OpenStreetMap's own map, which the app used before. Its
// line widths are shared, so other styles' roads have room for the names.

const motorwayWidth = ZoomCurve([(10, 1.5), (12, 3), (14, 7), (16, 12), (18, 22)]);
const primaryWidth = ZoomCurve([(10, 1), (12, 2.5), (14, 6), (16, 11), (18, 20)]);
const secondaryWidth = ZoomCurve([(11, 0.8), (12, 2), (14, 5.5), (16, 10), (18, 19)]);
const tertiaryWidth = ZoomCurve([(12, 0.8), (13, 2), (14, 4.5), (16, 9), (18, 17)]);
const streetWidth = ZoomCurve([(13, 0.6), (14, 2.2), (16, 7), (18, 15)]);
const serviceWidth = ZoomCurve([(14, 0.8), (16, 3.5), (18, 8)]);
const pedestrianWidth = ZoomCurve([(14, 1.2), (16, 5), (18, 12)]);
const pathWidth = ZoomCurve([(15, 0.7), (17, 1.2), (18, 1.8)]);
const railWidth = ZoomCurve([(11, 0.8), (14, 1.5), (18, 3)]);
const riverWidth = ZoomCurve([(10, 1.2), (14, 3.5), (18, 9)]);
const streamWidth = ZoomCurve([(13, 0.6), (15, 1.5), (18, 3)]);

/// Road kinds from minor to major, with their widths.
const roadKinds = <(MapKind, ZoomCurve)>[
  (MapKind.service, serviceWidth),
  (MapKind.pedestrian, pedestrianWidth),
  (MapKind.street, streetWidth),
  (MapKind.tertiary, tertiaryWidth),
  (MapKind.secondary, secondaryWidth),
  (MapKind.primary, primaryWidth),
  (MapKind.trunk, motorwayWidth),
  (MapKind.motorway, motorwayWidth),
];

class _Palette {
  const _Palette({
    required this.background,
    required this.areas,
    required this.building,
    required this.buildingOutline,
    required this.landmark,
    required this.water,
    required this.roads,
    required this.casings,
    required this.bridgeCasing,
    required this.path,
    required this.rail,
    required this.text,
    required this.halo,
    required this.waterText,
    required this.areaText,
    required this.placeText,
  });

  final Color background;
  final Map<MapKind, Color> areas;
  final Color building, buildingOutline, landmark, water;
  final Map<MapKind, Color> roads, casings;
  final Color bridgeCasing, path, rail;
  final Color text, halo, waterText, areaText, placeText;
}

MapStyle _classic(String id, _Palette p) {
  final layers = <MapLayer>[
    for (final kind in [
      MapKind.farmland,
      MapKind.wood,
      MapKind.residential,
      MapKind.commercial,
      MapKind.industrial,
      MapKind.institution,
      MapKind.cemetery,
      MapKind.park,
      MapKind.sport,
      MapKind.parking,
      MapKind.pedestrianArea,
    ])
      AreaLayer({kind}, fill: p.areas[kind]!),
    AreaLayer(const {MapKind.water}, fill: p.water),
    LineLayer(const {MapKind.river}, color: p.water, width: riverWidth),
    LineLayer(const {MapKind.stream}, color: p.water, width: streamWidth),
    AreaLayer(const {MapKind.bridgeArea}, fill: p.areas[MapKind.bridgeArea]!),
    AreaLayer(const {MapKind.building}, fill: p.building, outline: p.buildingOutline, outlineWidth: 0.6, minZoom: 14),
    AreaLayer(const {MapKind.landmark}, fill: p.landmark, outline: p.buildingOutline, outlineWidth: 0.6, minZoom: 13),
    // Tunnels: faint, under everything else.
    for (final (kind, width) in roadKinds)
      LineLayer({kind}, color: p.casings[kind]!.withValues(alpha: 0.35), width: width, level: LevelFilter.tunnels),
    // Ground level: all casings, then all fills, minor roads first.
    for (final (kind, width) in roadKinds) LineLayer({kind}, color: p.casings[kind]!, width: width.plus(1.6)),
    LineLayer(const {MapKind.path}, color: p.path, width: pathWidth),
    for (final (kind, width) in roadKinds) LineLayer({kind}, color: p.roads[kind]!, width: width),
    LineLayer(const {MapKind.rail}, color: p.rail, width: railWidth, cap: StrokeCap.butt),
    // Bridges on top, each with a darker casing.
    LineLayer(const {MapKind.path}, color: p.bridgeCasing, width: pathWidth.plus(2), level: LevelFilter.bridges),
    LineLayer(const {MapKind.path}, color: p.path, width: pathWidth, level: LevelFilter.bridges),
    for (final (kind, width) in roadKinds) ...[
      LineLayer({kind}, color: p.bridgeCasing, width: width.plus(2.4), level: LevelFilter.bridges, cap: StrokeCap.butt),
      LineLayer({kind}, color: p.roads[kind]!, width: width, level: LevelFilter.bridges),
    ],
    LineLayer(const {MapKind.rail}, color: p.rail, width: railWidth.plus(1), level: LevelFilter.bridges, cap: StrokeCap.butt),
  ];
  return MapStyle(
    id: id,
    background: p.background,
    layers: layers,
    labels: {
      LabelKind.street: LabelLook(color: p.text, halo: p.halo, size: const ZoomCurve([(15, 10), (16, 11), (17, 12), (18, 13)]).capped(13)),
      LabelKind.majorRoad: LabelLook(
        color: p.text,
        halo: p.halo,
        weight: FontWeight.w500,
        size: const ZoomCurve([(13, 10), (15, 11), (17, 12.5), (18, 13.5)]).capped(13.5),
      ),
      LabelKind.water: LabelLook(color: p.waterText, halo: p.halo, italic: true, size: const ZoomCurve([(13, 11), (16, 13)]).capped(14)),
      LabelKind.town: LabelLook(color: p.placeText, halo: p.halo, haloWidth: 2, weight: FontWeight.w600, size: const ZoomCurve([(11, 12), (13, 15), (14, 16)]).capped(17)),
      LabelKind.suburb: LabelLook(
        color: p.placeText.withValues(alpha: 0.75),
        halo: p.halo,
        haloWidth: 2,
        weight: FontWeight.w500,
        letterSpacing: 1.2,
        upperCase: true,
        size: const ZoomCurve([(13, 10.5), (15, 12), (16, 13)]).capped(13),
      ),
      LabelKind.neighbourhood: LabelLook(
        color: p.placeText.withValues(alpha: 0.7),
        halo: p.halo,
        haloWidth: 2,
        letterSpacing: 0.6,
        size: const ZoomCurve([(15, 10.5), (17, 12)]).capped(12),
      ),
      LabelKind.area: LabelLook(color: p.areaText, halo: p.halo, italic: true, size: const ZoomCurve([(15, 10), (17, 11.5)]).capped(12)),
    },
  );
}

final _classicLight = _classic(
  'classic-light',
  const _Palette(
    background: Color(0xfff2efe9),
    areas: {
      MapKind.farmland: Color(0xffeef0d5),
      MapKind.wood: Color(0xffc5dcb4),
      MapKind.residential: Color(0xffe6e3df),
      MapKind.commercial: Color(0xfff4e1df),
      MapKind.industrial: Color(0xffebdfe8),
      MapKind.institution: Color(0xfff7f3d8),
      MapKind.cemetery: Color(0xffb9d4bd),
      MapKind.park: Color(0xffcdf2c9),
      MapKind.sport: Color(0xffb5e6cf),
      MapKind.parking: Color(0xffeceaea),
      MapKind.pedestrianArea: Color(0xffe2e1ea),
      MapKind.bridgeArea: Color(0xffd0cdcb),
    },
    building: Color(0xffd9d0c9),
    buildingOutline: Color(0xffc4b6ab),
    landmark: Color(0xffcdbba6),
    water: Color(0xffaad3df),
    roads: {
      MapKind.service: Color(0xffffffff),
      MapKind.pedestrian: Color(0xffededf2),
      MapKind.street: Color(0xffffffff),
      MapKind.tertiary: Color(0xffffffff),
      MapKind.secondary: Color(0xfff7fabf),
      MapKind.primary: Color(0xfffcd6a4),
      MapKind.trunk: Color(0xfff9b29c),
      MapKind.motorway: Color(0xffe892a2),
    },
    casings: {
      MapKind.service: Color(0xffc8c4c0),
      MapKind.pedestrian: Color(0xffb5b3c2),
      MapKind.street: Color(0xffc8c4c0),
      MapKind.tertiary: Color(0xffa8a39e),
      MapKind.secondary: Color(0xffa6ad62),
      MapKind.primary: Color(0xffc9965a),
      MapKind.trunk: Color(0xffc77a62),
      MapKind.motorway: Color(0xffc24e6a),
    },
    bridgeCasing: Color(0xff8a837d),
    path: Color(0xfff0a08f),
    rail: Color(0xff8c8c8c),
    text: Color(0xff2b2b2b),
    halo: Color(0xffffffff),
    waterText: Color(0xff3f6f9a),
    areaText: Color(0xff3d6b3d),
    placeText: Color(0xff1e1e1e),
  ),
);

final _classicDark = _classic(
  'classic-dark',
  const _Palette(
    background: Color(0xff1d1f23),
    areas: {
      MapKind.farmland: Color(0xff22251f),
      MapKind.wood: Color(0xff1f3125),
      MapKind.residential: Color(0xff25272b),
      MapKind.commercial: Color(0xff2e2628),
      MapKind.industrial: Color(0xff2a262e),
      MapKind.institution: Color(0xff2c2b22),
      MapKind.cemetery: Color(0xff23332a),
      MapKind.park: Color(0xff1f3427),
      MapKind.sport: Color(0xff1f3a31),
      MapKind.parking: Color(0xff2a2b2f),
      MapKind.pedestrianArea: Color(0xff2d2d35),
      MapKind.bridgeArea: Color(0xff34353a),
    },
    building: Color(0xff34363b),
    buildingOutline: Color(0xff44464d),
    landmark: Color(0xff45403a),
    water: Color(0xff1b3747),
    roads: {
      MapKind.service: Color(0xff3c3e44),
      MapKind.pedestrian: Color(0xff3a3a44),
      MapKind.street: Color(0xff46484f),
      MapKind.tertiary: Color(0xff4d4f56),
      MapKind.secondary: Color(0xff626446),
      MapKind.primary: Color(0xff74643f),
      MapKind.trunk: Color(0xff7a5546),
      MapKind.motorway: Color(0xff7d4552),
    },
    casings: {
      MapKind.service: Color(0xff2a2b30),
      MapKind.pedestrian: Color(0xff2a2a32),
      MapKind.street: Color(0xff2a2b30),
      MapKind.tertiary: Color(0xff2a2b30),
      MapKind.secondary: Color(0xff3d3e2c),
      MapKind.primary: Color(0xff4a3f28),
      MapKind.trunk: Color(0xff4d362c),
      MapKind.motorway: Color(0xff502c35),
    },
    bridgeCasing: Color(0xff121316),
    path: Color(0xff7d544b),
    rail: Color(0xff6c6c72),
    text: Color(0xffdedede),
    halo: Color(0xcc111215),
    waterText: Color(0xff86b2d6),
    areaText: Color(0xff8fbf8f),
    placeText: Color(0xffeeeeee),
  ),
);
