// جلسة Supabase وهمية لاختبارات الشاشات التي تقرأ المستخدم الحالي. بلا شبكة.
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// عميل HTTP وهمي: يعيد JSON لمسارات REST/RPC المسجّلة، وإلا 400 كما كان.
class FakeRest extends http.BaseClient {
  FakeRest(this.routes);
  final Map<String, Object> routes;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    for (final e in routes.entries) {
      if (path.endsWith(e.key)) {
        final body = utf8.encode(jsonEncode(e.value));
        return http.StreamedResponse(
          Stream.value(body),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }
    }
    // ignore: avoid_print
    if (const bool.fromEnvironment('AUDIT_DEBUG')) print('FAKE400 ${request.method} ${request.url}');
    return http.StreamedResponse(
      Stream.value(utf8.encode('{}')),
      400,
      request: request,
      headers: {'content-type': 'application/json'},
    );
  }
}

Future<void> initFakeSupabaseSession({Map<String, Object>? routes}) async {
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
  // ignore: deprecated_member_use
  await Supabase.initialize(
    url: 'https://audit.invalid',
    // ignore: deprecated_member_use
    anonKey: 'audit',
    httpClient: routes == null ? null : FakeRest(routes),
  );
  String b64(Map m) =>
      base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  final exp =
      DateTime.now().add(const Duration(days: 30)).millisecondsSinceEpoch ~/
      1000;
  final jwt =
      '${b64({'alg': 'HS256', 'typ': 'JWT'})}.${b64({'sub': 'u1', 'exp': exp, 'role': 'authenticated'})}.sig';
  try {
    await Supabase.instance.client.auth.recoverSession(
      jsonEncode({
        'access_token': jwt,
        'refresh_token': 'r',
        'token_type': 'bearer',
        'expires_in': 2592000,
        'expires_at': exp,
        'user': {
          'id': 'u1',
          'aud': 'authenticated',
          'email': 'audit@example.com',
          'app_metadata': <String, dynamic>{},
          'user_metadata': {'name': 'مستخدم تجريبي'},
          'created_at': '2026-01-01T00:00:00Z',
        },
      }),
    );
  } catch (_) {}
}
