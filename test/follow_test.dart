import 'dart:ui' show Locale;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:salamanca_bus/follow.dart';
import 'package:salamanca_bus/l10n/app_localizations.dart';
import 'package:salamanca_bus/models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final en = lookupAppLocalizations(const Locale('en'));
  const channel = MethodChannel('salamanca_bus/follow');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  const stop = BusStop(ref: '101', name: 'Plaza Mayor', position: LatLng(40.965, -5.664), lines: ['4']);
  final arrival = Arrival(
    lineRef: '4',
    lineName: 'Cementerio - Puente Ladrillo',
    expected: DateTime.utc(2026, 11, 8, 12, 5),
    vehicleId: '158',
    directionName: 'Puente Ladrillo (309) > Cementerio (295)',
    distanceMeters: 1367,
  );

  /// The Android side: remembers followed keys, answers [followAnswer].
  late Set<String> followed;
  late List<MethodCall> calls;
  var followAnswer = 'ok';
  setUp(() {
    followed = {};
    calls = [];
    followAnswer = 'ok';
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'followed':
          return followed.toList();
        case 'follow':
          final args = call.arguments as Map;
          if (followAnswer == 'ok') followed.add('${args['stopRef']}|${args['vehicleId']}');
          return followAnswer;
        case 'unfollow':
          followed.remove(call.arguments);
      }
      return null;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  /// Sends a call from the Android side to the app.
  Future<void> fromAndroid(String method, [Object? args]) async {
    await messenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(MethodCall(method, args)),
      (_) {},
    );
  }

  test('following sends the bus and the stop, and marks the bus followed', () async {
    final follower = BusFollower(supported: true);
    expect(await follower.follow(stop, arrival, en), FollowResult.following);

    final args = calls.firstWhere((c) => c.method == 'follow').arguments as Map;
    expect(args['stopRef'], '101');
    expect(args['stopName'], 'Plaza Mayor');
    expect(args['lineRef'], '4');
    expect(args['destination'], 'Cementerio');
    expect(args['vehicleId'], '158');
    expect(args['expected'], arrival.expected.millisecondsSinceEpoch);
    expect(args['distance'], 1367);
    expect(args['color'], isA<int>());
    // The notification's texts, with markers for the service to fill in.
    expect((args['labels'] as Map)['inMin'], 'in §1 min');
    expect((args['labels'] as Map)['reached'], 'Bus §1 has reached §2');
    expect(follower.isFollowing('101', '158'), isTrue);

    await follower.unfollow('101', '158');
    expect(follower.isFollowing('101', '158'), isFalse);
  });

  test('reports denied notifications', () async {
    followAnswer = 'denied';
    final follower = BusFollower(supported: true);
    expect(await follower.follow(stop, arrival, en), FollowResult.notificationsDenied);
    expect(follower.isFollowing('101', '158'), isFalse);
  });

  test('picks up buses that stopped being followed on the Android side', () async {
    followed = {'101|158'};
    final follower = BusFollower(supported: true);
    await follower.sync();
    expect(follower.isFollowing('101', '158'), isTrue);

    var notified = false;
    follower.addListener(() => notified = true);
    followed.clear(); // the bus arrived
    await fromAndroid('changed');
    expect(notified, isTrue);
    expect(follower.isFollowing('101', '158'), isFalse);
  });

  test('a tapped notification opens its stop', () async {
    final follower = BusFollower(supported: true);
    String? opened;
    follower.onOpenStop = (ref) => opened = ref;
    await fromAndroid('openStop', '101');
    expect(opened, '101');
  });

  test('does nothing off Android', () async {
    final follower = BusFollower(supported: false);
    expect(await follower.follow(stop, arrival, en), FollowResult.unsupported);
    expect(calls, isEmpty);
  });
}
