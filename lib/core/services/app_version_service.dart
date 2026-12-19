import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Immutable app version and Android build number metadata.
@immutable
class AppVersionInfo {
  const AppVersionInfo({
    required this.versionName,
    required this.buildNumber,
  });

  /// Fallback values matching `pubspec.yaml` (`version: 1.0.0+1`) when not
  /// running on Android (for example, desktop or widget test hosts).
  static const AppVersionInfo fallback = AppVersionInfo(
    versionName: '1.0.0',
    buildNumber: '1',
  );

  final String versionName;
  final String buildNumber;
}

const MethodChannel _appSystemChannel = MethodChannel(
  'com.fasalguard.app/system',
);

/// Reads the installed Android package version & build number via the existing
/// system [MethodChannel], falling back safely to [AppVersionInfo.fallback].
final appVersionProvider = FutureProvider<AppVersionInfo>((ref) async {
  if (kIsWeb || !Platform.isAndroid) {
    return AppVersionInfo.fallback;
  }
  try {
    final result = await _appSystemChannel.invokeMapMethod<String, dynamic>(
      'getAppVersion',
    );
    final versionName = result?['versionName'];
    final buildNumber = result?['buildNumber'];
    if (versionName is String &&
        versionName.trim().isNotEmpty &&
        buildNumber is String &&
        buildNumber.trim().isNotEmpty) {
      return AppVersionInfo(
        versionName: versionName.trim(),
        buildNumber: buildNumber.trim(),
      );
    }
  } catch (_) {
    // Fall back gracefully when platform channel is unavailable.
  }
  return AppVersionInfo.fallback;
});
