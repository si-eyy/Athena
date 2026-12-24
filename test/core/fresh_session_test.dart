import 'dart:convert';
import 'dart:io';

import 'package:athena/features/profile/data/profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A sign-in that, by this device's clock, is good for [left] more.
String _token(String name, Duration left) {
  String part(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  final exp = DateTime.now().add(left).millisecondsSinceEpoch ~/ 1000;
  return '${part({'alg': 'HS256', 'typ': 'JWT'})}.'
      '${part({'sub': 'u1', 'exp': exp, 'name': name})}.'
      '${part('signature')}';
}

Map<String, dynamic> _session(String token) => {
  'access_token': token,
  'refresh_token': 'refresh',
  'token_type': 'bearer',
  'expires_in': 3600,
  'user': {
    'id': 'u1',
    'aud': 'authenticated',
    'app_metadata': <String, dynamic>{},
    'user_metadata': <String, dynamic>{},
    'created_at': '2026-12-24T00:00:00Z',
  },
};

/// The real Supabase client against a local server whose clock is 8 minutes
/// ahead: a sign-in this device trusts for 5 more minutes is over there.
void main() {
  final old = _token('old', const Duration(minutes: 5));
  final fresh = _token('fresh', const Duration(minutes: 52));
  late HttpServer server;
  late SupabaseClient db;
  late List<String> saves;
  late int renewals;
  late bool canRenew;

  setUp(() async {
    saves = [];
    renewals = 0;
    canRenew = true;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((r) async {
      final body = await utf8.decodeStream(r);
      r.response.headers.contentType = ContentType.json;
      if (r.uri.path == '/auth/v1/token') {
        renewals++;
        r.response.statusCode = canRenew ? 200 : 400;
        r.response.write(
          jsonEncode(
            canRenew
                ? _session(fresh)
                : {'code': 'refresh_token_not_found', 'message': 'gone'},
          ),
        );
      } else if (r.headers.value('authorization') == 'Bearer $fresh') {
        saves.add(body);
        r.response.statusCode = 204;
      } else {
        r.response.statusCode = 401;
        r.response.write(
          jsonEncode({'code': 'PGRST303', 'message': 'JWT expired'}),
        );
      }
      await r.response.close();
    });
    db = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'sb_publishable_test',
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
    );
    await db.auth.recoverSession(jsonEncode(_session(old)));
  });

  tearDown(() async {
    await db.dispose();
    await server.close(force: true);
  });

  test('on a slow clock the raw save is refused', () async {
    await expectLater(
      db.from('profiles').update({'display_name': 'Bea'}).eq('id', 'u1'),
      throwsA(isA<PostgrestException>()),
    );
    expect(saves, isEmpty);
  });

  test('onboarding renews the sign-in and saves once', () async {
    await SupabaseProfileRepository(
      db,
    ).completeOnboarding('u1', displayName: 'Bea', currencyCode: 'PHP');
    expect(renewals, 1);
    expect(jsonDecode(saves.single), {
      'onboarding_complete': true,
      'display_name': 'Bea',
      'currency_code': 'PHP',
    });
  });

  test('a sign-in that cannot be renewed fails once', () async {
    canRenew = false;
    await expectLater(
      SupabaseProfileRepository(db).completeOnboarding('u1'),
      throwsA(isA<AuthException>()),
    );
    expect(renewals, 1);
    expect(saves, isEmpty);
  });
}
