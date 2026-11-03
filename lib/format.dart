String formatDistance(num meters) {
  if (meters < 1000) return '${meters.round()} m';
  return '${(meters / 1000).toStringAsFixed(1)} km';
}

String _two(int n) => n.toString().padLeft(2, '0');

String formatClock(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}';

String formatClockSeconds(DateTime t) => '${formatClock(t)}:${_two(t.second)}';

/// Time to arrival: "Arriving", "in 4 min", or "at 09:15" when far away.
String formatEta(DateTime expected, DateTime now) {
  final seconds = expected.difference(now).inSeconds;
  if (seconds <= 30) return 'Arriving';
  final minutes = (seconds / 60).round();
  if (minutes >= 60) return 'at ${formatClock(expected)}';
  return 'in $minutes min';
}

String? formatDelay(Duration? delay) {
  if (delay == null) return null;
  final m = delay.inMinutes;
  if (m == 0) return 'on time';
  return m > 0 ? '$m min late' : '${-m} min early';
}

/// Walking time at roughly 4.8 km/h.
String formatWalk(num meters) {
  final minutes = (meters / 80).ceil();
  return minutes <= 1 ? '1 min walk' : '$minutes min walk';
}
