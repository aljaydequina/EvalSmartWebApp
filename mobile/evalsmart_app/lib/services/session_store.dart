import 'dart:convert';

import 'session_storage_native.dart'
    if (dart.library.html) 'session_storage_web.dart'
    as storage;

/// Restores the signed-in portal after a browser refresh. Each tab keeps its
/// own session, so two accounts can stay open side by side.
class SessionStore {
  static const _key = 'optiq.session';

  // Only what the dashboards need; the refresh token is not stored.
  static const _fields = [
    'access',
    'role',
    'username',
    'display_name',
    'student_number',
    'school_email',
  ];

  static void save(Map<String, dynamic> login) {
    storage.writeSession(
      _key,
      jsonEncode({for (final field in _fields) field: login[field]}),
    );
  }

  static Map<String, dynamic>? restore({DateTime? now}) {
    final raw = storage.readSession(_key);
    if (raw == null) return null;
    try {
      final session = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      if (isExpired(session['access']?.toString() ?? '', now: now)) {
        clear();
        return null;
      }
      return session;
    } catch (_) {
      clear();
      return null;
    }
  }

  static bool _startupChecked = false;

  /// The stored session on the first call after the page loads only. Later
  /// visits to the login page are logouts, which must not reopen a portal.
  static Map<String, dynamic>? restoreOnStartup({DateTime? now}) {
    if (_startupChecked) return null;
    _startupChecked = true;
    return restore(now: now);
  }

  static void clear() => storage.removeSession(_key);

  /// Reads the token's own expiry so an expired session opens the login page.
  static bool isExpired(String token, {DateTime? now}) {
    final parts = token.split('.');
    if (parts.length != 3) return true;
    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      final expiry = payload is Map ? payload['exp'] : null;
      if (expiry is! num) return true;
      final seconds = (now ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000;
      // A one-minute margin avoids opening a portal that expires right away.
      return seconds >= expiry - 60;
    } catch (_) {
      return true;
    }
  }
}
