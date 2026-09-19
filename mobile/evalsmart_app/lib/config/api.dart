import 'package:flutter/foundation.dart';

class ApiConfig {
  static String get baseUrl {
    // Flutter Web runs in the browser on the same PC as Django.
    if (kIsWeb) {
      return 'http://127.0.0.1:8000/api/accounts';
    }

    // Android Emulator cannot use 127.0.0.1 to reach the PC.
    // 10.0.2.2 is the Android Emulator alias for the host machine.
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/accounts';
    }

    // iOS Simulator / desktop development can use localhost.
    return 'http://127.0.0.1:8000/api/accounts';
  }
}
