import 'package:athena/core/engine/engine.dart';

/// Everything the signed-in user may see in their household: their own
/// rows and the rows their partner shared. Row Level Security decides
/// which rows come back.
class MoneySnapshot {
  const MoneySnapshot({
    this.expenseCategories = const [],
    this.incomeCategories = const [],
    this.expenses = const [],
    this.income = const [],
    this.budgets = const [],
    this.toPayItems = const [],
    this.goals = const [],
    this.contributions = const [],
    this.billsCategoryId,
  });

  final List<Category> expenseCategories;
  final List<Category> incomeCategories;
  final List<LedgerEntry> expenses;
  final List<LedgerEntry> income;
  final List<Budget> budgets;
  final List<ToPayItem> toPayItems;
  final List<Goal> goals;
  final List<GoalContribution> contributions;

  /// The "Bills & Utilities" category, where paid bills are recorded.
  final String? billsCategoryId;

  /// Category id to display name, expense and income alike.
  Map<String, String> get categoryNames => {
    for (final c in expenseCategories) c.id: c.name,
    for (final c in incomeCategories) c.id: c.name,
  };
}

enum MoneyFailureKind { network, notAllowed, unknown }

class MoneyFailure implements Exception {
  const MoneyFailure(this.kind, [this.detail]);

  final MoneyFailureKind kind;
  final String? detail;

  @override
  String toString() => 'MoneyFailure($kind, $detail)';
}

/// Reads and writes the money tables. Every write goes to the user's own
/// household; [shared] rows are visible to the partner, the rest are
/// private. Every method throws [MoneyFailure] on error.
abstract interface class MoneyRepository {
  Future<MoneySnapshot> load();

  Future<void> addExpense({
    required String householdId,
    required String categoryId,
    required Money amount,
    required CalendarDate date,
    required bool shared,
  });

  Future<void> addIncome({
    required String householdId,
    required String categoryId,
    required Money amount,
    required CalendarDate date,
    required bool shared,
  });

  /// Changes one of your own entries, in the income table when [income].
  /// Its date stays.
  Future<void> updateEntry(
    LedgerEntry entry, {
    required bool income,
    required String categoryId,
    required Money amount,
    required bool shared,
  });

  /// Removes one of your own entries. When it paid a bill, that bill is
  /// unpaid again.
  Future<void> deleteEntry(LedgerEntry entry, {required bool income});

  /// Puts a deleted entry back as it was, and its bill back to paid.
  Future<void> restoreEntry(
    LedgerEntry entry, {
    required bool income,
    required String householdId,
  });

  /// An overall budget (no category) for [period].
  Future<void> addBudget({
    required String householdId,
    required Money amount,
    required PeriodType period,
    required bool shared,
  });

  Future<void> addToPay({
    required String householdId,
    required String name,
    required Money amount,
    required CalendarDate dueDate,
    required bool shared,
  });

  /// Marks a bill paid and records it as an expense in [categoryId], so it
  /// comes off the balance; unpaying removes that expense again.
  Future<void> setToPayPaid({
    required ToPayItem item,
    required String householdId,
    required String categoryId,
    required bool paid,
  });

  /// A new goal, with [firstSaving] put toward it now when above zero.
  Future<void> addGoal({
    required String householdId,
    required String name,
    required Money target,
    required Money firstSaving,
    required bool shared,
  });

  /// Puts [amount] toward a goal. It comes off the balance.
  Future<void> addToGoal({required String goalId, required Money amount});

  Future<void> deleteGoal(String goalId);

  Future<void> deleteToPay(String id);

  /// Changes a bill's name, amount, due date and who sees it to those of
  /// [item]. Your partner can change a bill you shared, and you theirs.
  Future<void> updateToPay(ToPayItem item);

  /// Puts one of your own deleted bills back as it was.
  Future<void> restoreToPay(ToPayItem item, {required String householdId});

  /// Fires when a money row this user can see changes on the server, for
  /// example when a partner adds a shared expense. Row Level Security still
  /// applies, so a partner's private rows never arrive.
  Stream<void> changes(String householdId);
}
