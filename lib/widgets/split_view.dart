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
            onDrag: (d) => setState(() => _widths[widget.id] = (width - d).clamp(_minListWidth, max)),
            onReset: _reset,
          ),
          SizedBox(width: width, child: widget.list),
        ]);
      }
      final height = constraints.maxHeight;
      final maxMap = (height - _minList).clamp(_minMap, double.infinity);
      final mapHeight = (_fraction * height).clamp(_minMap, maxMap);
      return Column(children: [
        SizedBox(height: mapHeight, child: widget.map),
        _Handle(
          axis: Axis.horizontal,
          onDrag: (d) => setState(() => _fractions[widget.id] = ((mapHeight + d).clamp(_minMap, maxMap)) / height),
          onReset: _reset,
        ),
        Expanded(child: widget.list),
      ]);
    });
  }
}

/// The divider: a bar with a grip, dragged along the other axis.
class _Handle extends StatelessWidget {
  const _Handle({required this.axis, required this.onDrag, required this.onReset});

  /// Axis.horizontal for a horizontal bar (dragged up and down).
  final Axis axis;
  final ValueChanged<double> onDrag;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final horizontal = axis == Axis.horizontal;
    const thickness = 14.0;
    final grip = Container(
      width: horizontal ? 36 : 4,
      height: horizontal ? 4 : 36,
      decoration: BoxDecoration(color: scheme.outline, borderRadius: BorderRadius.circular(2)),
    );
    return MouseRegion(
      cursor: horizontal ? SystemMouseCursors.resizeRow : SystemMouseCursors.resizeColumn,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        dragStartBehavior: DragStartBehavior.down,
        onVerticalDragUpdate: horizontal ? (d) => onDrag(d.delta.dy) : null,
        onHorizontalDragUpdate: horizontal ? null : (d) => onDrag(d.delta.dx),
        onDoubleTap: onReset,
        child: Container(
          width: horizontal ? double.infinity : thickness,
          height: horizontal ? thickness : double.infinity,
          color: scheme.surfaceContainerHigh,
          alignment: Alignment.center,
          child: grip,
        ),
      ),
    );
  }
}
