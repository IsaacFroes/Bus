import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Draws one drifting bit centred on the origin, [size] across; [seed], 0
/// to 1, is the bit's own (to vary its colour or shape).
typedef DriftBit = void Function(Canvas canvas, double size, double seed);

/// Things drifting over the map: snow, petals, leaves, bubbles. They fall
/// (or rise, with a negative [speed]) across the screen, swaying, bigger
/// ones faster as if nearer. Still when the phone asks for less motion.
class Drift extends StatefulWidget {
  const Drift({
    super.key,
    required this.bit,
    this.density = 1,
    this.minSize = 2,
    this.maxSize = 4,
    this.speed = 30,
    this.sway = 10,
    this.spin = 0,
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

  @override
  State<Drift> createState() => _DriftState();
}

class _DriftState extends State<Drift> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);

  /// Seconds drifted.
  final _time = ValueNotifier<double>(0);

  /// Seconds drifted before the ticker last started.
  double _before = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still && _ticker.isActive) {
      _ticker.stop();
      _before = _time.value;
    } else if (!still && !_ticker.isActive) {
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    final t = _before + elapsed.inMicroseconds / 1e6;
    // Thirty frames a second is smooth for slow things, and half the work.
    if (t - _time.value >= 1 / 30) _time.value = t;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(painter: _DriftPainter(widget, _time), child: const SizedBox.expand()),
        ),
      );
}

class _DriftPainter extends CustomPainter {
  _DriftPainter(this.drift, this.time) : super(repaint: time);

  final Drift drift;
  final ValueListenable<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final d = drift;
    final margin = d.maxSize * 2 + d.sway;
    final span = size.height + 2 * margin;
    final n = (size.width * size.height / 10000 * d.density).round().clamp(0, 160);
    // The same bits every frame: each moves on from where it started.
    final rnd = math.Random(5);
    for (var i = 0; i < n; i++) {
      final x0 = rnd.nextDouble() * size.width;
      final y0 = rnd.nextDouble() * span;
      final near = rnd.nextDouble();
      final phase = rnd.nextDouble() * 2 * math.pi;
      final seed = rnd.nextDouble();
      final pace = 0.55 + 0.9 * near;
      final y = (y0 + d.speed * pace * t) % span - margin;
      final x = x0 + d.sway * math.sin(t * 0.6 * pace + phase);
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(phase + d.spin * (seed * 2 - 1) * t);
      d.bit(canvas, d.minSize + (d.maxSize - d.minSize) * near, seed);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_DriftPainter old) => old.drift != drift;
}
