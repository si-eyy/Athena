import 'dart:convert';
import 'dart:io';

import 'package:athena/features/transactions/data/money_change.dart';
import 'package:athena/features/transactions/data/supabase_money_server.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

String _session({required Duration left}) {
  String part(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  final exp = DateTime.now().add(left).millisecondsSinceEpoch ~/ 1000;
  return jsonEncode({
    'access_token':
        '${part({'alg': 'HS256', 'typ': 'JWT'})}.'
        '${part({'sub': 'u1', 'exp': exp})}.${part('signature')}',
    'refresh_token': 'refresh',
    'token_type': 'bearer',
    'expires_in': left.inSeconds,
    'expires_at': exp,
    'user': {
      'id': 'u1',
      'aud': 'authenticated',
      'app_metadata': <String, dynamic>{},
      'user_metadata': <String, dynamic>{},
      'created_at': '2026-12-24T00:00:00Z',
    },
  });
}

/// The real Supabase client against a local server that answers [reply].
void main() {
  late HttpServer http;
  late SupabaseClient db;
  late SupabaseMoneyServer server;
  late List<(String method, Uri uri, Object? body)> asked;
  late (int, Object?) Function(String method, Uri uri) reply;

  setUp(() async {
    asked = [];
    reply = (_, _) => (201, null);
    http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    http.listen((r) async {
      final text = await utf8.decodeStream(r);
      asked.add((r.method, r.uri, text.isEmpty ? null : jsonDecode(text)));
      final (status, body) = reply(r.method, r.uri);
      r.response
        ..statusCode = status
        ..headers.contentType = ContentType.json;
      if (body != null) r.response.write(jsonEncode(body));
      await r.response.close();
    });
    db = SupabaseClient(
      'http://127.0.0.1:${http.port}',
      'sb_publishable_test',
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
    );
    await db.auth.recoverSession(_session(left: const Duration(hours: 1)));
    server = SupabaseMoneyServer(db, 'u1');
  });

  tearDown(() async {
    await db.dispose();
    await http.close(force: true);
  });

  const add = MoneyStep.insert(MoneyTable.budgets, {
    'id': 'b1',
    'owner_id': 'u1',
    'amount_minor': 50000,
  });

  Matcher fails(MoneyFailureKind kind, {required bool isFinal}) => throwsA(
    isA<MoneyFailure>()
        .having((e) => e.kind, 'kind', kind)
        .having((e) => e.isFinal, 'isFinal', isFinal),
  );

  test('a new row is sent with its id', () async {
    expect(await server.run(add, again: false), isTrue);
    final (method, uri, body) = asked.single;
    expect((method, uri.path), ('POST', '/rest/v1/budgets'));
    expect(body, add.row);
  });

  test('a row that is there already counts as saved', () async {
    reply = (_, _) => (
      409,
      {
        'code': '23505',
        'message':
            'duplicate key value violates unique constraint "budgets_pkey"',
      },
    );
    expect(await server.run(add, again: true), isTrue);
  });

  test('a refusal is final, a server in trouble is not', () async {
    reply = (_, _) => (403, {'code': '42501', 'message': 'row-level security'});
    await expectLater(
      server.run(add, again: true),
      fails(MoneyFailureKind.notAllowed, isFinal: true),
    );
    reply = (_, _) => (400, {'code': '23514', 'message': 'check constraint'});
    await expectLater(
      server.run(add, again: true),
      fails(MoneyFailureKind.unknown, isFinal: true),
    );
    reply = (_, _) => (503, {'code': 'PGRST002', 'message': 'no database'});
    await expectLater(
      server.run(add, again: true),
      fails(MoneyFailureKind.unknown, isFinal: false),
    );
  });

  test('changing a row that is not there is refused', () async {
    reply = (_, _) => (200, <Object>[]);
    await expectLater(
      server.run(
        const MoneyStep.update(MoneyTable.toPay, 't1', {'name': 'Fibre'}),
        again: false,
      ),
      fails(MoneyFailureKind.notAllowed, isFinal: true),
    );
    expect(asked.single.$2.query, contains('id=eq.t1'));
  });

  test('deleting a row that is gone already is fine the second time', () async {
    const delete = MoneyStep.delete(MoneyTable.expenses, 'e1', must: true);
    reply = (_, _) => (200, <Object>[]);
    await expectLater(
      server.run(delete, again: false),
      fails(MoneyFailureKind.notAllowed, isFinal: true),
    );
    expect(await server.run(delete, again: true), isTrue);
  });

  test('a bill that waited looks first if somebody else paid it', () async {
    const pay = MoneyStep.update(
      MoneyTable.toPay,
      't1',
      {'paid_at': '2026-12-26T09:00:00.000Z'},
      must: false,
      unlessSet: 'paid_at',
    );
    for (final (now, goes) in [
      (null, true),
      // Ours, as Postgres writes it.
      ('2026-12-26T09:00:00+00:00', true),
      ('2026-12-26T10:00:00+00:00', false),
    ]) {
      asked.clear();
      reply = (method, _) =>
          method == 'GET' ? (200, {'paid_at': now}) : (204, null);
      expect(await server.run(pay, again: true), goes, reason: '$now');
      expect([for (final a in asked) a.$1], ['GET', if (goes) 'PATCH']);
    }
  });

  group('load', () {
    const paged = MoneyTable.own;
    late Map<String, List<Map<String, dynamic>>> tables;

    // The later it was added, the lower its id.
    Map<String, dynamic> row(int n) => {
      'id':
          '${(0xffffffff - n).toRadixString(16)}'
          '-0000-4000-8000-000000000000',
      'created_at': DateTime.utc(
        2026,
      ).add(Duration(minutes: n)).toIso8601String().replaceAll('Z', '+00:00'),
    };
    List<Map<String, dynamic>> many(int count) => [
      for (var n = 0; n < count; n++) row(n),
    ];
    List<Object?> ids(Iterable<Map<String, dynamic>> rows) => [
      for (final r in rows) r['id'],
    ];
    List<Uri> pagesOf(String table) => [
      for (final (_, uri, _) in asked)
        if (uri.pathSegments.last == table) uri,
    ];

    // Answers as Supabase does: never more than 1,000 rows, and no error
    // when that leaves some out.
    (int, Object?) supabase(String method, Uri uri) {
      expect(method, 'GET');
      final asks = uri.queryParameters;
      var rows = List.of(tables[uri.pathSegments.last] ?? const []);
      if (asks['id'] case final String after) {
        expect(after, startsWith('gt.'));
        final id = after.substring(3);
        rows.removeWhere((r) => (r['id'] as String).compareTo(id) <= 0);
      }
      if (asks['order']?.startsWith('id.asc') ?? false) {
        rows.sort((a, b) => (a['id'] as String).compareTo(b['id'] as String));
      }
      final limit = int.parse(asks['limit'] ?? '1000');
      return (200, rows.take(limit < 1000 ? limit : 1000).toList());
    }

    setUp(() {
      tables = {};
      reply = supabase;
    });

    test(
      'more than 1,000 rows all come, in the order they were added',
      () async {
        for (final table in paged) {
          tables[table] = many(2345);
        }
        final rows = await server.load();
        for (final table in paged) {
          expect(ids(rows[table]!), ids(tables[table]!), reason: table);
          expect(pagesOf(table), hasLength(3), reason: table);
        }
      },
    );

    test('exactly 1,000 rows come once', () async {
      tables[MoneyTable.expenses] = many(1000);
      final rows = await server.load();
      expect(
        ids(rows[MoneyTable.expenses]!),
        ids(tables[MoneyTable.expenses]!),
      );
      // The second page is empty: only then is it clear that this was all.
      expect(pagesOf(MoneyTable.expenses), hasLength(2));
    });

    test('empty tables are asked for once', () async {
      final rows = await server.load();
      expect(rows.keys, containsAll([MoneyTable.categories, ...paged]));
      expect(rows.values, everyElement(isEmpty));
      expect(asked, hasLength(rows.length));
    });

    test('rows added and deleted between two pages', () async {
      final before = many(1500);
      tables[MoneyTable.expenses] = List.of(before);
      // In the first page by id, which has been sent by then.
      final gone = before.last;
      final early = row(1501);
      // In the second.
      final late = {...row(1502), 'id': 'ffffffff-ffff-4000-8000-000000000000'};
      reply = (method, uri) {
        final answer = supabase(method, uri);
        if (uri.pathSegments.last == MoneyTable.expenses &&
            !uri.queryParameters.containsKey('id')) {
          tables[MoneyTable.expenses]!
            ..remove(gone)
            ..addAll([early, late]);
        }
        return answer;
      };
      final rows = await server.load();
      // None twice and none skipped. The first page is from before the
      // change; the app hears of that and loads again.
      expect(ids(rows[MoneyTable.expenses]!), ids([...before, late]));
      reply = supabase;
      final again = await server.load();
      expect(
        ids(again[MoneyTable.expenses]!),
        ids([...before.where((r) => r != gone), early, late]),
      );
    });

    test('a later page is tried once more, and never left out', () async {
      tables[MoneyTable.expenses] = many(1500);
      var failures = 1;
      reply = (method, uri) =>
          uri.queryParameters.containsKey('id') && failures-- > 0
          ? (503, {'code': 'PGRST002', 'message': 'no database'})
          : supabase(method, uri);
      final rows = await server.load();
      expect(rows[MoneyTable.expenses], hasLength(1500));
      expect(pagesOf(MoneyTable.expenses), hasLength(3));

      asked.clear();
      failures = 2;
      await expectLater(
        server.load(),
        fails(MoneyFailureKind.unknown, isFinal: false),
      );
      expect(pagesOf(MoneyTable.expenses), hasLength(3));
    });
  });

  test('no server is a network failure', () async {
    await http.close(force: true);
    await expectLater(
      server.run(add, again: false),
      fails(MoneyFailureKind.network, isFinal: false),
    );
    await expectLater(
      server.load(),
      fails(MoneyFailureKind.network, isFinal: false),
    );
  });

  test(
    'opened offline days later, you are still signed in',
    () async {
      await http.close(force: true);
      final errors = <Object>[];
      final sub = db.auth.onAuthStateChange.listen((_) {}, onError: errors.add);
      await db.auth.setInitialSession(_session(left: const Duration(days: -3)));
      await expectLater(
        server.run(add, again: true),
        fails(MoneyFailureKind.network, isFinal: false),
      );
      expect(db.auth.currentUser?.id, 'u1');
      await sub.cancel();
    },
    timeout: const Timeout(Duration(seconds: 90)),
  );

  test('somebody else signed in: nothing is sent', () async {
    await expectLater(
      SupabaseMoneyServer(db, 'u2').run(add, again: true),
      fails(MoneyFailureKind.unknown, isFinal: false),
    );
    expect(asked, isEmpty);
  });
}
