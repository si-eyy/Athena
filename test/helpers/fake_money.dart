import 'dart:async';

import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';
import 'package:athena/features/transactions/domain/seed_categories.dart';

/// In-memory [MoneyRepository]. Rows belong to whoever is signed in on
/// [auth]; there is no partner filtering (tests are single user).
class FakeMoneyRepository implements MoneyRepository {
  FakeMoneyRepository(this.auth);

  final AuthRepository auth;

  static const incomeCategories = [
    Category(id: 'salary', name: 'Salary', sortOrder: 0),
    Category(id: 'allowance', name: 'Allowance', sortOrder: 1),
    Category(id: 'other_income', name: 'Other', sortOrder: 2),
  ];

  final List<LedgerEntry> expenses = [];
  final List<LedgerEntry> income = [];
  final List<Budget> budgets = [];
  final List<ToPayItem> toPayItems = [];
  final List<Goal> goals = [];
  final List<GoalContribution> contributions = [];

  /// Paid bill id -> the expense recorded for it.
  final Map<String, String> paidBillExpense = {};

  /// When set, every write throws this.
  MoneyFailure? failWith;

  /// Live changes: tests call [pushChange] to act as the partner's phone.
  final StreamController<void> _changes = StreamController<void>.broadcast();
  final List<String> watched = [];

  @override
  Stream<void> changes(String householdId) {
    watched.add(householdId);
    return _changes.stream;
  }

  void pushChange() => _changes.add(null);

  int _seq = 0;
  String _id(String p) => '$p${++_seq}';
  String get _me => auth.currentUser?.id ?? 'me';

  static RowVisibility _vis(bool shared) =>
      shared ? RowVisibility.shared : RowVisibility.private;

  void _check() {
    final f = failWith;
    if (f != null) throw f;
  }

  @override
  MoneySnapshot? get saved => null;

  @override
  Stream<void> get late => const Stream.empty();

  @override
  Future<MoneySnapshot> load() async => MoneySnapshot(
    expenseCategories: kSeedExpenseCategories,
    incomeCategories: incomeCategories,
    billsCategoryId: 'bills',
    expenses: List.of(expenses),
    income: List.of(income),
    budgets: List.of(budgets),
    toPayItems: List.of(toPayItems),
    goals: List.of(goals),
    contributions: List.of(contributions),
  );

  LedgerEntry _entry(
    String cat,
    Money amount,
    CalendarDate date,
    bool s, [
    String? billId,
  ]) => LedgerEntry(
    id: _id('e'),
    ownerId: _me,
    categoryId: cat,
    amount: amount,
    date: date,
    visibility: _vis(s),
    createdAt: DateTime.now(),
    billId: billId,
  );

  /// As Row Level Security does: only your own rows can change.
  int _mine(List<LedgerEntry> list, String id) {
    final i = list.indexWhere((e) => e.id == id && e.ownerId == _me);
    if (i < 0) throw const MoneyFailure(MoneyFailureKind.notAllowed);
    return i;
  }

  @override
  Future<void> updateEntry(
    LedgerEntry entry, {
    required bool income,
    required String categoryId,
    required Money amount,
    required bool shared,
  }) async {
    _check();
    final list = income ? this.income : expenses;
    final i = _mine(list, entry.id);
    list[i] = LedgerEntry(
      id: list[i].id,
      ownerId: list[i].ownerId,
      categoryId: categoryId,
      amount: amount,
      date: list[i].date,
      visibility: _vis(shared),
      createdAt: list[i].createdAt,
      billId: list[i].billId,
    );
  }

  @override
  Future<void> deleteEntry(LedgerEntry entry, {required bool income}) async {
    _check();
    final list = income ? this.income : expenses;
    list.removeAt(_mine(list, entry.id));
    if (entry.billId case final bill?) {
      _setPaidAt(bill, null);
      paidBillExpense.remove(bill);
    }
  }

  @override
  Future<void> restoreEntry(
    LedgerEntry entry, {
    required bool income,
    required String householdId,
  }) async {
    _check();
    (income ? this.income : expenses).add(entry);
    if (entry.billId case final bill?) {
      _setPaidAt(bill, entry.createdAt);
      paidBillExpense[bill] = entry.id;
    }
  }

  void _setPaidAt(String billId, DateTime? at) {
    final i = toPayItems.indexWhere((t) => t.id == billId);
    if (i < 0) return;
    final t = toPayItems[i];
    toPayItems[i] = ToPayItem(
      id: t.id,
      ownerId: t.ownerId,
      name: t.name,
      amount: t.amount,
      dueDate: t.dueDate,
      visibility: t.visibility,
      paidAt: at,
    );
  }

  @override
  Future<void> addExpense({
    required String householdId,
    required String categoryId,
    required Money amount,
    required CalendarDate date,
    required bool shared,
  }) async {
    _check();
    expenses.add(_entry(categoryId, amount, date, shared));
  }

  @override
  Future<void> addIncome({
    required String householdId,
    required String categoryId,
    required Money amount,
    required CalendarDate date,
    required bool shared,
  }) async {
    _check();
    income.add(_entry(categoryId, amount, date, shared));
  }

  @override
  Future<void> addBudget({
    required String householdId,
    required Money amount,
    required PeriodType period,
    required bool shared,
  }) async {
    _check();
    budgets.add(
      Budget(
        id: _id('b'),
        ownerId: _me,
        amount: amount,
        period: period,
        visibility: _vis(shared),
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> addToPay({
    required String householdId,
    required String name,
    required Money amount,
    required CalendarDate dueDate,
    required bool shared,
  }) async {
    _check();
    toPayItems.add(
      ToPayItem(
        id: _id('t'),
        ownerId: _me,
        name: name,
        amount: amount,
        dueDate: dueDate,
        visibility: _vis(shared),
      ),
    );
  }

  @override
  Future<void> setToPayPaid({
    required ToPayItem item,
    required String householdId,
    required String categoryId,
    required bool paid,
  }) async {
    _check();
    final i = toPayItems.indexWhere((t) => t.id == item.id);
    final t = toPayItems[i];
    _setPaidAt(t.id, paid ? DateTime.now() : null);
    if (paid) {
      final e = _entry(
        categoryId,
        t.amount,
        CalendarDate.fromDateTime(DateTime.now()),
        t.visibility == RowVisibility.shared,
        t.id,
      );
      expenses.add(e);
      paidBillExpense[t.id] = e.id;
    } else {
      final id = paidBillExpense.remove(t.id);
      expenses.removeWhere((e) => e.id == id);
    }
  }

  @override
  Future<void> addGoal({
    required String householdId,
    required String name,
    required Money target,
    required Money firstSaving,
    required bool shared,
  }) async {
    _check();
    final g = Goal(
      id: _id('g'),
      ownerId: _me,
      name: name,
      target: target,
      visibility: _vis(shared),
    );
    goals.add(g);
    if (firstSaving.isPositive) {
      await addToGoal(goalId: g.id, amount: firstSaving);
    }
  }

  @override
  Future<void> addToGoal({
    required String goalId,
    required Money amount,
  }) async {
    _check();
    contributions.add(
      GoalContribution(
        id: _id('c'),
        goalId: goalId,
        userId: _me,
        amount: amount,
        date: CalendarDate.fromDateTime(DateTime.now()),
      ),
    );
  }

  @override
  Future<void> deleteGoal(String goalId) async {
    _check();
    goals.removeWhere((g) => g.id == goalId);
    contributions.removeWhere((c) => c.goalId == goalId);
  }

  @override
  Future<void> deleteToPay(String id) async {
    _check();
    toPayItems.removeWhere((t) => t.id == id);
  }

  @override
  Future<void> updateToPay(ToPayItem item) async {
    _check();
    final i = toPayItems.indexWhere((t) => t.id == item.id);
    if (i < 0) throw const MoneyFailure(MoneyFailureKind.notAllowed);
    toPayItems[i] = item;
  }

  @override
  Future<void> restoreToPay(
    ToPayItem item, {
    required String householdId,
  }) async {
    _check();
    toPayItems.add(item);
  }
}
