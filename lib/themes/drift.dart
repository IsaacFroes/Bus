import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'ambient.dart';

/// Draws one drifting bit centred on the origin, [size] across; [seed], 0
/// to 1, is the bit's own (to vary its colour or shape).
typedef DriftBit = void Function(Canvas canvas, double size, double seed);

/// Things drifting over the map: snow, petals, leaves, bubbles, rain. They
/// fall (or rise, with a negative [speed]) across the screen, swaying,
/// bigger ones faster as if nearer, blown by gusts of wind. They move on
/// the map's clock ([Ambient]), so they hold still when it does.
class Drift extends StatelessWidget {
  const Drift({
    super.key,
    required this.bit,
    this.density = 1,
    this.minSize = 2,
    this.maxSize = 4,
    this.speed = 30,
    this.sway = 10,
    this.spin = 0,
    this.wind = 0,
    this.gusts = 0,
    this.tilt = false,
    this.step = 0,
  });

  final DriftBit bit;

  /// Bits per 10,000 square pixels of screen.
  final double density;
  final double minSize, maxSize;

  /// Pixels a second, down; negative rises.
  final double speed;

  /// How far, in pixels, bits sway from side to side.
  final double sway;

  /// The most a bit turns, in radians a second.
  final double spin;

  /// Pixels a second sideways, on average (positive: to the right).
  final double wind;

  /// How far, in pixels, gusts now and then blow everything sideways and
  /// back.
  final double gusts;

  /// Turns each bit along the way it moves (rain streaks), instead of
  /// spinning it.
  final bool tilt;

  /// Snaps positions to a grid this many pixels wide (pixel art); 0 moves
  /// smoothly.
  final double step;

  @override
  Widget build(BuildContext context) => AmbientPaint((time) => _DriftPainter(this, time));
}

class _DriftPainter extends CustomPainter {
  _DriftPainter(this.drift, this.time) : super(repaint: time);

  final Drift drift;
  final ValueListenable<double> time;

  /// How far gusts have blown things, 0 on average: two slow waves, so
  /// they come and go irregularly.
  static double _gust(double t) => math.sin(t * 0.23) + 0.6 * math.sin(t * 0.57 + 1.3);

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final d = drift;
    final margin = d.maxSize * 2 + d.sway + d.gusts.abs();
    final spanY = size.height + 2 * margin, spanX = size.width + 2 * margin;
    final blown = d.wind * t + d.gusts * _gust(t);
    final n = (size.width * size.height / 10000 * d.density).round().clamp(0, 160);
    double snap(double v) => d.step > 0 ? (v / d.step).roundToDouble() * d.step : v;
    // The same bits every frame: each moves on from where it started.
    final rnd = math.Random(5);
    for (var i = 0; i < n; i++) {
      final x0 = rnd.nextDouble() * spanX;
      final y0 = rnd.nextDouble() * spanY;
      final near = rnd.nextDouble();
      final phase = rnd.nextDouble() * 2 * math.pi;
      final seed = rnd.nextDouble();
      final pace = 0.55 + 0.9 * near;
      final y = (y0 + d.speed * pace * t) % spanY - margin;
      final x = (x0 + blown * pace + d.sway * math.sin(t * 0.6 * pace + phase)) % spanX - margin;
      canvas
        ..save()
        ..translate(snap(x), snap(y));
      if (d.tilt) {
        canvas.rotate(-math.atan2(d.wind, d.speed));
      } else if (d.spin != 0) {
        canvas.rotate(phase + d.spin * (seed * 2 - 1) * t);
      }
      d.bit(canvas, d.minSize + (d.maxSize - d.minSize) * near, seed);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_DriftPainter old) => old.drift != drift || old.time != time;
}
