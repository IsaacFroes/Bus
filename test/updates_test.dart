import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:salamanca_bus/api.dart';
import 'package:salamanca_bus/app_state.dart';
import 'package:salamanca_bus/l10n/app_localizations.dart';
import 'package:salamanca_bus/updates.dart';
import 'package:salamanca_bus/widgets/update_banner.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// GitHub's answer for the latest release, tagged [tag].
Map<String, Object> release(String tag, {bool apk = true}) => {
      'tag_name': tag,
      'html_url': 'https://github.com/IsaacFroes/Bus/releases/tag/$tag',
      'assets': [
        {'name': 'notes.txt', 'browser_download_url': 'https://example.org/notes.txt', 'size': 10},
        if (apk)
          {
            'name': 'BusesDeSalamanca-${tag.substring(1)}.apk',
            'browser_download_url': 'https://github.com/IsaacFroes/Bus/releases/download/$tag/app.apk',
            'size': 59017053,
          },
      ],
    };

/// Updates checked against GitHub's API answering [status] and [body], and
/// its website redirecting to [websiteTo] (when given; failing otherwise).
AppUpdates updatesFrom(int status, Object body, {String installed = '1.1.0', String? websiteTo}) => AppUpdates(
      supported: true,
      installedVersion: () async => installed,
      client: MockClient((request) async {
        if (request.url.host == 'github.com') {
          expect(request.url.toString(), 'https://github.com/IsaacFroes/Bus/releases/latest');
          if (websiteTo == null) return http.Response('', 500);
          return http.Response('', 302, headers: {'location': websiteTo});
        }
        expect(request.url.toString(), 'https://api.github.com/repos/IsaacFroes/Bus/releases/latest');
        return http.Response(jsonEncode(body), status);
      }),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('versions compare by number, not as text', () {
    expect(isNewerVersion('1.10.0', '1.9.2'), isTrue);
    expect(isNewerVersion('1.1.1', '1.1.0'), isTrue);
    expect(isNewerVersion('2.0', '1.9.9'), isTrue);
    expect(isNewerVersion('1.1.0', '1.1.0+5'), isFalse);
    expect(isNewerVersion('1.1.0', '1.1'), isFalse);
    expect(isNewerVersion('1.0.9', '1.1.0'), isFalse);
    expect(isNewerVersion('beta', '1.0.0'), isFalse);
  });

  test('a release gives its version and its APK', () {
    final r = AppRelease.fromJson(release('v1.2.0'))!;
    expect((r.version, r.apkSize), ('1.2.0', 59017053));
    expect(r.apkUrl, endsWith('/v1.2.0/app.apk'));
    expect(AppRelease.fromJson(release('v1.2.0', apk: false)), isNull);
    expect(AppRelease.fromJson(release('vlatest')), isNull);
  });

  test('when the API refuses (too many requests from one address), the website tells', () async {
    final limited = {'message': 'API rate limit exceeded'};
    final newer = updatesFrom(403, limited, websiteTo: 'https://github.com/IsaacFroes/Bus/releases/tag/v1.3.0');
    await newer.check();
    expect(newer.status, UpdateStatus.available);
    expect(newer.latest!.version, '1.3.0');
    expect(newer.latest!.apkUrl, 'https://github.com/IsaacFroes/Bus/releases/download/v1.3.0/BusesDeSalamanca-1.3.0.apk');
    expect(newer.latest!.apkSize, 0);

    final same = updatesFrom(403, limited, installed: '1.3.0', websiteTo: 'https://github.com/IsaacFroes/Bus/releases/tag/v1.3.0');
    await same.check();
    expect(same.status, UpdateStatus.upToDate);

    // No releases: the website shows the (empty) list.
    final none = updatesFrom(403, limited, websiteTo: 'https://github.com/IsaacFroes/Bus/releases');
    await none.check();
    expect((none.status, none.latest), (UpdateStatus.upToDate, null));

    final down = updatesFrom(403, limited);
    await down.check();
    expect(down.status, UpdateStatus.checkFailed);
  });

  test('checking finds a newer version, or none', () async {
    final newer = updatesFrom(200, release('v1.2.0'));
    await newer.check();
    expect(newer.status, UpdateStatus.available);
    expect(newer.latest!.version, '1.2.0');

    final same = updatesFrom(200, release('v1.1.0'));
    await same.check();
    expect(same.status, UpdateStatus.upToDate);

    final none = updatesFrom(404, {'message': 'Not Found'});
    await none.check();
    expect(none.status, UpdateStatus.upToDate);

    final down = updatesFrom(503, {'message': 'Unavailable'});
    await down.check();
    expect(down.status, UpdateStatus.checkFailed);
  });

  test('"Later" hides the notice for a day', () async {
    var now = DateTime(2026, 12, 3, 9);
    final state = AppState(
      api: BusApi(client: MockClient((_) async => http.Response('{"data":[]}', 200))),
      updates: updatesFrom(200, release('v1.2.0')),
      clock: () => now,
    );
    await state.loadLocal();
    expect(state.autoUpdate, isTrue);
    expect(state.showUpdateBanner, isFalse);
    await state.checkForUpdates();
    expect(state.showUpdateBanner, isTrue);

    state.dismissUpdate();
    expect(state.showUpdateBanner, isFalse);
    now = now.add(const Duration(hours: 25));
    expect(state.showUpdateBanner, isTrue);
  });

  testWidgets('the notice appears above the tabs without resetting them', (tester) async {
    final state = AppState(
      api: BusApi(client: MockClient((_) async => http.Response('{"data":[]}', 200))),
      updates: updatesFrom(200, release('v1.2.0')),
    );
    await tester.runAsync(state.loadLocal);
    final field = GlobalKey<EditableTextState>();
    await tester.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: WithUpdateBanner(child: Material(child: TextField(controller: TextEditingController(), key: field))),
        ),
      ),
    ));
    await tester.enterText(find.byType(TextField), 'stop 39');
    expect(find.text('Version 1.2.0 is available'), findsNothing);

    await tester.runAsync(state.checkForUpdates);
    await tester.pump();
    expect(find.text('Version 1.2.0 is available'), findsOneWidget);
    expect(find.text('Update'), findsOneWidget);
    // Same field, same text: the tab below wasn't rebuilt from scratch.
    expect(find.text('stop 39'), findsOneWidget);

    await tester.tap(find.text('Later'));
    await tester.pump();
    expect(find.text('Version 1.2.0 is available'), findsNothing);
    expect(find.text('stop 39'), findsOneWidget);
  });
}
