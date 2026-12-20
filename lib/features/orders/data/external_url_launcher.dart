import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Launches external HTTPS URLs such as WhatsApp deep links safely.
abstract interface class ExternalUrlLauncher {
  Future<bool> openUrl(Uri uri);
}

/// Android system-channel implementation opening approved WhatsApp URLs.
class MethodChannelExternalUrlLauncher implements ExternalUrlLauncher {
  MethodChannelExternalUrlLauncher({MethodChannel? systemChannel})
      : _systemChannel =
            systemChannel ?? const MethodChannel('com.fasalguard.app/system');

  final MethodChannel _systemChannel;

  @override
  Future<bool> openUrl(Uri uri) async {
    if (kIsWeb || !Platform.isAndroid) {
      return false;
    }
    try {
      final opened = await _systemChannel.invokeMethod<bool>(
        'openExternalUrl',
        <String, dynamic>{'url': uri.toString()},
      );
      return opened ?? false;
    } catch (_) {
      return false;
    }
  }
}
