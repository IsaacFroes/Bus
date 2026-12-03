import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import '../map/city_tiles.dart' show tileSize;
import '../map/map_style.dart';

/// A fill pattern: its name, its size (dividing a tile, so tiles meet) and
/// how it's drawn.
typedef PatternArt = (String, Size, void Function(Canvas canvas));

/// Decor for smooth map styles: fill patterns drawn once as vectors, a
/// texture over every tile (fog, light through water...), and bits
/// scattered on each tile (glitter...).
class VectorDecor extends MapDecor {
  VectorDecor({
    this.patterns = const [],
    this.texture,
    this.textureBlend = BlendMode.multiply,
    this.scatter,
  });

  final List<PatternArt> patterns;

  /// Makes a texture [side] pixels square that repeats seamlessly, as RGBA
  /// bytes; two tiles wide, so neighbouring tiles take different parts. It
  /// runs off the main thread, so it must be a top-level function.
  final Uint8List Function(int side)? texture;
  final BlendMode textureBlend;

  /// Draws things over tile [z], [tx], [ty]: [rnd] is the same for a tile
  /// every time.
  final void Function(Canvas canvas, math.Random rnd)? scatter;

  /// Patterns are drawn this many times finer than they're shown, to stay
  /// sharp on dense screens.
  static const _fine = 3.0;

  Future<void>? _ready;
  ui.Image? _texture;
  final _images = <String, ui.Image>{};
  final _shaders = <String, Shader>{};

  @override
  Future<void> prepare() => _ready ??= _make();

  Future<void> _make() async {
    final make = texture;
    if (make != null) {
      final side = (2 * tileSize).round();
      final pixels = await Isolate.run(() => make(side));
      final done = Completer<ui.Image>();
      ui.decodeImageFromPixels(pixels, side, side, ui.PixelFormat.rgba8888, done.complete);
      _texture = await done.future;
    }
    for (final (name, size, draw) in patterns) {
      final recorder = ui.PictureRecorder();
      draw(Canvas(recorder)..scale(_fine));
      _images[name] = await recorder.endRecording().toImage((size.width * _fine).round(), (size.height * _fine).round());
    }
  }

  @override
  Shader? pattern(String name) {
    final image = _images[name];
    if (image == null) return null;
    return _shaders[name] ??= ImageShader(
      image,
      TileMode.repeated,
      TileMode.repeated,
      Matrix4.diagonal3Values(1 / _fine, 1 / _fine, 1).storage,
    );
  }

  @override
  void paintOver(Canvas canvas, int z, int tx, int ty) {
    final image = _texture;
    if (image != null) {
      final shift = Matrix4.translationValues(-(tx % 2) * tileSize, -(ty % 2) * tileSize, 0);
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, tileSize, tileSize),
        Paint()
          ..shader = ImageShader(image, TileMode.repeated, TileMode.repeated, shift.storage)
          ..blendMode = textureBlend,
      );
    }
    scatter?.call(canvas, math.Random((z * 73856093) ^ (tx * 19349663) ^ (ty * 83492791)));
  }
}

/// Smooth noise from 0 to 1 at [x], [y] on a square [side] pixels wide,
/// repeating seamlessly: [cells] bumps across, different for each [seed].
double tileNoise(double x, double y, int side, int cells, int seed) {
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

/// A texture [side] pixels square: [color] scaled by [amount] at each
/// pixel (0 to 1), opaque; for screen blending, where black changes nothing.
Uint8List lightTexture(int side, Color color, double Function(double x, double y) amount) {
  final out = Uint8List(side * side * 4);
  final r = color.r * 255, g = color.g * 255, b = color.b * 255;
  for (var y = 0; y < side; y++) {
    for (var x = 0; x < side; x++) {
      final a = amount(x.toDouble(), y.toDouble()).clamp(0.0, 1.0);
      final i = (y * side + x) * 4;
      out[i] = (r * a).round();
      out[i + 1] = (g * a).round();
      out[i + 2] = (b * a).round();
      out[i + 3] = 255;
    }
  }
  return out;
}
