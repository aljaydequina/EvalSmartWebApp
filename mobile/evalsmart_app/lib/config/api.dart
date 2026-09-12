import 'package:flutter/foundation.dart';

class ApiConfig {
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://127.0.0.1:8000/api/accounts';
    }

    return 'http://127.0.0.1:8000/api/accounts';
  }
}