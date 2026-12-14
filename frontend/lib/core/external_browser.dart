import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'app_config.dart';

/// Opens a URL in the device's default browser via a native Android intent.
class ExternalBrowser {
  ExternalBrowser._();

  static const _channel = MethodChannel('com.example.reppo/external_browser');

  static String get oauthLoginUrl =>
      '${AppConfig.apiBaseUrl}/oauth2/authorization/github';

  static Future<void> launch(String url) async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await _channel.invokeMethod<void>('launch', {'url': url});
      return;
    }
    throw UnsupportedError(
      'External browser launch is only supported on Android.',
    );
  }

  static Future<String?> getInitialAuthUri() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return _channel.invokeMethod<String>('getInitialAuthUri');
    }

    return null;
  }

  static void setAuthCallback(void Function(String uri)? onAuthCallback) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'authCallback') {
        final uri = call.arguments as String;
        onAuthCallback?.call(uri);
      }
    });
  }
}
