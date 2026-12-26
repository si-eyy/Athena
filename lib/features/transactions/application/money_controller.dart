import 'dart:async';

import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/supabase/backend_providers.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/profile/application/my_profile.dart';
import 'package:athena/features/transactions/application/sync_news.dart';
import 'package:athena/features/transactions/application/today.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';
import 'package:athena/features/transactions/domain/seed_categories.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The user's money rows. Loads when they sign in, reloads after every
/// change made here, and reloads live when the partner changes a shared
/// row, so Home, Wallet and Statistics always agree on both phones.
///
/// Without internet these are the figures kept on this phone, with what was
/// changed since; it then keeps trying to reach the server.
class MoneyController extends AsyncNotifier<MoneySnapshot> {
  /// Several rows often change at once (paying a bill writes two): wait
  /// for them to settle, then reload once.
  static const Duration settle = Duration(milliseconds: 400);

  /// How long to wait before asking again for what this phone has not got
  /// or not sent yet.
  static const Duration retry = Duration(seconds: 15);

  StreamSubscription<void>? _live;
  Timer? _settle;
  Timer? _again;

  @override
  Future<MoneySnapshot> build() async {
    final userId = ref.watch(currentUserIdProvider);
    final repo = ref.watch(moneyRepositoryProvider);
    ref.onDispose(() {
      _live?.cancel();
      _settle?.cancel();
      _again?.cancel();
    });
    if (userId == null) return const MoneySnapshot();
    ref.listen(
      householdProvider.select((h) => h.value?.id),
      (_, id) => _watch(id),
      fireImmediately: true,
    );
    final late = repo.late.listen((_) {
      if (repo.saved case final figures?) _show(figures);
    });
    ref.onDispose(late.cancel);
    final snap = await repo.load();
    if (ref.mounted) _follow(null, snap.sync);
    return snap;
  }

  /// Shows [fresh], and whatever it says about waiting changes.
  void _show(MoneySnapshot fresh) {
    if (!ref.mounted) return;
    final before = state.value?.sync;
    state = AsyncData(fresh);
    _follow(before, fresh.sync);
  }

  void _follow(MoneySync? before, MoneySync now) {
    _again?.cancel();
    if (!now.upToDate) _again = Timer(retry, _reloadQuietly);

    final news = ref.read(syncNewsProvider.notifier);
    if (now.refused.isNotEmpty) {
      news.tell(ChangesRefused(now.refused));
    } else if (now.sent > 0 && now.changes == 0) {
      news.tell(ChangesSynced(now.sent));
    } else if (before != null && before.changes == 0 && now.changes > 0) {
      news.tell(const SavedOnPhone());
    }

    // Back online: your profile and household may be this phone's too.
    if (before != null && before.behind != null && now.behind == null) {
      ref
        ..invalidate(myProfileProvider)
        ..invalidate(householdProvider);
    }
  }

  /// Tries at once to send what waits and get the server's figures, unless
  /// they are here already.
  Future<void> syncNow() async {
    if (state.value?.sync.upToDate ?? true) return;
    await _reloadQuietly();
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
      _show(await _repo.load());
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
    final here = _repo.saved;
    if (here != null) {
      _show(here);
      // It waits on this phone: the server need not be asked again now.
      if (here.sync.changes > 0) return;
    }
    await reload();
  }

  Future<void> reload() async => _show(await _repo.load());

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
