import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// A map and a list separated by a draggable divider: side by side on wide
/// windows (list on the right), stacked on narrow ones (map on top).
///
/// The divider position is remembered per [id] for the session, and a
/// double-tap on it restores the default.
class MapListSplit extends StatefulWidget {
  const MapListSplit({
    super.key,
    required this.id,
    required this.map,
    required this.list,
    this.mapFraction = 0.4,
    this.listWidth = 420,
  });

  final String id;
  final Widget map;
  final Widget list;

  /// Share of the height the map takes when stacked.
  final double mapFraction;

  /// Width of the list panel when side by side.
  final double listWidth;

  static const wideBreakpoint = 900.0;

  @override
  State<MapListSplit> createState() => _MapListSplitState();
}

class _MapListSplitState extends State<MapListSplit> {
  static final _fractions = <String, double>{};
  static final _widths = <String, double>{};

  static const _minMap = 80.0;
  static const _minList = 160.0;
  static const _minListWidth = 280.0;
  static const _minMapWidth = 240.0;

  /// Map height or list width when the current drag started.
  double _dragStart = 0;

  double get _fraction => _fractions[widget.id] ?? widget.mapFraction;
  double get _width => _widths[widget.id] ?? widget.listWidth;

  void _reset() => setState(() {
        _fractions.remove(widget.id);
        _widths.remove(widget.id);
      });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth >= MapListSplit.wideBreakpoint) {
        final max = constraints.maxWidth - _minMapWidth;
        final width = _width.clamp(_minListWidth, max);
        return Row(children: [
          Expanded(child: widget.map),
          _Handle(
            axis: Axis.vertical,
            onStart: () => _dragStart = width,
            // Dragging right shrinks the list on the right.
            onDrag: (moved) => setState(() => _widths[widget.id] = (_dragStart - moved).clamp(_minListWidth, max)),
            onReset: _reset,
          ),
          // Clear of the home indicator and rounded corners (iPhone, iPad).
          SizedBox(width: width, child: SafeArea(top: false, left: false, child: widget.list)),
        ]);
      }
      final height = constraints.maxHeight;
      final maxMap = (height - _minList).clamp(_minMap, double.infinity);
      final mapHeight = (_fraction * height).clamp(_minMap, maxMap);
      return Column(children: [
        // The map isn't at the bottom of the screen, so the home indicator
        // doesn't cover it.
        SizedBox(
          height: mapHeight,
          child: MediaQuery.removePadding(context: context, removeBottom: true, child: widget.map),
        ),
        _Handle(
          axis: Axis.horizontal,
          onStart: () => _dragStart = mapHeight,
          onDrag: (moved) =>
              setState(() => _fractions[widget.id] = (_dragStart + moved).clamp(_minMap, maxMap) / height),
          onReset: _reset,
        ),
        Expanded(child: SafeArea(top: false, child: widget.list)),
      ]);
    });
  }
}

/// The divider: a bar with a grip, dragged along the other axis.
///
/// Reports the total distance moved since the drag started (not per-event
/// deltas), so the divider stays under the finger even when several pointer
/// events arrive between frames.
class _Handle extends StatefulWidget {
  const _Handle({required this.axis, required this.onStart, required this.onDrag, required this.onReset});

  /// Axis.horizontal for a horizontal bar (dragged up and down).
  final Axis axis;
  final VoidCallback onStart;
  final ValueChanged<double> onDrag;
  final VoidCallback onReset;

  @override
  State<_Handle> createState() => _HandleState();
}

class _HandleState extends State<_Handle> {
  Offset _origin = Offset.zero;

  bool get _horizontal => widget.axis == Axis.horizontal;

  void _start(DragStartDetails d) {
    _origin = d.globalPosition;
    widget.onStart();
  }

  void _update(DragUpdateDetails d) {
    final moved = d.globalPosition - _origin;
    widget.onDrag(_horizontal ? moved.dy : moved.dx);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const thickness = 16.0;
    final grip = Container(
      width: _horizontal ? 40 : 4,
      height: _horizontal ? 4 : 40,
      decoration: BoxDecoration(color: scheme.outline, borderRadius: BorderRadius.circular(2)),
    );
    return MouseRegion(
      cursor: _horizontal ? SystemMouseCursors.resizeRow : SystemMouseCursors.resizeColumn,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        dragStartBehavior: DragStartBehavior.down,
        onVerticalDragStart: _horizontal ? _start : null,
        onVerticalDragUpdate: _horizontal ? _update : null,
        onHorizontalDragStart: _horizontal ? null : _start,
        onHorizontalDragUpdate: _horizontal ? null : _update,
        onDoubleTap: widget.onReset,
        child: Container(
          width: _horizontal ? double.infinity : thickness,
          height: _horizontal ? thickness : double.infinity,
          color: scheme.surfaceContainerHigh,
          alignment: Alignment.center,
          child: grip,
        ),
      ),
    );
  }
}
