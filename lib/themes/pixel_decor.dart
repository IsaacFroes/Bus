import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../map/city_tiles.dart' show tileSize;
import '../map/map_style.dart';
import 'kit.dart';

/// Patterns and grain for pixel-art map styles ([MapStyle.pixel]): each
/// pattern is a [Sprite] repeated with one cell per block.
class PixelDecor extends MapDecor {
  PixelDecor({required this.block, required this.patterns, this.ground, this.grain = 0});

  /// The style's block size, in pixels.
  final double block;

  /// Name to pattern: a sprite and its colours. Sprite sides must divide
  /// the blocks across a tile (256 / [block]), so tiles meet.
  final Map<String, (Sprite, Map<String, Color>)> patterns;

  /// A pattern over the background, under everything else.
  final String? ground;

  /// How much each block is darkened at random, 0 to 1, over everything:
  /// a rough, hand-placed look.
  final double grain;

  Future<void>? _ready;
  final _images = <String, ui.Image>{};
  final _shaders = <String, Shader>{};
  ui.Image? _grain;

  @override
  Future<void> prepare() => _ready ??= _make();

  Future<void> _make() async {
    for (final MapEntry(key: name, value: (sprite, palette)) in patterns.entries) {
      _images[name] = await sprite.toImage(palette);
    }
    if (grain > 0) {
      // Two tiles across, so neighbours differ.
      final side = (2 * tileSize / block).round();
      final pixels = Uint8List(side * side * 4);
      final rnd = math.Random(11);
      for (var i = 0; i < side * side; i++) {
        final v = (255 * (1 - grain * rnd.nextDouble())).round();
        pixels
          ..[i * 4] = v
          ..[i * 4 + 1] = v
          ..[i * 4 + 2] = v
          ..[i * 4 + 3] = 255;
      }
      final done = Completer<ui.Image>();
      ui.decodeImageFromPixels(pixels, side, side, ui.PixelFormat.rgba8888, done.complete);
      _grain = await done.future;
    }
  }

  /// Image cells to tile pixels: [block] pixels a cell, shifted [cellsX],
  /// [cellsY] cells.
  Float64List _matrix({double cellsX = 0, double cellsY = 0}) => Float64List(16)
    ..[0] = block
    ..[5] = block
    ..[10] = 1
    ..[15] = 1
    ..[12] = -cellsX * block
    ..[13] = -cellsY * block;

  @override
  Shader? pattern(String name) {
    final image = _images[name];
    if (image == null) return null;
    return _shaders[name] ??=
        ImageShader(image, TileMode.repeated, TileMode.repeated, _matrix(), filterQuality: FilterQuality.none);
  }

  @override
  void paintUnder(Canvas canvas, int z, int tx, int ty) {
    final shader = ground == null ? null : pattern(ground!);
    if (shader == null) return;
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, tileSize, tileSize),
      Paint()
        ..shader = shader
        ..isAntiAlias = false,
    );
  }

  @override
  void paintOver(Canvas canvas, int z, int tx, int ty) {
    final image = _grain;
    if (image == null) return;
    final cells = tileSize / block;
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, tileSize, tileSize),
      Paint()
        ..shader = ImageShader(
          image,
          TileMode.repeated,
          TileMode.repeated,
          _matrix(cellsX: (tx % 2) * cells, cellsY: (ty % 2) * cells),
          filterQuality: FilterQuality.none,
        )
        ..blendMode = BlendMode.multiply
        ..isAntiAlias = false,
    );
  }
}
