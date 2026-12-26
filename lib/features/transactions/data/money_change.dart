import 'dart:async';

import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';

/// The rows of each money table, as the server sends them.
typedef MoneyRows = Map<String, List<Map<String, dynamic>>>;

/// The money tables.
abstract final class MoneyTable {
  static const categories = 'categories';
  static const expenses = 'expenses';
  static const income = 'income';
  static const budgets = 'budgets';
  static const toPay = 'to_pay_items';
  static const goals = 'goals';
  static const savings = 'goal_contributions';

  /// The ones people add to.
  static const own = [expenses, income, budgets, toPay, goals, savings];
}

enum MoneyStepKind { insert, update, delete }

/// One row to add, change or delete.
///
/// Running a step twice does no harm: a new row brings its own id, and the
/// rest say what the row should be, not what to add to it.
class MoneyStep {
  const MoneyStep.insert(this.table, this.row)
    : kind = MoneyStepKind.insert,
      column = 'id',
      value = null,
      must = false,
      unlessSet = null;

  const MoneyStep.update(
    this.table,
    String id,
    this.row, {
    this.must = true,
    this.unlessSet,
  }) : kind = MoneyStepKind.update,
       column = 'id',
       value = id;

  const MoneyStep.delete(
    this.table,
    String this.value, {
    this.column = 'id',
    this.must = false,
  }) : kind = MoneyStepKind.delete,
       row = const {},
       unlessSet = null;

  const MoneyStep._(
    this.kind,
    this.table,
    this.row,
    this.column,
    this.value,
    this.must,
    this.unlessSet,
  );

  factory MoneyStep.fromJson(Map<String, dynamic> j) => MoneyStep._(
    MoneyStepKind.values.byName(j['kind'] as String),
    j['table'] as String,
    (j['row'] as Map<String, dynamic>?) ?? const {},
    j['column'] as String,
    j['value'] as String?,
    j['must'] as bool,
    j['unlessSet'] as String?,
  );

  final MoneyStepKind kind;
  final String table;

  /// The new row, or the columns to change.
  final Map<String, dynamic> row;

  /// Which rows to change or delete: those with [value] in [column].
  final String column;
  final String? value;

  /// Whether finding no such row is an error.
  final bool must;

  /// For a change made offline: a column that somebody else may have filled
  /// in meanwhile, in which case this step no longer applies.
  final String? unlessSet;

  /// The id of the row this adds or changes.
  String? get id => kind == MoneyStepKind.insert ? row['id'] as String? : value;

  MoneyStep withRow(Map<String, dynamic> row) =>
      MoneyStep._(kind, table, row, column, value, must, unlessSet);

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'table': table,
    if (row.isNotEmpty) 'row': row,
    'column': column,
    'value': ?value,
    'must': must,
    'unlessSet': ?unlessSet,
  };

  /// Does this step on [rows]. [me] is whose rows they are: a delete by
  /// anything but the id reaches only your own, as on the server.
  void applyTo(MoneyRows rows, {required String me, required DateTime at}) {
    final list = rows[table] ??= [];
    bool here(Map<String, dynamic> r) =>
        r[column] == value && (column == 'id' || r['owner_id'] == me);
    switch (kind) {
      case MoneyStepKind.insert:
        final i = list.indexWhere((r) => r['id'] == row['id']);
        final added = {'created_at': moneyTime(at), ...row};
        i < 0 ? list.add(added) : list[i] = {...list[i], ...added};
      case MoneyStepKind.update:
        for (var i = 0; i < list.length; i++) {
          if (here(list[i])) list[i] = {...list[i], ...row};
        }
      case MoneyStepKind.delete:
        list.removeWhere(here);
        // The server deletes a goal's savings with it.
        if (table == MoneyTable.goals) {
          rows[MoneyTable.savings]?.removeWhere((r) => r['goal_id'] == value);
        }
    }
  }
}

/// One thing somebody did, such as paying a bill: the steps that save it, in
/// order. Steps the server has done are taken off.
class MoneyChange {
  MoneyChange({required this.at, required List<MoneyStep> steps})
    : steps = List.of(steps),
      waiting = false;

  /// One kept on the phone. It may have reached the server already, before
  /// the app was closed.
  MoneyChange.fromJson(Map<String, dynamic> j)
    : at = DateTime.parse(j['at'] as String),
      steps = [
        for (final s in j['steps'] as List)
          MoneyStep.fromJson(s as Map<String, dynamic>),
      ],
      waiting = true;

  final DateTime at;
  final List<MoneyStep> steps;

  /// It could not be sent at once, so it waits on this phone.
  bool waiting;

  final Completer<Object?> _settled = Completer();

  /// Null once the server has it; else why it was refused or has to wait.
  Future<Object?> get settled => _settled.future;

  void settle([Object? why]) {
    if (!_settled.isCompleted) _settled.complete(why);
  }

  Map<String, dynamic> toJson() => {
    'at': moneyTime(at),
    'steps': [for (final s in steps) s.toJson()],
  };
}

/// Written into an expense's note when it pays a bill, so unpaying can find
/// and remove that expense.
String paidBillNote(String billId) => '$_billPrefix$billId';
const _billPrefix = 'to_pay:';

String? _billId(Object? note) => note is String && note.startsWith(_billPrefix)
    ? note.substring(_billPrefix.length)
    : null;

/// How the tables write a date, a time and who sees a row.
String moneyDate(CalendarDate d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

String moneyTime(DateTime t) => t.toUtc().toIso8601String();

String moneyVisibility({required bool shared}) => shared ? 'shared' : 'private';

RowVisibility _vis(Object? v) =>
    v == 'shared' ? RowVisibility.shared : RowVisibility.private;

DateTime? _time(Object? v) => v is String ? DateTime.tryParse(v) : null;

Money _money(Object? v) => Money((v as num).toInt());

LedgerEntry _entry(Map<String, dynamic> r) => LedgerEntry(
  id: r['id'] as String,
  ownerId: r['owner_id'] as String,
  categoryId: r['category_id'] as String,
  amount: _money(r['amount_minor']),
  date: CalendarDate.parse(r['entry_date'] as String),
  visibility: _vis(r['visibility']),
  createdAt: _time(r['created_at']),
  billId: _billId(r['note']),
);

/// The app's figures from the tables' [rows].
MoneySnapshot moneySnapshot(
  MoneyRows rows, {
  MoneySync sync = const MoneySync(),
}) {
  List<Map<String, dynamic>> of(String table) => rows[table] ?? const [];
  Category category(Map<String, dynamic> r) => Category(
    id: r['id'] as String,
    name: r['name'] as String,
    sortOrder: (r['sort_order'] as num).toInt(),
  );
  final categories = of(MoneyTable.categories);
  String? billsId;
  for (final r in categories) {
    if (r['slug'] == 'bills') billsId = r['id'] as String;
  }
  return MoneySnapshot(
    sync: sync,
    billsCategoryId: billsId,
    expenseCategories: [
      for (final r in categories)
        if (r['kind'] == 'expense') category(r),
    ],
    incomeCategories: [
      for (final r in categories)
        if (r['kind'] == 'income') category(r),
    ],
    expenses: [for (final r in of(MoneyTable.expenses)) _entry(r)],
    income: [for (final r in of(MoneyTable.income)) _entry(r)],
    budgets: [
      for (final r in of(MoneyTable.budgets))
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
      for (final r in of(MoneyTable.toPay))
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
      for (final r in of(MoneyTable.goals))
        Goal(
          id: r['id'] as String,
          ownerId: r['owner_id'] as String,
          name: r['name'] as String,
          target: _money(r['target_minor']),
          visibility: _vis(r['visibility']),
        ),
    ],
    contributions: [
      for (final r in of(MoneyTable.savings))
        GoalContribution(
          id: r['id'] as String,
          goalId: r['goal_id'] as String,
          userId: r['user_id'] as String,
          amount: _money(r['amount_minor']),
          date: CalendarDate.parse(r['contributed_on'] as String),
        ),
    ],
  );
}
