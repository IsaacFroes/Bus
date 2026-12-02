import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

import 'l10n/app_localizations.dart';

/// A published version of the app: a GitHub release with an APK.
class AppRelease {
  const AppRelease({required this.version, required this.apkUrl, required this.apkSize});

  /// "1.2.0", from the release's tag ("v1.2.0").
  final String version;
  final String apkUrl;
  final int apkSize;

  /// The release in GitHub's API answer, or null if it has no APK or its tag
  /// isn't a version.
  static AppRelease? fromJson(Map<String, dynamic> j) {
    final tag = '${j['tag_name'] ?? ''}';
    final version = tag.startsWith('v') ? tag.substring(1) : tag;
    final apk = [
      for (final a in (j['assets'] as List? ?? const []).whereType<Map<String, dynamic>>())
        if ('${a['name']}'.toLowerCase().endsWith('.apk')) a,
    ].firstOrNull;
    if (_parts(version) == null || apk == null) return null;
    return AppRelease(
      version: version,
      apkUrl: '${apk['browser_download_url']}',
      apkSize: (apk['size'] as num?)?.toInt() ?? 0,
    );
  }
}

/// "1.10.0" as [1, 10, 0]; a build number ("+3") is left out.
List<int>? _parts(String version) {
  final parts = [for (final p in version.split('+').first.split('.')) int.tryParse(p)];
  return parts.isEmpty || parts.contains(null) ? null : parts.cast<int>();
}

/// Whether version [a] comes after [b] ("1.10.0" after "1.9.2").
bool isNewerVersion(String a, String b) {
  final x = _parts(a), y = _parts(b);
  if (x == null || y == null) return false;
  for (var i = 0; i < x.length || i < y.length; i++) {
    final p = i < x.length ? x[i] : 0, q = i < y.length ? y[i] : 0;
    if (p != q) return p > q;
  }
  return false;
}

enum UpdateStatus { idle, checking, upToDate, checkFailed, available, downloading, installing, failed }

/// New versions of the app, from the GitHub releases of [repo]: checking for
/// one, and on Android downloading and installing it (MainActivity's
/// AppUpdater). Other platforms don't update themselves.
class AppUpdates extends ChangeNotifier {
  AppUpdates({http.Client? client, bool? supported, Future<String> Function()? installedVersion})
      : _client = client ?? http.Client(),
        supported = supported ?? (!kIsWeb && Platform.isAndroid),
        _installedVersion = installedVersion ?? (() async => (await PackageInfo.fromPlatform()).version) {
    if (this.supported && supported == null) _channel.setMethodCallHandler(_onCall);
  }

  static const repo = 'IsaacFroes/Bus';

  /// For testing the updater: a URL answering like GitHub's latest release,
  /// e.g. `--dart-define=UPDATES_FEED=http://10.0.2.2:8765/latest.json`.
  static const _feed = String.fromEnvironment('UPDATES_FEED');
  static const _channel = MethodChannel('salamanca_bus/update');

  final http.Client _client;
  final Future<String> Function() _installedVersion;

  /// Whether this app can install its own updates (Android).
  final bool supported;

  UpdateStatus status = UpdateStatus.idle;

  /// The version running, once known.
  String? installed;

  /// The newest release, once checked.
  AppRelease? latest;

  /// While downloading: 0 to 1.
  double progress = 0;

  /// After the last tap on Update: the user has to let the app install
  /// updates first (Android opened that setting).
  bool needsPermission = false;

  /// Looks for a release newer than the running version.
  Future<void> check() async {
    if (status == UpdateStatus.checking || status == UpdateStatus.downloading || status == UpdateStatus.installing) {
      return;
    }
    status = UpdateStatus.checking;
    notifyListeners();
    try {
      installed ??= await _installedVersion();
      final response = await _client.get(
        _feed.isEmpty ? Uri.https('api.github.com', '/repos/$repo/releases/latest') : Uri.parse(_feed),
        headers: {'Accept': 'application/vnd.github+json'},
      ).timeout(const Duration(seconds: 15));
      // 404: nothing published yet.
      if (response.statusCode != 200 && response.statusCode != 404) throw http.ClientException('${response.statusCode}');
      latest = response.statusCode == 200 ? AppRelease.fromJson(jsonDecode(response.body) as Map<String, dynamic>) : null;
      final newer = latest != null && isNewerVersion(latest!.version, installed!);
      status = newer ? UpdateStatus.available : UpdateStatus.upToDate;
    } catch (_) {
      status = UpdateStatus.checkFailed;
    }
    notifyListeners();
  }

  /// Downloads and installs [latest]. [t] gives the texts of the "was
  /// updated" notification.
  Future<void> install(AppLocalizations t) async {
    final release = latest;
    if (!supported || release == null) return;
    needsPermission = false;
    status = UpdateStatus.downloading;
    progress = 0;
    notifyListeners();
    try {
      final answer = await _channel.invokeMethod<String>('install', {
        'url': release.apkUrl,
        'size': release.apkSize,
        'labels': {
          'channel': t.updatesChannel,
          'updatedTitle': t.updatedTitle,
          'updatedText': t.updatedText('§1'),
        },
      });
      if (answer == 'permission') {
        needsPermission = true;
        status = UpdateStatus.available;
      }
    } on PlatformException {
      status = UpdateStatus.failed;
    }
    notifyListeners();
  }

  Future<void> _onCall(MethodCall call) async {
    switch (call.method) {
      case 'progress':
        progress = (call.arguments as num).toDouble();
        // Fully downloaded: Android installs it (or asks to confirm).
        if (progress >= 1) status = UpdateStatus.installing;
      case 'failed':
        // Declined on Android's confirmation screen: back to "available".
        status = call.arguments == 'aborted' ? UpdateStatus.available : UpdateStatus.failed;
    }
    notifyListeners();
  }
}
