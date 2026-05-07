import 'package:flutter/foundation.dart';

class AppConfig {
  static const String _overrideApiBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get apiBaseUrl {
    if (_overrideApiBaseUrl.isNotEmpty) {
      return _overrideApiBaseUrl;
    }

    if (kIsWeb) {
      return 'http://localhost:4000/api';
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://192.168.1.2:4000/api';
      case TargetPlatform.windows:
      case TargetPlatform.macOS:
      case TargetPlatform.linux:
      case TargetPlatform.iOS:
      case TargetPlatform.fuchsia:
        return 'http://localhost:4000/api';
    }
  }

  static String get apiBaseUrlHint {
    if (_overrideApiBaseUrl.isNotEmpty) {
      return 'Current API_BASE_URL override is $apiBaseUrl.';
    }

    if (kIsWeb) {
      return 'Web/Chrome uses http://localhost:4000/api by default. '
          'Make sure the backend is running on your PC.';
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'Android default is emulator mode: http://10.0.2.2:4000/api. '
          'If you are using a real phone, connect phone and PC to the same Wi-Fi and run with your PC IP, '
          'for example --dart-define=API_BASE_URL=http://192.168.1.3:4000/api.';
    }

    return 'Desktop builds should use http://localhost:4000/api. '
        'Make sure the backend is running.';
  }

  static String get platformSetupHint {
    if (_overrideApiBaseUrl.isNotEmpty) {
      return 'Using custom API URL: $apiBaseUrl';
    }

    if (kIsWeb) {
      return 'Platform: Web. Expected API: http://localhost:4000/api';
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Platform: Android. Emulator uses 10.0.2.2. Real phone must use your PC local IP.';
      case TargetPlatform.windows:
      case TargetPlatform.macOS:
      case TargetPlatform.linux:
        return 'Platform: Desktop. Expected API: http://localhost:4000/api';
      case TargetPlatform.iOS:
        return 'Platform: iPhone/iPad. Use your Mac local IP for a real device.';
      case TargetPlatform.fuchsia:
        return 'Platform: Fuchsia. Configure API_BASE_URL manually if needed.';
    }
  }
}
