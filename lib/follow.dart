import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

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

  Future<FollowResult> follow(BusStop stop, Arrival arrival) async {
    if (!supported) return FollowResult.unsupported;
    final result = await _channel.invokeMethod<String>('follow', {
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
