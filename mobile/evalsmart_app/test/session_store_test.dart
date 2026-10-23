import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:evalsmart_app/services/session_store.dart';

String _token(DateTime expiry) {
  String part(Map<String, dynamic> value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  return '${part({'alg': 'HS256'})}.'
      '${part({'exp': expiry.millisecondsSinceEpoch ~/ 1000})}.signature';
}

void main() {
  final now = DateTime(2026, 10, 23, 9);

  test('a token with time left keeps the session', () {
    final token = _token(now.add(const Duration(hours: 8)));
    expect(SessionStore.isExpired(token, now: now), isFalse);
  });

  test('an expired or nearly expired token opens the login page', () {
    expect(SessionStore.isExpired(_token(now), now: now), isTrue);
    final soon = _token(now.add(const Duration(seconds: 30)));
    expect(SessionStore.isExpired(soon, now: now), isTrue);
  });

  test('a damaged token opens the login page', () {
    expect(SessionStore.isExpired('', now: now), isTrue);
    expect(SessionStore.isExpired('a.b.c', now: now), isTrue);
  });
}
