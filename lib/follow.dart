import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'l10n/app_localizations.dart';
import 'models.dart';
import 'widgets/line_badge.dart';

/// Result of asking to follow a bus.
enum FollowResult { following, notificationsDenied, unsupported }

/// Follows buses in the Android notification tray: arrival time and distance
/// to the stop, kept up to date while the app is closed (a Live Update on
/// Android 16, so also in the status bar and on the lock screen).
///
/// The work happens in BusFollowService on the Android side.
class BusFollower extends ChangeNotifier {
  BusFollower({bool? supported, MethodChannel? channel})
      : supported = supported ?? (!kIsWeb && Platform.isAndroid),
        _channel = channel ?? const MethodChannel('salamanca_bus/follow') {
    if (this.supported) {
      _channel.setMethodCallHandler(_handle);
      sync();
    }
  }

  /// Only Android can keep a notification updated from the background.
  final bool supported;
  final MethodChannel _channel;
  Set<String> _followed = const {};

  /// Called when a followed bus's notification is tapped.
  void Function(String stopRef)? onOpenStop;

  static String keyOf(String stopRef, String vehicleId) => '$stopRef|$vehicleId';

  bool isFollowing(String stopRef, String vehicleId) => _followed.contains(keyOf(stopRef, vehicleId));

  Future<FollowResult> follow(BusStop stop, Arrival arrival, AppLocalizations t) async {
    if (!supported) return FollowResult.unsupported;
    final result = await _channel.invokeMethod<String>('follow', {
      'labels': notificationLabels(t),
      'stopRef': stop.ref,
      'stopName': stop.name,
      'lineRef': arrival.lineRef,
      'destination': arrival.destination,
      'vehicleId': arrival.vehicleId,
      'expected': arrival.expected.millisecondsSinceEpoch,
      'distance': ?arrival.distanceMeters,
      'color': LineColors.of(arrival.lineRef).toARGB32(),
    });
    await sync();
    return switch (result) {
      'ok' => FollowResult.following,
      'denied' => FollowResult.notificationsDenied,
      _ => FollowResult.unsupported,
    };
  }

  Future<void> unfollow(String stopRef, String vehicleId) async {
    if (!supported) return;
    await _channel.invokeMethod<void>('unfollow', keyOf(stopRef, vehicleId));
    await sync();
  }

  /// The notification's texts in the app's language, for BusFollowService:
  /// "§1", "§2" stand for the values it fills in.
  static Map<String, String> notificationLabels(AppLocalizations t) {
    const n = 987654; // a number no text contains, swapped for the marker
    String number(String s) => s.replaceAll('$n', '§1');
    return {
      'atStop': t.atTheStop,
      'arriving': t.etaArriving,
      'atTime': t.etaAt('§1'),
      'inMin': number(t.etaIn(n)),
      'chipNow': t.notifChipNow,
      'chipMin': number(t.minutesSpan(n)),
      'away': t.away('§1'),
      'due': t.notifDue('§1'),
      'noUpdate': t.notifNoUpdate('§1'),
      'stopFollowing': t.notifStopFollowing,
      'reached': t.notifReached('§1', '§2'),
      'headingTo': t.notifHeadingTo('§1'),
      'lost': t.notifLost('§1'),
      'lostText': t.notifLostText('§1'),
      'tooLong': t.stoppedFollowing('§1'),
      'tooLongText': t.notifTooLongText,
      'channel': t.notifChannel,
      'channelDesc': t.notifChannelDesc,
    };
  }

  /// Opens the app's notification settings (after notifications were denied).
  Future<void> openSettings() => _channel.invokeMethod<void>('openSettings');

  /// The stop whose notification launched the app, if any.
  Future<String?> takeLaunchStop() async =>
      supported ? _channel.invokeMethod<String>('takeLaunchStop') : null;

  /// Reloads which buses are followed (they end on their own when they arrive).
  Future<void> sync() async {
    final keys = await _channel.invokeListMethod<String>('followed') ?? const [];
    if (setEquals(keys.toSet(), _followed)) return;
    _followed = keys.toSet();
    notifyListeners();
  }

  Future<void> _handle(MethodCall call) async {
    switch (call.method) {
      case 'changed':
        await sync();
      case 'openStop':
        onOpenStop?.call(call.arguments as String);
    }
  }
}
