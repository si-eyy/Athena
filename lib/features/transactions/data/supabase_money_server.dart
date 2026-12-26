import 'dart:async';

import 'package:athena/core/supabase/fresh_session.dart';
import 'package:athena/features/transactions/data/money_change.dart';
import 'package:athena/features/transactions/data/money_server.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// [MoneyServer] on the Phase 3 tables, for [userId]. Reads return only what
/// Row Level Security lets this user see.
class SupabaseMoneyServer implements MoneyServer {
  SupabaseMoneyServer(this._db, this.userId);

  final SupabaseClient _db;
  final String userId;

  static const _ledger =
      'id, owner_id, category_id, amount_minor, entry_date, visibility, '
      'created_at, note';

  static const _columns = {
    MoneyTable.categories: 'id, slug, kind, name, sort_order',
    MoneyTable.expenses: _ledger,
    MoneyTable.income: _ledger,
    MoneyTable.budgets:
        'id, owner_id, category_id, amount_minor, period, visibility, '
        'created_at',
    MoneyTable.toPay:
        'id, owner_id, name, amount_minor, due_date, paid_at, visibility, '
        'created_at',
    MoneyTable.goals:
        'id, owner_id, name, target_minor, visibility, created_at',
    MoneyTable.savings:
        'id, goal_id, user_id, amount_minor, contributed_on, created_at',
  };

  /// How many rows to ask for at a time. Supabase sends at most 1,000 (Max
  /// rows in the project's API settings) and does not say when it left some
  /// out. That setting must not go below this number: a page cut short looks
  /// like the last one.
  static const _pageSize = 1000;

  @override
  Future<MoneyRows> load() => _guard(() async {
    final tables = _columns.keys.toList();
    final rows = await Future.wait<List<Map<String, dynamic>>>([
      for (final MapEntry(key: table, value: columns) in _columns.entries)
        table == MoneyTable.categories
            ? _db
                  .from(table)
                  .select(columns)
                  .retry(count: 1)
                  .order('sort_order')
            : _all(table, columns),
    ]);
    return {for (var i = 0; i < tables.length; i++) tables[i]: rows[i]};
  });

  /// Every row of [table], page by page, in the order they were added.
  ///
  /// Each page starts after the last id of the one before, not at a row
  /// number: a row that is added or deleted meanwhile would move the others
  /// along, and one would come twice or not at all.
  Future<List<Map<String, dynamic>>> _all(String table, String columns) async {
    final rows = <Map<String, dynamic>>[];
    List<Map<String, dynamic>> page;
    do {
      // One retry of its own is enough for a hiccup. More would only make
      // people wait to hear that they are offline; the app asks again.
      final ask = _db.from(table).select(columns).retry(count: 1);
      page =
          await (rows.isEmpty ? ask : ask.gt('id', rows.last['id'] as String))
              .order('id', ascending: true)
              .limit(_pageSize);
      rows.addAll(page);
    } while (page.length >= _pageSize);
    // The ids are random. Some figures, such as the latest of two savings on
    // one day, go by which row came last.
    return rows..sort(_byAge);
  }

  /// Oldest first. Compared as text, which is quick: Postgres writes them all
  /// the same way, from the year down.
  static int _byAge(Map<String, dynamic> a, Map<String, dynamic> b) {
    final byTime = (a['created_at'] as String).compareTo(
      b['created_at'] as String,
    );
    return byTime != 0
        ? byTime
        : (a['id'] as String).compareTo(b['id'] as String);
  }

  @override
  Future<bool> run(MoneyStep step, {required bool again}) => _guard(() async {
    // Without a sign-in the server would turn it down for good.
    if (_db.auth.currentUser?.id != userId) {
      throw const MoneyFailure(MoneyFailureKind.unknown, 'signed out');
    }
    final table = _db.from(step.table);
    switch (step.kind) {
      case MoneyStepKind.insert:
        try {
          await table.insert(step.row);
        } on PostgrestException catch (e) {
          // It has this very row: the answer got lost the first time.
          if (e.code != '23505' || !e.message.contains('_pkey')) rethrow;
        }
      case MoneyStepKind.update:
        final column = step.unlessSet;
        if (again && column != null) {
          final now = await table
              .select(column)
              .eq(step.column, step.value!)
              .maybeSingle();
          if (_taken(now?[column], step.row[column])) return false;
        }
        final change = _db
            .from(step.table)
            .update(step.row)
            .eq(step.column, step.value!);
        if (step.must) {
          _found(await change.select('id'));
        } else {
          await change;
        }
      case MoneyStepKind.delete:
        final change = table.delete().eq(step.column, step.value!);
        // Gone the second time is what was wanted.
        if (step.must && !again) {
          _found(await change.select('id'));
        } else {
          await change;
        }
    }
    return true;
  });

  /// Whether [now] is a time other than [ours], which this phone wrote.
  static bool _taken(Object? now, Object? ours) {
    if (now is! String) return false;
    final ourTime = ours is String ? DateTime.tryParse(ours) : null;
    final theirs = DateTime.tryParse(now);
    if (ourTime == null || theirs == null) return true;
    return !theirs.isAtSameMomentAs(ourTime);
  }

  /// RLS hides rows that are not yours from a change instead of refusing
  /// it, so no row back means nothing was changed.
  static void _found(List<Map<String, dynamic>> rows) {
    if (rows.isEmpty) {
      throw const MoneyFailure(
        MoneyFailureKind.notAllowed,
        'no such row',
        true,
      );
    }
  }

  @override
  Future<String?> householdId() => _guard(() async {
    final row = await _db
        .from('household_members')
        .select('household_id')
        .eq('user_id', userId)
        .maybeSingle();
    return row?['household_id'] as String?;
  });

  @override
  Stream<void> changes(String householdId) {
    RealtimeChannel? channel;
    late final StreamController<void> controller;
    controller = StreamController<void>(
      onListen: () {
        var c = _db.channel('money-$householdId');
        // Not filtered by household: deletes carry only the row id, and
        // goal_contributions has no household column. Realtime applies RLS
        // to inserts and updates, so only rows this user may see arrive.
        // All of them are in the supabase_realtime publication since the
        // first migration.
        for (final table in MoneyTable.own) {
          c = c.onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: table,
            callback: (_) {
              if (!controller.isClosed) controller.add(null);
            },
          );
        }
        channel = c.subscribe();
      },
      onCancel: () async {
        final c = channel;
        if (c != null) await _db.removeChannel(c);
      },
    );
    return controller.stream;
  }

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await withFreshSession(_db, call);
    } on MoneyFailure {
      rethrow;
    } on PostgrestException catch (e) {
      throw MoneyFailure(
        // Insufficient privilege: the RLS policy said no.
        e.code == '42501'
            ? MoneyFailureKind.notAllowed
            : MoneyFailureKind.unknown,
        e.message,
        _final.hasMatch(e.code ?? ''),
      );
    } on Exception catch (e) {
      throw MoneyFailure(
        isOffline(e) ? MoneyFailureKind.network : MoneyFailureKind.unknown,
        '$e',
      );
    }
  }

  /// Postgres' own codes for bad data, a broken rule and a refusal. Anything
  /// else, such as a server that is down, may work later.
  static final _final = RegExp(r'^(22|23|42|P0)\w{3}$');
}
