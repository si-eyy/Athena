import 'dart:async';

import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/supabase/fresh_session.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// [MoneyRepository] on the Phase 3 tables. Reads return only what Row
/// Level Security lets this user see; owner_id defaults to auth.uid().
class SupabaseMoneyRepository implements MoneyRepository {
  SupabaseMoneyRepository(this._db);

  final SupabaseClient _db;

  /// Written into an expense's note when it pays a bill, so unpaying can
  /// find and remove that expense.
  static String paidBillNote(String toPayId) => '$_billPrefix$toPayId';
  static const _billPrefix = 'to_pay:';

  static String? _billId(Object? note) =>
      note is String && note.startsWith(_billPrefix)
      ? note.substring(_billPrefix.length)
      : null;

  static String _date(CalendarDate d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static RowVisibility _vis(Object? v) =>
      v == 'shared' ? RowVisibility.shared : RowVisibility.private;

  static String _visText(bool shared) => shared ? 'shared' : 'private';

  /// The tables Home, Wallet and Statistics read (all in the
  /// supabase_realtime publication since the first migration).
  static const watchedTables = [
    'expenses',
    'income',
    'budgets',
    'to_pay_items',
    'goals',
    'goal_contributions',
  ];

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
        for (final table in watchedTables) {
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

  static DateTime? _time(Object? v) =>
      v is String ? DateTime.tryParse(v) : null;

  static Money _money(Object? v) => Money((v as num).toInt());

  static LedgerEntry _entry(Map<String, dynamic> r) => LedgerEntry(
    id: r['id'] as String,
    ownerId: r['owner_id'] as String,
    categoryId: r['category_id'] as String,
    amount: _money(r['amount_minor']),
    date: CalendarDate.parse(r['entry_date'] as String),
    visibility: _vis(r['visibility']),
    createdAt: _time(r['created_at']),
    billId: _billId(r['note']),
  );

  static const _ledgerColumns =
      'id, owner_id, category_id, amount_minor, entry_date, visibility, '
      'created_at, note';

  @override
  Future<MoneySnapshot> load() => _guard(() async {
    final results = await Future.wait<List<Map<String, dynamic>>>([
      _db
          .from('categories')
          .select('id, slug, kind, name, sort_order')
          .order('sort_order'),
      _db.from('expenses').select(_ledgerColumns),
      _db.from('income').select(_ledgerColumns),
      _db
          .from('budgets')
          .select(
            'id, owner_id, category_id, amount_minor, period, visibility, '
            'created_at',
          ),
      _db
          .from('to_pay_items')
          .select(
            'id, owner_id, name, amount_minor, due_date, paid_at, visibility',
          ),
      _db.from('goals').select('id, owner_id, name, target_minor, visibility'),
      _db
          .from('goal_contributions')
          .select('id, goal_id, user_id, amount_minor, contributed_on'),
    ]);
    final categories = results[0];
    Category cat(Map<String, dynamic> r) => Category(
      id: r['id'] as String,
      name: r['name'] as String,
      sortOrder: (r['sort_order'] as num).toInt(),
    );
    String? billsId;
    for (final r in categories) {
      if (r['slug'] == 'bills') billsId = r['id'] as String;
    }
    return MoneySnapshot(
      billsCategoryId: billsId,
      expenseCategories: [
        for (final r in categories)
          if (r['kind'] == 'expense') cat(r),
      ],
      incomeCategories: [
        for (final r in categories)
          if (r['kind'] == 'income') cat(r),
      ],
      expenses: [for (final r in results[1]) _entry(r)],
      income: [for (final r in results[2]) _entry(r)],
      budgets: [
        for (final r in results[3])
          Budget(
            id: r['id'] as String,
            ownerId: r['owner_id'] as String,
            categoryId: r['category_id'] as String?,
            amount: _money(r['amount_minor']),
            period: PeriodType.values.byName(r['period'] as String),
            visibility: _vis(r['visibility']),
            createdAt: _time(r['created_at']),
          ),
      ],
      toPayItems: [
        for (final r in results[4])
          ToPayItem(
            id: r['id'] as String,
            ownerId: r['owner_id'] as String,
            name: r['name'] as String,
            amount: _money(r['amount_minor']),
            dueDate: CalendarDate.parse(r['due_date'] as String),
            visibility: _vis(r['visibility']),
            paidAt: _time(r['paid_at']),
          ),
      ],
      goals: [
        for (final r in results[5])
          Goal(
            id: r['id'] as String,
            ownerId: r['owner_id'] as String,
            name: r['name'] as String,
            target: _money(r['target_minor']),
            visibility: _vis(r['visibility']),
          ),
      ],
      contributions: [
        for (final r in results[6])
          GoalContribution(
            id: r['id'] as String,
            goalId: r['goal_id'] as String,
            userId: r['user_id'] as String,
            amount: _money(r['amount_minor']),
            date: CalendarDate.parse(r['contributed_on'] as String),
          ),
      ],
    );
  });

  Future<void> _insertLedger(
    String table, {
    required String householdId,
    required String categoryId,
    required Money amount,
    required CalendarDate date,
    required bool shared,
    String? note,
  }) => _guard(
    () => _db.from(table).insert({
      'household_id': householdId,
      'category_id': categoryId,
      'amount_minor': amount.minor,
      'entry_date': _date(date),
      'visibility': _visText(shared),
      'note': ?note,
    }),
  );

  @override
  Future<void> addExpense({
    required String householdId,
    required String categoryId,
    required Money amount,
    required CalendarDate date,
    required bool shared,
  }) => _insertLedger(
    'expenses',
    householdId: householdId,
    categoryId: categoryId,
    amount: amount,
    date: date,
    shared: shared,
  );

  @override
  Future<void> addIncome({
    required String householdId,
    required String categoryId,
    required Money amount,
    required CalendarDate date,
    required bool shared,
  }) => _insertLedger(
    'income',
    householdId: householdId,
    categoryId: categoryId,
    amount: amount,
    date: date,
    shared: shared,
  );

  static String _table(bool income) => income ? 'income' : 'expenses';

  /// RLS hides rows that are not yours from a change instead of refusing
  /// it, so no row back means nothing was changed.
  static void _changed(List<Map<String, dynamic>> rows) {
    if (rows.isEmpty) {
      throw const MoneyFailure(MoneyFailureKind.notAllowed, 'no such row');
    }
  }

  @override
  Future<void> updateEntry(
    LedgerEntry entry, {
    required bool income,
    required String categoryId,
    required Money amount,
    required bool shared,
  }) => _guard(() async {
    _changed(
      await _db
          .from(_table(income))
          .update({
            'category_id': categoryId,
            'amount_minor': amount.minor,
            'visibility': _visText(shared),
          })
          .eq('id', entry.id)
          .select('id'),
    );
  });

  Future<void> _setBillPaidAt(String? billId, DateTime? at) async {
    if (billId == null) return;
    await _db
        .from('to_pay_items')
        .update({'paid_at': at?.toUtc().toIso8601String()})
        .eq('id', billId);
  }

  @override
  Future<void> deleteEntry(LedgerEntry entry, {required bool income}) => _guard(
    () async {
      _changed(
        await withFreshSession(
          _db,
          () =>
              _db.from(_table(income)).delete().eq('id', entry.id).select('id'),
        ),
      );
      await withFreshSession(_db, () => _setBillPaidAt(entry.billId, null));
    },
    retry: false,
  );

  @override
  Future<void> restoreEntry(
    LedgerEntry entry, {
    required bool income,
    required String householdId,
  }) => _guard(() async {
    final at = entry.createdAt;
    final bill = entry.billId;
    await withFreshSession(
      _db,
      () => _db.from(_table(income)).insert({
        'id': entry.id,
        'household_id': householdId,
        'category_id': entry.categoryId,
        'amount_minor': entry.amount.minor,
        'entry_date': _date(entry.date),
        'visibility': _visText(entry.visibility == RowVisibility.shared),
        'created_at': ?at?.toUtc().toIso8601String(),
        'note': ?(bill == null ? null : paidBillNote(bill)),
      }),
    );
    await withFreshSession(
      _db,
      () => _setBillPaidAt(bill, at ?? DateTime.now()),
    );
  }, retry: false);

  @override
  Future<void> addBudget({
    required String householdId,
    required Money amount,
    required PeriodType period,
    required bool shared,
  }) => _guard(
    () => _db.from('budgets').insert({
      'household_id': householdId,
      'amount_minor': amount.minor,
      'period': period.name,
      'visibility': _visText(shared),
    }),
  );

  @override
  Future<void> addToPay({
    required String householdId,
    required String name,
    required Money amount,
    required CalendarDate dueDate,
    required bool shared,
  }) => _guard(
    () => _db.from('to_pay_items').insert({
      'household_id': householdId,
      'name': name,
      'amount_minor': amount.minor,
      'due_date': _date(dueDate),
      'visibility': _visText(shared),
    }),
  );

  @override
  Future<void> setToPayPaid({
    required ToPayItem item,
    required String householdId,
    required String categoryId,
    required bool paid,
  }) => _guard(() async {
    await _db
        .from('to_pay_items')
        .update({
          'paid_at': paid ? DateTime.now().toUtc().toIso8601String() : null,
        })
        .eq('id', item.id);
    if (paid) {
      await _insertLedger(
        'expenses',
        householdId: householdId,
        categoryId: categoryId,
        amount: item.amount,
        date: CalendarDate.fromDateTime(DateTime.now()),
        shared: item.visibility == RowVisibility.shared,
        note: paidBillNote(item.id),
      );
    } else {
      // RLS lets you delete only your own expense, so a partner's payment
      // stays recorded until they unpay it themselves.
      await _db.from('expenses').delete().eq('note', paidBillNote(item.id));
    }
  });

  @override
  Future<void> addGoal({
    required String householdId,
    required String name,
    required Money target,
    required Money firstSaving,
    required bool shared,
  }) => _guard(() async {
    final row = await withFreshSession(
      _db,
      () => _db
          .from('goals')
          .insert({
            'household_id': householdId,
            'name': name,
            'target_minor': target.minor,
            'visibility': _visText(shared),
          })
          .select('id')
          .single(),
    );
    if (firstSaving.isPositive) {
      await withFreshSession(
        _db,
        () => _db.from('goal_contributions').insert({
          'goal_id': row['id'] as String,
          'amount_minor': firstSaving.minor,
        }),
      );
    }
  }, retry: false);

  @override
  Future<void> addToGoal({required String goalId, required Money amount}) =>
      _guard(
        () => _db.from('goal_contributions').insert({
          'goal_id': goalId,
          'amount_minor': amount.minor,
        }),
      );

  @override
  Future<void> deleteGoal(String goalId) =>
      _guard(() => _db.from('goals').delete().eq('id', goalId));

  @override
  Future<void> deleteToPay(String id) =>
      _guard(() => _db.from('to_pay_items').delete().eq('id', id));

  @override
  Future<void> updateToPay(ToPayItem item) => _guard(() async {
    _changed(
      await _db
          .from('to_pay_items')
          .update({
            'name': item.name,
            'amount_minor': item.amount.minor,
            'due_date': _date(item.dueDate),
            'visibility': _visText(item.visibility == RowVisibility.shared),
          })
          .eq('id', item.id)
          .select('id'),
    );
  });

  @override
  Future<void> restoreToPay(ToPayItem item, {required String householdId}) =>
      _guard(
        () => _db.from('to_pay_items').insert({
          'id': item.id,
          'household_id': householdId,
          'name': item.name,
          'amount_minor': item.amount.minor,
          'due_date': _date(item.dueDate),
          'visibility': _visText(item.visibility == RowVisibility.shared),
          'paid_at': ?item.paidAt?.toUtc().toIso8601String(),
        }),
      );

  /// [retry] false is for a call whose first step must not run twice; it
  /// renews the sign-in itself.
  Future<T> _guard<T>(Future<T> Function() call, {bool retry = true}) async {
    try {
      return await (retry ? withFreshSession(_db, call) : call());
    } on PostgrestException catch (e) {
      // 42501: insufficient privilege, the RLS policy said no.
      throw MoneyFailure(
        e.code == '42501'
            ? MoneyFailureKind.notAllowed
            : MoneyFailureKind.unknown,
        e.message,
      );
    } on AuthRetryableFetchException catch (e) {
      throw MoneyFailure(MoneyFailureKind.network, e.message);
    } on TimeoutException catch (e) {
      throw MoneyFailure(MoneyFailureKind.network, e.message);
    } on MoneyFailure {
      rethrow;
    } on Exception catch (e) {
      // Offline shows up as http's ClientException or a SocketException.
      final text = e.toString();
      final offline =
          text.contains('ClientException') || text.contains('SocketException');
      throw MoneyFailure(
        offline ? MoneyFailureKind.network : MoneyFailureKind.unknown,
        text,
      );
    }
  }
}
