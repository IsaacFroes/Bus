import 'package:intl/intl.dart';

import 'l10n/app_localizations.dart';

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

/// "today", "tomorrow" or a short weekday name for [time], relative to [now].
String formatDay(AppLocalizations t, DateTime time, DateTime now) {
  final days = DateTime(time.year, time.month, time.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  if (days == 0) return t.today;
  if (days == 1) return t.tomorrow;
  return DateFormat.E(t.localeName).format(time);
}

/// "09:35", "tomorrow 07:00" or "Sun 00:00".
String formatDayClock(AppLocalizations t, DateTime time, DateTime now) {
  final day = formatDay(t, time, now);
  return day == t.today ? formatClock(time) : '$day ${formatClock(time)}';
}

/// "1 Dec 2026" in the app's language.
String formatDate(AppLocalizations t, DateTime day) => DateFormat.yMMMd(t.localeName).format(day);

/// Time to arrival: "Arriving", "in 4 min", or "at 09:15" when far away.
String formatEta(AppLocalizations t, DateTime expected, DateTime now) {
  final seconds = expected.difference(now).inSeconds;
  if (seconds <= 30) return t.etaArriving;
  final minutes = (seconds / 60).round();
  if (minutes >= 60) return t.etaAt(formatClock(expected));
  return t.etaIn(minutes);
}

/// "2 min ago", or "Just now" within the first minute, for a bus that went
/// by at [at].
String formatAgo(AppLocalizations t, DateTime at, DateTime now) {
  final minutes = now.difference(at).inMinutes;
  return minutes < 1 ? t.passedJustNow : t.passedAgo(minutes);
}

String? formatDelay(AppLocalizations t, Duration? delay) {
  if (delay == null) return null;
  final m = delay.inMinutes;
  if (m == 0) return t.onTime;
  return m > 0 ? t.minLate(m) : t.minEarly(-m);
}

/// Walking time at roughly 4.8 km/h.
String formatWalk(AppLocalizations t, num meters) {
  final minutes = (meters / 80).ceil();
  return t.walk(minutes < 1 ? 1 : minutes);
}
