/// Lower-cases and strips Spanish accents so "jose" finds "José".
String foldText(String s) {
  const from = 'áàäâéèëêíìïîóòöôúùüûñç';
  const to = 'aaaaeeeeiiiioooouuuunc';
  final lower = s.toLowerCase();
  final out = StringBuffer();
  for (final ch in lower.split('')) {
    final i = from.indexOf(ch);
    out.write(i >= 0 ? to[i] : ch);
  }
  return out.toString();
}

String formatDistance(num meters) {
  if (meters < 1000) return '${meters.round()} m';
  return '${(meters / 1000).toStringAsFixed(1)} km';
}

String _two(int n) => n.toString().padLeft(2, '0');

String formatClock(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}';

String formatClockSeconds(DateTime t) => '${formatClock(t)}:${_two(t.second)}';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// "today", "tomorrow" or a short weekday name for [t], relative to [now].
String formatDay(DateTime t, DateTime now) {
  final days = DateTime(t.year, t.month, t.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  if (days == 0) return 'today';
  if (days == 1) return 'tomorrow';
  return _weekdays[t.weekday - 1];
}

/// "09:35", "tomorrow 07:00" or "Sun 00:00".
String formatDayClock(DateTime t, DateTime now) {
  final day = formatDay(t, now);
  return day == 'today' ? formatClock(t) : '$day ${formatClock(t)}';
}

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
