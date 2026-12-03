import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../app_state.dart';
import '../models.dart';
import '../themes/app_look.dart';
import 'bus_map.dart';

/// Live buses on a map, moving smoothly between position updates (see
/// [BusTracker]). Give it the latest [vehicles] each time they're fetched.
class LiveBusLayer extends StatefulWidget {
  const LiveBusLayer({super.key, required this.vehicles, this.onTap, this.where});

  final List<Vehicle> vehicles;
  final void Function(Vehicle vehicle)? onTap;

  /// Only buses whose shown position passes this test are drawn.
  final bool Function(LatLng position)? where;

  @override
  State<LiveBusLayer> createState() => _LiveBusLayerState();
}

class _LiveBusLayerState extends State<LiveBusLayer> with SingleTickerProviderStateMixin {
  /// Redraw rate while buses move: plenty for a few metres per second.
  static const _frame = Duration(milliseconds: 50);

  late final Ticker _ticker = createTicker(_tick);
  Duration _lastFrame = Duration.zero;

  @override
  void initState() {
    super.initState();
    _observe();
    _ticker.start();
  }

  @override
  void didUpdateWidget(LiveBusLayer old) {
    super.didUpdateWidget(old);
    if (!identical(old.vehicles, widget.vehicles)) _observe();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _observe() => AppScope.of(context, listen: false).buses.observe(widget.vehicles, DateTime.now());

  void _tick(Duration elapsed) {
    if (elapsed - _lastFrame < _frame) return;
    _lastFrame = elapsed;
    final tracker = AppScope.of(context, listen: false).buses;
    final now = DateTime.now();
    if (widget.vehicles.any((v) => tracker.isMoving(v.id, now))) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final tracker = AppScope.of(context, listen: false).buses;
    final now = DateTime.now();
    final where = widget.where;
    final onTap = widget.onTap;
    final look = AppLook.of(context);
    return MarkerLayer(markers: [
      for (final v in widget.vehicles)
        if (tracker.positionAt(v.id, now) case final shown?)
          if (where == null || where(shown.position))
            busMarker(
              look,
              shown.position,
              v.lineRef,
              bearing: shown.bearing,
              onTap: onTap == null ? null : () => onTap(v),
            ),
    ]);
  }
}
