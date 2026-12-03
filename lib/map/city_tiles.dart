import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import 'city_map.dart';
import 'map_style.dart';

/// The area the offline map covers (tool/build_map.py's BBOX).
final cityMapBounds = LatLngBounds(const LatLng(40.905, -5.765), const LatLng(41.025, -5.575));

/// Tile size, in logical pixels.
const tileSize = 256.0;

/// Draws map tiles from a [CityMap] in a [MapStyle].
class CityTilePainter {
  CityTilePainter(this.map, this.style);

  final CityMap map;
  final MapStyle style;

  final _paragraphs = <String, (ui.Paragraph, ui.Paragraph)>{};

  /// Paints tile [tx], [ty] at zoom [z] onto [canvas], [tileSize] wide.
  void paint(Canvas canvas, int z, int tx, int ty) {
    paintBase(canvas, z, tx, ty);
    paintLabels(canvas, z, tx, ty);
  }

  /// Tile [tx], [ty] at zoom [z] as an image, [pixelRatio] device pixels
  /// per logical one. Each drawing goes through [step], which can drop it
  /// (returning null, and so null here) when the tile isn't wanted anymore.
  Future<ui.Image?> render(
    int z,
    int tx,
    int ty,
    double pixelRatio, {
    Future<ui.Picture?> Function(ui.Picture Function() draw)? step,
  }) async {
    step ??= (draw) async => draw();
    ui.Picture record(void Function(Canvas) draw) {
      final recorder = ui.PictureRecorder();
      draw(Canvas(recorder));
      return recorder.endRecording();
    }

    // Pixel art: the map drawn one pixel per block, then blown up.
    ui.Image? blocks;
    final block = style.pixel;
    if (block > 0) {
      final picture = await step(() => record((c) {
            c.scale(1 / block);
            paintBase(c, z, tx, ty);
          }));
      if (picture == null) return null;
      final side = (tileSize / block).round();
      blocks = await picture.toImage(side, side);
      picture.dispose();
    }
    final picture = await step(() => record((c) {
          c.scale(pixelRatio);
          if (blocks == null) {
            paintBase(c, z, tx, ty);
          } else {
            c.drawImageRect(
              blocks,
              Rect.fromLTWH(0, 0, blocks.width.toDouble(), blocks.height.toDouble()),
              const Rect.fromLTWH(0, 0, tileSize, tileSize),
              Paint()..filterQuality = FilterQuality.none,
            );
          }
          paintLabels(c, z, tx, ty);
        }));
    if (picture == null) {
      blocks?.dispose();
      return null;
    }
    final side = (tileSize * pixelRatio).round();
    final image = await picture.toImage(side, side);
    picture.dispose();
    blocks?.dispose();
    return image;
  }

  /// The map's features, without names.
  void paintBase(Canvas canvas, int z, int tx, int ty) {
    final unitsLog2 = map.zoomBits - z;
    final tileUnits = math.pow(2, unitsLog2).toDouble();
    final scale = tileSize / tileUnits;
    final x0 = tx * tileUnits - map.originX;
    final y0 = ty * tileUnits - map.originY;
    // Pixel art keeps its colours pure: no smoothed edges.
    final smooth = style.pixel == 0;

    canvas.clipRect(const Rect.fromLTWH(0, 0, tileSize, tileSize));
    canvas.drawColor(style.background, BlendMode.src);
    style.decor?.paintUnder(canvas, z, tx, ty);

    // Features reaching into the tile, with room for wide lines.
    final pad = 32 / scale;
    final ids = map.query(
      (x0 - pad).floor(),
      (y0 - pad).floor(),
      (x0 + tileUnits + pad).ceil(),
      (y0 + tileUnits + pad).ceil(),
    );
    final byKind = <MapKind, List<int>>{};
    for (final i in ids) {
      if (map.minZooms[i] > z) continue;
      (byKind[MapKind.of(map.kinds[i])] ??= []).add(i);
    }

    Path? pathOf(Set<MapKind> kinds, {required bool close, LevelFilter level = LevelFilter.ground}) {
      Path? path;
      for (final kind in kinds) {
        for (final i in byKind[kind] ?? const <int>[]) {
          final f = map.flags[i];
          final onLevel = switch (level) {
            LevelFilter.ground => f & (MapFlags.bridge | MapFlags.tunnel) == 0,
            LevelFilter.bridges => f & MapFlags.bridge != 0,
            LevelFilter.tunnels => f & MapFlags.tunnel != 0,
          };
          if (!onLevel) continue;
          path ??= Path();
          _addRings(path, i, x0, y0, scale, close: close);
        }
      }
      return path;
    }

    for (final layer in style.layers) {
      switch (layer) {
        case AreaLayer(
            :final kinds,
            :final fill,
            :final pattern,
            :final outline,
            :final outlineWidth,
            :final outlineMinZoom,
            :final outlineBlur,
            :final minZoom,
          ):
          if (z < minZoom) continue;
          final path = pathOf(kinds, close: true);
          if (path == null) continue;
          if (fill != null) {
            canvas.drawPath(
              path,
              Paint()
                ..color = fill
                ..isAntiAlias = smooth,
            );
          }
          final shader = pattern == null ? null : style.decor?.pattern(pattern);
          if (shader != null) {
            canvas.drawPath(
              path,
              Paint()
                ..shader = shader
                ..isAntiAlias = smooth,
            );
          }
          if (outline != null && z >= outlineMinZoom) {
            canvas.drawPath(
              path,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = outlineWidth
                ..color = outline
                ..isAntiAlias = smooth
                ..maskFilter = outlineBlur > 0 ? MaskFilter.blur(BlurStyle.normal, outlineBlur) : null,
            );
          }
        case LineLayer(
            :final kinds,
            :final color,
            :final width,
            :final level,
            :final cap,
            :final dash,
            :final dashOffset,
            :final blur,
          ):
          final w = width.at(z);
          if (w <= 0) continue;
          final path = pathOf(kinds, close: false, level: level);
          if (path == null) continue;
          canvas.drawPath(
            dash == null ? path : _dashed(path, dash, dashOffset),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = w
              ..strokeCap = cap
              ..strokeJoin = StrokeJoin.round
              ..color = color
              ..isAntiAlias = smooth
              ..maskFilter = blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null,
          );
      }
    }

    style.decor?.paintOver(canvas, z, tx, ty);
  }

  /// The map's names, over [paintBase].
  void paintLabels(Canvas canvas, int z, int tx, int ty) {
    final tileUnits = math.pow(2, map.zoomBits - z).toDouble();
    _paintLabels(
      canvas,
      z,
      tx * tileUnits - map.originX,
      ty * tileUnits - map.originY,
      tileUnits,
      tileSize / tileUnits,
    );
  }

  /// Adds feature [i]'s rings to [path], in tile pixels, leaving out points
  /// too close to the previous one to matter. With [MapStyle.wobble], lines
  /// are split into short steps that stray from the path by an amount that
  /// depends only on where they are on the map, so tiles still meet.
  void _addRings(Path path, int i, double x0, double y0, double scale, {required bool close}) {
    final wobble = style.wobble;
    // Wobble varies over about 40 pixels; steps of at most 8.
    final cell = 40 / scale, step = 8.0;
    for (var r = map.ringStart[i]; r < map.ringStart[i + 1]; r++) {
      final start = map.pointStart[r], end = map.pointStart[r + 1];
      if (end - start < 2) continue;
      var wx = map.xs[start].toDouble(), wy = map.ys[start].toDouble();
      var lx = (wx - x0) * scale, ly = (wy - y0) * scale;
      if (wobble > 0) {
        path.moveTo(lx + wobble * _noise(wx, wy, cell, 1), ly + wobble * _noise(wx, wy, cell, 2));
      } else {
        path.moveTo(lx, ly);
      }
      for (var p = start + 1; p < end; p++) {
        final nx = map.xs[p].toDouble(), ny = map.ys[p].toDouble();
        final px = (nx - x0) * scale, py = (ny - y0) * scale;
        if (p < end - 1 && (px - lx).abs() < 0.4 && (py - ly).abs() < 0.4) continue;
        if (wobble > 0) {
          final steps = math.max(1, (math.sqrt((px - lx) * (px - lx) + (py - ly) * (py - ly)) / step).ceil());
          for (var k = 1; k <= steps; k++) {
            final t = k / steps;
            final sx = wx + (nx - wx) * t, sy = wy + (ny - wy) * t;
            path.lineTo(
              (sx - x0) * scale + wobble * _noise(sx, sy, cell, 1),
              (sy - y0) * scale + wobble * _noise(sx, sy, cell, 2),
            );
          }
        } else {
          path.lineTo(px, py);
        }
        lx = px;
        ly = py;
        wx = nx;
        wy = ny;
      }
      if (close) path.close();
    }
  }

  /// Smooth noise from -1 to 1 over the map: random values on a grid of
  /// [cell] units, blended in between.
  static double _noise(double x, double y, double cell, int seed) {
    final gx = x / cell, gy = y / cell;
    final ix = gx.floor(), iy = gy.floor();
    final fx = gx - ix, fy = gy - iy;
    final sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy);
    double at(int x, int y) {
      var h = (x * 374761393 + y * 668265263 + seed * 982451653) & 0x7fffffff;
      h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
      return (h & 0xffff) / 32767.5 - 1;
    }

    final top = at(ix, iy) + (at(ix + 1, iy) - at(ix, iy)) * sx;
    final bottom = at(ix, iy + 1) + (at(ix + 1, iy + 1) - at(ix, iy + 1)) * sx;
    return top + (bottom - top) * sy;
  }

  /// [source] cut into dashes; each line starts [offset] into the pattern,
  /// so tiles agree.
  static Path _dashed(Path source, List<double> dash, double offset) {
    final out = Path();
    final period = dash.fold(0.0, (a, b) => a + b) * (dash.length.isOdd ? 2 : 1);
    for (final metric in source.computeMetrics()) {
      var d = -(offset % period);
      for (var i = 0; d < metric.length; i++) {
        final length = dash[i % dash.length];
        if (i.isEven && d + length > 0) {
          out.addPath(metric.extractPath(math.max(d, 0), math.min(d + length, metric.length)), Offset.zero);
        }
        d += length;
      }
    }
    return out;
  }

  void _paintLabels(Canvas canvas, int z, double x0, double y0, double tileUnits, double scale) {
    final labels = map.labels[math.min(z, map.maxLabelZoom)];
    if (labels == null) return;
    // Names are placed by their centre; one this far out can still reach in.
    final reach = 180 / scale;
    for (final label in labels) {
      if (label.x < x0 - reach || label.x > x0 + tileUnits + reach) continue;
      if (label.y < y0 - reach || label.y > y0 + tileUnits + reach) continue;
      final look = style.labels[label.kind];
      if (look == null) continue;
      final size = look.size.at(z);
      if (size <= 0) continue;
      final (halo, text) = _paragraph(label, look, size);
      final offset = Offset(-text.maxIntrinsicWidth / 2, -text.height / 2);
      canvas
        ..save()
        ..translate((label.x - x0) * scale, (label.y - y0) * scale)
        ..rotate(label.angle)
        ..drawParagraph(halo, offset)
        ..drawParagraph(text, offset)
        ..restore();
    }
  }

  (ui.Paragraph, ui.Paragraph) _paragraph(MapLabel label, LabelLook look, double size) {
    final key = '${label.kind.code}|$size|${label.text}';
    final cached = _paragraphs.remove(key);
    if (cached != null) return _paragraphs[key] = cached;
    if (_paragraphs.length > 3000) _paragraphs.remove(_paragraphs.keys.first);

    final text = look.upperCase ? label.text.toUpperCase() : label.text;
    ui.Paragraph build(ui.TextStyle style) {
      final builder = ui.ParagraphBuilder(ui.ParagraphStyle(maxLines: 1, fontFamily: look.fontFamily))
        ..pushStyle(style)
        ..addText(text);
      return builder.build()..layout(const ui.ParagraphConstraints(width: 2000));
    }

    ui.TextStyle textStyle({Color? color, Paint? foreground}) => ui.TextStyle(
          color: color,
          foreground: foreground,
          fontSize: size,
          fontWeight: look.weight,
          fontStyle: look.italic ? FontStyle.italic : FontStyle.normal,
          letterSpacing: look.letterSpacing,
          fontFamily: look.fontFamily,
        );

    final halo = build(textStyle(
      foreground: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = look.haloWidth * 2
        ..strokeJoin = StrokeJoin.round
        ..color = look.halo
        ..maskFilter = look.haloBlur > 0 ? MaskFilter.blur(BlurStyle.normal, look.haloBlur) : null,
    ));
    return _paragraphs[key] = (halo, build(textStyle(color: look.color)));
  }
}

/// Map tiles drawn on the device from the offline map, in [style].
class CityTileProvider extends TileProvider {
  CityTileProvider({required this.style, required this.pixelRatio});

  final MapStyle style;

  /// Device pixels per logical pixel, for sharp tiles.
  final double pixelRatio;

  @override
  bool get supportsCancelLoading => true;

  @override
  ImageProvider getImageWithCancelLoadingSupport(
    TileCoordinates coordinates,
    TileLayer options,
    Future<void> cancelLoading,
  ) =>
      CityTileImage(style, coordinates.z, coordinates.x, coordinates.y, pixelRatio, cancelLoading: cancelLoading);
}

/// One rendered tile.
@immutable
class CityTileImage extends ImageProvider<CityTileImage> {
  const CityTileImage(this.style, this.z, this.x, this.y, this.pixelRatio, {this.cancelLoading});

  final MapStyle style;
  final int z, x, y;
  final double pixelRatio;
  final Future<void>? cancelLoading;

  static final _painters = <String, CityTilePainter>{};

  @override
  Future<CityTileImage> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(CityTileImage key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(_render(), informationCollector: () => [DiagnosticsProperty('Tile', this)]);

  Future<ImageInfo> _render() async {
    var cancelled = false;
    unawaited(cancelLoading?.then((_) => cancelled = true));
    final map = await CityMap.load();
    await style.decor?.prepare();
    final painter = _painters[style.id] ??= CityTilePainter(map, style);
    // One drawing per turn of the event loop, so frames keep coming while a
    // screenful of tiles is drawn.
    final image = await painter.render(
      z,
      x,
      y,
      pixelRatio,
      step: (draw) => SchedulerBinding.instance.scheduleTask(() => cancelled ? null : draw(), Priority.animation),
    );
    if (image == null) {
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(this));
      return ImageInfo(image: await _blank());
    }
    return ImageInfo(image: image, debugLabel: '$this');
  }

  static Future<ui.Image> _blank() {
    final recorder = ui.PictureRecorder();
    Canvas(recorder);
    return recorder.endRecording().toImage(1, 1);
  }

  @override
  bool operator ==(Object other) =>
      other is CityTileImage &&
      other.style.id == style.id &&
      other.z == z &&
      other.x == x &&
      other.y == y &&
      other.pixelRatio == pixelRatio;

  @override
  int get hashCode => Object.hash(style.id, z, x, y, pixelRatio);

  @override
  String toString() => 'CityTileImage(${style.id} $z/$x/$y @${pixelRatio}x)';
}
