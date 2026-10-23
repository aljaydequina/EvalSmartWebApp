@TestOn('browser')
library;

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

  tearDown(SessionStore.clear);

  test('a refresh restores the signed-in portal without the refresh token', () {
    SessionStore.save({
      'access': _token(now.add(const Duration(hours: 8))),
      'refresh': 'refresh-token',
      'role': 'INSTRUCTOR',
      'username': 'teacher_1',
    });
    final session = SessionStore.restore(now: now)!;
    expect(session['role'], 'INSTRUCTOR');
    expect(session['username'], 'teacher_1');
    expect(session.containsKey('refresh'), isFalse);
  });

  test('logout clears the stored session', () {
    SessionStore.save({
      'access': _token(now.add(const Duration(hours: 8))),
      'role': 'INSTRUCTOR',
    });
    SessionStore.clear();
    expect(SessionStore.restore(now: now), isNull);
  });

  test('an expired session is removed instead of restored', () {
    SessionStore.save({'access': _token(now), 'role': 'INSTRUCTOR'});
    expect(SessionStore.restore(now: now), isNull);
    expect(SessionStore.restore(now: now.subtract(const Duration(hours: 1))), isNull);
  });
}
