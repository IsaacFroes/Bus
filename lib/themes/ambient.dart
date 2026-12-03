import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// One clock for a map's animations, its scenery and its markers: seconds
/// since it started. It runs while [running], while the map is on screen
/// (a hidden tab's tickers are muted) and while the phone doesn't ask for
/// less motion, at most 30 frames a second; otherwise everything holds
/// still where it is.
class AmbientClock extends StatefulWidget {
  const AmbientClock({super.key, required this.running, required this.child});

  final bool running;
  final Widget child;

  @override
  State<AmbientClock> createState() => _AmbientClockState();
}

class _AmbientClockState extends State<AmbientClock> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _time = ValueNotifier<double>(0);
  bool _run = false;

  /// When the last frame was, while running.
  Duration? _last;

  /// Asks for the next frame.
  Timer? _next;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(AmbientClock old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final run = widget.running && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (run == _run) return;
    _run = run;
    if (run) {
      _ticker.start();
    } else {
      _next?.cancel();
      if (_ticker.isActive) _ticker.stop();
      _last = null;
    }
  }

  void _tick(Duration _) {
    final now = SchedulerBinding.instance.currentFrameTimeStamp;
    final last = _last;
    _last = now;
    // Moving on as much as the time since the last frame; no leap after
    // the map was hidden or the app away.
    if (last != null) _time.value += ((now - last).inMicroseconds / 1e6).clamp(0, 0.1);
    // Thirty frames a second is smooth for slow things: rather than every
    // frame the screen could show (60 or 120 a second), ask for the next
    // one a little later.
    _ticker.stop();
    _next = Timer(const Duration(milliseconds: 26), () {
      if (_run && mounted && !_ticker.isActive) _ticker.start();
    });
  }

  @override
  void dispose() {
    _next?.cancel();
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _AmbientScope(time: _time, child: widget.child);
}

class _AmbientScope extends InheritedWidget {
  const _AmbientScope({required this.time, required super.child});

  final ValueListenable<double> time;

  @override
  bool updateShouldNotify(_AmbientScope old) => old.time != time;
}

/// The clock of the map around a widget.
abstract final class Ambient {
  /// The map's clock, in seconds; one that stands still where there's no
  /// map.
  static ValueListenable<double> of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_AmbientScope>()?.time ?? _still;

  static final ValueListenable<double> _still = ValueNotifier<double>(0);

  /// An offset of [key]'s own, 0 to 2π (radians, or seconds), so that
  /// markers don't all move in step.
  static double phase(String key) => (key.hashCode & 0xFFFF) / 0x10000 * 2 * math.pi;
}

/// A painter driven by the map's clock, filling the space, under no
/// pointer: scenery over the map, or a marker's moving parts ([fill] false
/// to take the parent's size as given).
class AmbientPaint extends StatelessWidget {
  const AmbientPaint(this.painter, {super.key, this.fill = true});

  /// Makes the painter, given the clock (its repaint listenable).
  final CustomPainter Function(ValueListenable<double> time) painter;
  final bool fill;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(painter: painter(Ambient.of(context)), child: fill ? const SizedBox.expand() : null),
        ),
      );
}

/// A marker drawn by a [still] painter, with moving parts drawn [under] or
/// [over] it by painters on the map's clock; the still one isn't redrawn
/// for them. [size] when the parent doesn't size it.
class MovingParts extends StatelessWidget {
  const MovingParts({super.key, required this.still, this.under, this.over, this.size});

  final CustomPainter still;
  final CustomPainter Function(ValueListenable<double> time)? under, over;
  final Size? size;

  @override
  Widget build(BuildContext context) {
    final parts = Stack(
      fit: StackFit.expand,
      children: [
        if (under != null) AmbientPaint(under!),
        CustomPaint(painter: still),
        if (over != null) AmbientPaint(over!),
      ],
    );
    return size == null ? parts : SizedBox.fromSize(size: size, child: parts);
  }
}

/// Paints a marker's moving parts at the map's time, in the frame of its
/// still drawing: [design] scaled to the size, drawn facing left and
/// mirrored when [facingRight]. [phase] (seconds) sets markers apart;
/// [tag] is anything else that changes the drawing (a line, a colour).
abstract class PartsPainter extends CustomPainter {
  PartsPainter(this.time, {required this.design, this.facingRight = false, this.phase = 0, this.tag})
      : super(repaint: time);

  final ValueListenable<double> time;
  final Size design;
  final bool facingRight;
  final double phase;
  final Object? tag;

  /// Paints the parts at [t] seconds, in design units, facing left.
  void paintParts(Canvas canvas, double t);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / design.width, size.height / design.height);
    if (facingRight) {
      canvas
        ..translate(design.width, 0)
        ..scale(-1, 1);
    }
    paintParts(canvas, time.value + phase);
    canvas.restore();
  }

  @override
  bool shouldRepaint(PartsPainter old) =>
      old.runtimeType != runtimeType ||
      old.time != time ||
      old.design != design ||
      old.facingRight != facingRight ||
      old.phase != phase ||
      old.tag != tag;
}

/// [child] moved, turned or scaled about its centre by [transform] of the
/// map's clock, without being redrawn: a bob, a sway, a pulse.
class AmbientMotion extends StatelessWidget {
  const AmbientMotion({super.key, required this.transform, required this.child});

  /// The transform at a time, in seconds; about the child's centre.
  final Matrix4 Function(double t) transform;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      _AmbientTransform(time: Ambient.of(context), transform: transform, child: RepaintBoundary(child: child));
}

class _AmbientTransform extends SingleChildRenderObjectWidget {
  const _AmbientTransform({required this.time, required this.transform, super.child});

  final ValueListenable<double> time;
  final Matrix4 Function(double t) transform;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderAmbientTransform(time, transform);

  @override
  void updateRenderObject(BuildContext context, _RenderAmbientTransform renderObject) => renderObject
    ..time = time
    ..transform = transform;
}

class _RenderAmbientTransform extends RenderProxyBox {
  _RenderAmbientTransform(this._time, this.transform);

  ValueListenable<double> _time;
  Matrix4 Function(double t) transform;

  set time(ValueListenable<double> value) {
    if (value == _time) return;
    if (attached) _time.removeListener(markNeedsPaint);
    _time = value;
    if (attached) _time.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  // Repainting it only moves its child's layer.
  @override
  bool get isRepaintBoundary => true;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _time.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _time.removeListener(markNeedsPaint);
    super.detach();
  }

  final _transformLayer = LayerHandle<TransformLayer>();

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    final c = size.center(Offset.zero);
    final m = Matrix4.translationValues(c.dx, c.dy, 0)
      ..multiply(transform(_time.value))
      ..multiply(Matrix4.translationValues(-c.dx, -c.dy, 0));
    _transformLayer.layer = context.pushTransform(needsCompositing, offset, m, super.paint, oldLayer: _transformLayer.layer);
  }

  @override
  void dispose() {
    _transformLayer.layer = null;
    super.dispose();
  }
}
