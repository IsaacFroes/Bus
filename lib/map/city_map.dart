import 'dart:convert';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;

/// What a map feature is. The numbers are the ones tool/build_map.py writes.
enum MapKind {
  none(0),
  // Areas.
  water(1),
  park(2),
  wood(3),
  farmland(4),
  residential(5),
  commercial(6),
  industrial(7),
  institution(8),
  cemetery(9),
  sport(10),
  parking(11),
  pedestrianArea(12),
  building(13),
  landmark(14),
  bridgeArea(15),
  // Lines.
  motorway(20),
  trunk(21),
  primary(22),
  secondary(23),
  tertiary(24),
  street(25),
  service(26),
  pedestrian(27),
  path(28),
  rail(29),
  river(30),
  stream(31);

  const MapKind(this.code);
  final int code;

  bool get isArea => code < 20;

  static final _byCode = {for (final k in values) k.code: k};
  static MapKind of(int code) => _byCode[code] ?? none;
}

/// What a label names, which sets its look.
enum LabelKind {
  street(0),
  majorRoad(1),
  water(2),
  town(3),
  suburb(4),
  neighbourhood(5),
  area(6);

  const LabelKind(this.code);
  final int code;

  static final _byCode = {for (final k in values) k.code: k};
  static LabelKind of(int code) => _byCode[code] ?? street;
}

/// A name placed on the map for one zoom level: centred on ([x], [y]), in
/// map units, turned by [angle] radians.
class MapLabel {
  const MapLabel(this.kind, this.text, this.x, this.y, this.angle);

  final LabelKind kind;
  final String text;
  final int x, y;
  final double angle;
}

/// Feature flags, as tool/build_map.py writes them.
abstract final class MapFlags {
  static const bridge = 1;
  static const tunnel = 2;
}

/// The offline base map: Salamanca's streets, buildings, water and green
/// areas from OpenStreetMap, as built by tool/build_map.py.
///
/// Coordinates are Web Mercator in whole units: the world is
/// 2^[zoomBits] units wide, and stored values count from ([originX],
/// [originY]), the area's north-west corner. A tile at zoom z spans
/// 2^([zoomBits] - z) units.
class CityMap {
  CityMap._({
    required this.zoomBits,
    required this.originX,
    required this.originY,
    required this.width,
    required this.height,
    required this.kinds,
    required this.flags,
    required this.minZooms,
    required this.ringStart,
    required this.pointStart,
    required this.xs,
    required this.ys,
    required this.boxes,
    required this.labels,
  }) {
    _buildIndex();
  }

  static const asset = 'assets/map/salamanca.map';

  final int zoomBits;
  final int originX, originY, width, height;

  /// Per feature.
  final Uint8List kinds, flags, minZooms;

  /// Feature i has rings ringStart[i] until ringStart[i + 1]; ring r has
  /// points pointStart[r] until pointStart[r + 1].
  final Int32List ringStart, pointStart;
  final Int32List xs, ys;

  /// Per feature: minX, minY, maxX, maxY.
  final Int32List boxes;

  /// Labels by the zoom they were placed for.
  final Map<int, List<MapLabel>> labels;

  int get featureCount => kinds.length;

  /// The highest zoom with its own label placement; closer zooms use it.
  int get maxLabelZoom => labels.keys.fold(0, math.max);

  // Grid index: which features touch each cell.
  static const _cellBits = 12;
  late final int _cols, _rows;
  late final List<Int32List> _cells;
  late final Int32List _seen = Int32List(featureCount);
  int _stamp = 0;

  void _buildIndex() {
    _cols = (width >> _cellBits) + 1;
    _rows = (height >> _cellBits) + 1;
    final lists = List.generate(_cols * _rows, (_) => <int>[]);
    for (var i = 0; i < featureCount; i++) {
      final c0 = _col(boxes[4 * i]), c1 = _col(boxes[4 * i + 2]);
      final r0 = _row(boxes[4 * i + 1]), r1 = _row(boxes[4 * i + 3]);
      for (var r = r0; r <= r1; r++) {
        for (var c = c0; c <= c1; c++) {
          lists[r * _cols + c].add(i);
        }
      }
    }
    _cells = [for (final l in lists) Int32List.fromList(l)];
  }

  int _col(int x) => (x >> _cellBits).clamp(0, _cols - 1);
  int _row(int y) => (y >> _cellBits).clamp(0, _rows - 1);

  /// Features whose box meets the rectangle (map units, from the origin),
  /// in file order, which is drawing order by kind.
  List<int> query(int minX, int minY, int maxX, int maxY) {
    if (maxX < 0 || maxY < 0 || minX > width || minY > height) return const [];
    final stamp = ++_stamp;
    final found = <int>[];
    for (var r = _row(minY); r <= _row(maxY); r++) {
      for (var c = _col(minX); c <= _col(maxX); c++) {
        for (final i in _cells[r * _cols + c]) {
          if (_seen[i] == stamp) continue;
          _seen[i] = stamp;
          if (boxes[4 * i] > maxX || boxes[4 * i + 2] < minX || boxes[4 * i + 1] > maxY || boxes[4 * i + 3] < minY) {
            continue;
          }
          found.add(i);
        }
      }
    }
    found.sort();
    return found;
  }

  static Future<CityMap>? _loading;

  /// The app's map, loaded from its asset once.
  static Future<CityMap> load() => _loading ??= () async {
        final data = await rootBundle.load(asset);
        final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
        return Isolate.run(() => decode(bytes));
      }();

  /// Reads the format tool/build_map.py writes.
  static CityMap decode(Uint8List bytes) {
    final r = _Reader(bytes);
    if (utf8.decode(bytes.sublist(0, 5)) != 'SBMAP') throw const FormatException('Not a map file');
    r.pos = 7;
    final version = r.u8();
    if (version != 1) throw FormatException('Map version $version');
    final zoomBits = r.u8();
    final originX = r.i32(), originY = r.i32(), width = r.i32(), height = r.i32();

    final strings = List.generate(r.varint(), (_) => r.string());

    final n = r.varint();
    final kinds = Uint8List(n), flags = Uint8List(n), minZooms = Uint8List(n);
    final ringStart = Int32List(n + 1);
    final boxes = Int32List(4 * n);
    final ringPoints = <int>[0];
    final xs = <int>[], ys = <int>[];
    var rings = 0;
    for (var i = 0; i < n; i++) {
      kinds[i] = r.u8();
      flags[i] = r.u8();
      minZooms[i] = r.u8();
      r.varint(); // Name, for later use.
      var minX = 1 << 30, minY = 1 << 30, maxX = -(1 << 30), maxY = -(1 << 30);
      final ringCount = r.varint();
      for (var k = 0; k < ringCount; k++) {
        final count = r.varint();
        var x = 0, y = 0;
        for (var p = 0; p < count; p++) {
          x += r.zigzag();
          y += r.zigzag();
          xs.add(x);
          ys.add(y);
          if (x < minX) minX = x;
          if (x > maxX) maxX = x;
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
        }
        ringPoints.add(xs.length);
      }
      rings += ringCount;
      ringStart[i + 1] = rings;
      boxes
        ..[4 * i] = minX
        ..[4 * i + 1] = minY
        ..[4 * i + 2] = maxX
        ..[4 * i + 3] = maxY;
    }

    final labels = <int, List<MapLabel>>{};
    final labelCount = r.varint();
    for (var i = 0; i < labelCount; i++) {
      final z = r.u8();
      final kind = LabelKind.of(r.u8());
      final text = strings[r.varint()];
      final x = r.varint(), y = r.varint();
      final angle = r.i16() / 1000;
      (labels[z] ??= []).add(MapLabel(kind, text, x, y, angle));
    }

    return CityMap._(
      zoomBits: zoomBits,
      originX: originX,
      originY: originY,
      width: width,
      height: height,
      kinds: kinds,
      flags: flags,
      minZooms: minZooms,
      ringStart: ringStart,
      pointStart: Int32List.fromList(ringPoints),
      xs: Int32List.fromList(xs),
      ys: Int32List.fromList(ys),
      boxes: boxes,
      labels: labels,
    );
  }
}

class _Reader {
  _Reader(this.bytes) : data = ByteData.sublistView(bytes);

  final Uint8List bytes;
  final ByteData data;
  int pos = 0;

  int u8() => bytes[pos++];

  int i16() {
    final v = data.getInt16(pos, Endian.little);
    pos += 2;
    return v;
  }

  int i32() {
    final v = data.getInt32(pos, Endian.little);
    pos += 4;
    return v;
  }

  int varint() {
    var result = 0, shift = 0;
    while (true) {
      final b = bytes[pos++];
      result |= (b & 0x7f) << shift;
      if (b < 0x80) return result;
      shift += 7;
    }
  }

  int zigzag() {
    final v = varint();
    return (v >> 1) ^ -(v & 1);
  }

  String string() {
    final length = varint();
    final s = utf8.decode(bytes.sublist(pos, pos + length));
    pos += length;
    return s;
  }
}
