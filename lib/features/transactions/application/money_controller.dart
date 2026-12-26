import 'dart:async';

import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/supabase/backend_providers.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/transactions/application/today.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';
import 'package:athena/features/transactions/domain/seed_categories.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The user's money rows. Loads when they sign in, reloads after every
/// change made here, and reloads live when the partner changes a shared
/// row, so Home, Wallet and Statistics always agree on both phones.
class MoneyController extends AsyncNotifier<MoneySnapshot> {
  /// Several rows often change at once (paying a bill writes two): wait
  /// for them to settle, then reload once.
  static const Duration settle = Duration(milliseconds: 400);

  StreamSubscription<void>? _live;
  Timer? _settle;

  @override
  Future<MoneySnapshot> build() async {
    final userId = ref.watch(currentUserIdProvider);
    ref.onDispose(() {
      _live?.cancel();
      _settle?.cancel();
    });
    if (userId == null) return const MoneySnapshot();
    ref.listen(
      householdProvider.select((h) => h.value?.id),
      (_, id) => _watch(id),
      fireImmediately: true,
    );
    return ref.read(moneyRepositoryProvider).load();
  }

  void _watch(String? householdId) {
    _live?.cancel();
    _live = householdId == null
        ? null
        : _repo.changes(householdId).listen((_) {
            _settle?.cancel();
            _settle = Timer(settle, _reloadQuietly);
          });
  }

  /// A live reload: on failure keep what is on screen; the next change or
  /// write tries again.
  Future<void> _reloadQuietly() async {
    try {
      final fresh = await _repo.load();
      if (ref.mounted) state = AsyncData(fresh);
    } on Object {
      // Offline for a moment: nothing to tell the user.
    }
  }

  MoneyRepository get _repo => ref.read(moneyRepositoryProvider);

  Future<String> _householdId() async {
    final household = await ref.read(householdProvider.future);
    if (household == null) {
      throw const MoneyFailure(MoneyFailureKind.unknown, 'no household');
    }
    return household.id;
  }

  /// Runs a write, then reloads. Throws [MoneyFailure] when the write fails.
  Future<void> _write(Future<void> Function() op) async {
    await op();
    final fresh = await _repo.load();
    if (!ref.mounted) return;
    state = AsyncData(fresh);
  }

  Future<void> reload() => _write(() async {});

  Future<void> addExpense({
    required String categoryId,
    required Money amount,
    required bool shared,
  }) => _write(
    () async => _repo.addExpense(
      householdId: await _householdId(),
      categoryId: categoryId,
      amount: amount,
      date: CalendarDate.fromDateTime(DateTime.now()),
      shared: shared,
    ),
  );

  Future<void> addIncome({
    required String categoryId,
    required Money amount,
    required bool shared,
  }) => _write(
    () async => _repo.addIncome(
      householdId: await _householdId(),
      categoryId: categoryId,
      amount: amount,
      date: CalendarDate.fromDateTime(DateTime.now()),
      shared: shared,
    ),
  );

  Future<void> updateEntry(
    TransactionRow row, {
    required String categoryId,
    required Money amount,
    required bool shared,
  }) => _write(
    () => _repo.updateEntry(
      row.entry,
      income: !row.isExpense,
      categoryId: categoryId,
      amount: amount,
      shared: shared,
    ),
  );

  Future<void> deleteEntry(TransactionRow row) =>
      _write(() => _repo.deleteEntry(row.entry, income: !row.isExpense));

  /// Undoes [deleteEntry].
  Future<void> restoreEntry(TransactionRow row) => _write(
    () async => _repo.restoreEntry(
      row.entry,
      income: !row.isExpense,
      householdId: await _householdId(),
    ),
  );

  Future<void> addBudget({
    required Money amount,
    required PeriodType period,
    required bool shared,
  }) => _write(
    () async => _repo.addBudget(
      householdId: await _householdId(),
      amount: amount,
      period: period,
      shared: shared,
    ),
  );

  Future<void> addToPay({
    required String name,
    required Money amount,
    required CalendarDate dueDate,
    required bool shared,
  }) => _write(
    () async => _repo.addToPay(
      householdId: await _householdId(),
      name: name,
      amount: amount,
      dueDate: dueDate,
      shared: shared,
    ),
  );

  Future<void> setPaid(ToPayItem item, {required bool paid}) =>
      _write(() async {
        final snap = state.value ?? const MoneySnapshot();
        final category =
            snap.billsCategoryId ??
            (snap.expenseCategories.isEmpty
                ? null
                : snap.expenseCategories.first.id);
        if (category == null) {
          throw const MoneyFailure(MoneyFailureKind.unknown, 'no categories');
        }
        await _repo.setToPayPaid(
          item: item,
          householdId: await _householdId(),
          categoryId: category,
          paid: paid,
        );
      });

  Future<void> addGoal({
    required String name,
    required Money target,
    required Money firstSaving,
    required bool shared,
  }) => _write(
    () async => _repo.addGoal(
      householdId: await _householdId(),
      name: name,
      target: target,
      firstSaving: firstSaving,
      shared: shared,
    ),
  );

  Future<void> addToGoal(String goalId, Money amount) =>
      _write(() => _repo.addToGoal(goalId: goalId, amount: amount));

  Future<void> deleteGoal(String goalId) =>
      _write(() => _repo.deleteGoal(goalId));

  Future<void> deleteToPay(String id) => _write(() => _repo.deleteToPay(id));

  Future<void> updateToPay(ToPayItem item) =>
      _write(() => _repo.updateToPay(item));

  /// Undoes [deleteToPay].
  Future<void> restoreToPay(ToPayItem item) => _write(
    () async => _repo.restoreToPay(item, householdId: await _householdId()),
  );
}

final moneyProvider = AsyncNotifierProvider<MoneyController, MoneySnapshot>(
  MoneyController.new,
);

/// Category id to name for every screen. Falls back to the seed names
/// until the categories have loaded.
final categoryNamesProvider = Provider<Map<String, String>>((ref) {
  final names = ref.watch(moneyProvider).value?.categoryNames ?? const {};
  return names.isEmpty ? kSeedCategoryNames : names;
});

/// The engine's input, built from the loaded rows and the household.
final moneyEngineDataProvider = Provider<EngineData>((ref) {
  final snap = ref.watch(moneyProvider).value ?? const MoneySnapshot();
  final userId = ref.watch(currentUserIdProvider) ?? 'me';
  final household = ref.watch(householdProvider).value;
  return EngineData(
    currentUserId: userId,
    anchor: ref.watch(todayProvider),
    categories: snap.expenseCategories.isEmpty
        ? kSeedExpenseCategories
        : snap.expenseCategories,
    expenses: snap.expenses,
    income: snap.income,
    budgets: snap.budgets,
    toPayItems: snap.toPayItems,
    goals: snap.goals,
    contributions: snap.contributions,
    members: [
      for (final m in household?.members ?? const [])
        Member(id: m.userId, name: m.label),
    ],
  );
});
