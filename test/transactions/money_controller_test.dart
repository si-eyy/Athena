import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/home/domain/empty_engine_data.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/transactions/application/money_controller.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_backend.dart';
import '../helpers/fake_money.dart';

const me = AuthUser(id: 'u-me', email: 'andrea@test.ph');

({ProviderContainer c, FakeMoneyRepository money}) setUpMoney({
  bool household = true,
}) {
  final auth = FakeAuthRepository(signedIn: me);
  final store = FakeHouseholdStore();
  if (household) store.create(me.id, 'Home');
  final money = FakeMoneyRepository(auth);
  final c = ProviderContainer(
    overrides: fakeBackend(
      auth: auth,
      households: store,
      money: money,
      initial: AppSession.ready,
    ),
  );
  addTearDown(c.dispose);
  return (c: c, money: money);
}

void main() {
  test('starts empty and falls back to the seed category names', () async {
    final s = setUpMoney();
    final snap = await s.c.read(moneyProvider.future);
    expect(snap.expenses, isEmpty);
    expect(s.c.read(categoryNamesProvider)['food'], isNotEmpty);
  });

  test('adding income and an expense moves the balance', () async {
    final s = setUpMoney();
    await s.c.read(moneyProvider.future);
    final ctl = s.c.read(moneyProvider.notifier);
    await ctl.addIncome(
      categoryId: 'salary',
      amount: const Money(100000),
      shared: false,
    );
    await ctl.addExpense(
      categoryId: 'food',
      amount: const Money(25000),
      shared: true,
    );
    final sum = homeSummary(s.c.read(engineDataProvider), Scope.mine);
    expect(sum.savings.money, const Money(75000));
    expect(s.money.expenses.single.visibility, RowVisibility.shared);
    expect(s.c.read(categoryNamesProvider)['salary'], 'Salary');
  });

  test('paying a bill records a Bills expense; unpaying removes it', () async {
    final s = setUpMoney();
    await s.c.read(moneyProvider.future);
    final ctl = s.c.read(moneyProvider.notifier);
    await ctl.addToPay(
      name: 'Rent',
      amount: const Money(50000),
      dueDate: const CalendarDate(2026, 12, 20),
      shared: false,
    );
    final bill = s.c.read(moneyProvider).value!.toPayItems.single;
    await ctl.setPaid(bill, paid: true);
    var snap = s.c.read(moneyProvider).value!;
    expect(snap.toPayItems.single.paidAt, isNotNull);
    expect(snap.expenses.single.categoryId, 'bills');
    await ctl.setPaid(snap.toPayItems.single, paid: false);
    snap = s.c.read(moneyProvider).value!;
    expect(snap.toPayItems.single.paidAt, isNull);
    expect(snap.expenses, isEmpty);
  });

  test('a goal with a first saving, more savings, then delete', () async {
    final s = setUpMoney();
    await s.c.read(moneyProvider.future);
    final ctl = s.c.read(moneyProvider.notifier);
    await ctl.addGoal(
      name: 'Trip',
      target: const Money(1000000),
      firstSaving: const Money(10000),
      shared: true,
    );
    final goal = s.c.read(moneyProvider).value!.goals.single;
    await ctl.addToGoal(goal.id, const Money(5000));
    expect(s.c.read(moneyProvider).value!.contributions, hasLength(2));
    await ctl.deleteGoal(goal.id);
    final snap = s.c.read(moneyProvider).value!;
    expect(snap.goals, isEmpty);
    expect(snap.contributions, isEmpty);
  });

  test('a failed write throws and keeps the old rows', () async {
    final s = setUpMoney();
    await s.c.read(moneyProvider.future);
    s.money.failWith = const MoneyFailure(MoneyFailureKind.network);
    await expectLater(
      s.c
          .read(moneyProvider.notifier)
          .addExpense(
            categoryId: 'food',
            amount: const Money(1),
            shared: false,
          ),
      throwsA(isA<MoneyFailure>()),
    );
    expect(s.c.read(moneyProvider).value!.expenses, isEmpty);
  });

  test('a solo user gets a household, so writes just work', () async {
    final s = setUpMoney(household: false);
    await s.c.read(moneyProvider.future);
    await s.c
        .read(moneyProvider.notifier)
        .addExpense(categoryId: 'food', amount: const Money(1), shared: false);
    expect(s.money.expenses, hasLength(1));
  });

  test("the partner's change shows up live, once it settles", () async {
    final s = setUpMoney();
    await s.c.read(moneyProvider.future);
    // Wait for the household, then the live subscription.
    await s.c.read(householdProvider.future);
    await Future<void>.delayed(Duration.zero);
    expect(s.money.watched, hasLength(1));

    // The partner's phone writes a shared expense straight to the server.
    s.money.expenses.add(
      LedgerEntry(
        id: 'from-partner',
        ownerId: 'u-partner',
        categoryId: 'food',
        amount: const Money(12000),
        date: CalendarDate.fromDateTime(DateTime.now()),
        visibility: RowVisibility.shared,
      ),
    );
    s.money
      ..pushChange()
      ..pushChange(); // two rows, one reload
    expect(s.c.read(moneyProvider).value!.expenses, isEmpty);
    // Wait for the reload itself: a busy computer can be late by more than
    // any fixed margin.
    await Future<void>.delayed(MoneyController.settle);
    final limit = Stopwatch()..start();
    while (s.c.read(moneyProvider).value!.expenses.isEmpty &&
        limit.elapsed < const Duration(seconds: 5)) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(s.c.read(moneyProvider).value!.expenses.single.id, 'from-partner');
  });
}
