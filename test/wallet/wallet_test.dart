import 'package:athena/app.dart';
import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/home/presentation/home_screen.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/transactions/application/money_controller.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';
import 'package:athena/features/wallet/presentation/money_sheets.dart';
import 'package:athena/features/wallet/presentation/wallet_parts.dart';
import 'package:athena/features/wallet/presentation/wallet_screen.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/fake_backend.dart';
import '../helpers/fake_money.dart';

Finder _athena(AthenaNotice notice) =>
    find.byWidgetPredicate((w) => w is AthenaNoticeImage && w.notice == notice);

const me = AuthUser(id: 'u1', email: 'a@test.ph');

FakeMoneyRepository _seeded(FakeAuthRepository auth) =>
    FakeMoneyRepository(auth)
      ..expenses.add(
        LedgerEntry(
          id: 'x1',
          ownerId: 'u1',
          categoryId: 'food',
          amount: const Money(65000),
          date: const CalendarDate(2026, 12, 7),
          visibility: RowVisibility.private,
          createdAt: DateTime(2026, 12, 7, 9),
        ),
      )
      ..toPayItems.add(
        const ToPayItem(
          id: 't1',
          ownerId: 'u1',
          name: 'Electric Bill',
          amount: Money(30000),
          dueDate: CalendarDate(2026, 12, 26),
          visibility: RowVisibility.private,
        ),
      )
      ..goals.add(
        const Goal(
          id: 'g1',
          ownerId: 'u1',
          name: 'New Phone',
          target: Money(3500000),
          visibility: RowVisibility.private,
        ),
      );

Future<FakeMoneyRepository> _pumpWallet(
  WidgetTester tester, {
  bool seed = true,
  bool partner = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 1120);
  addTearDown(tester.view.reset);
  final auth = FakeAuthRepository(signedIn: me);
  final money = seed ? _seeded(auth) : FakeMoneyRepository(auth);
  final profiles = FakeProfileRepository()
    ..onboarded.add('u1')
    ..names['u1'] = 'Andrea';
  final households = FakeHouseholdStore();
  if (partner) {
    final h = households.create('u1', 'Home');
    households.addMember(h, 'u2', email: 'charles@test.ph');
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: fakeBackend(
        auth: auth,
        profiles: profiles,
        households: households,
        money: money,
        initial: AppSession.ready,
      ),
      child: const AthenaApp(),
    ),
  );
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(HomeScreen))).go(AppRoutes.wallet);
  await tester.pumpAndSettle();
  expect(find.byType(WalletScreen), findsOneWidget);
  return money;
}

Future<void> _type(WidgetTester tester, String digits) async {
  for (final d in digits.split('')) {
    await tester.tap(
      find.descendant(of: find.byType(SheetKeypad), matching: find.text(d)),
    );
    await tester.pump();
  }
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).hitTestable().last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('lists bills, goals and transactions with the balance', (
    tester,
  ) async {
    await _pumpWallet(tester);
    expect(find.text(AppStrings.balanceDetails), findsOneWidget);
    expect(find.text('-₱650.00'.replaceFirst('-', '- ')), findsOneWidget);
    expect(find.text('Electric Bill'), findsOneWidget);
    expect(find.text('New Phone'), findsOneWidget);
    expect(find.text('₱ 300.00'), findsOneWidget);
    expect(
      find.textContaining(AppStrings.personalTag, findRichText: true),
      findsNWidgets(2),
    );
  });

  testWidgets('empty sections say so', (tester) async {
    await _pumpWallet(tester, seed: false);
    expect(find.text(AppStrings.nothingToPay), findsOneWidget);
    expect(find.text(AppStrings.noGoals), findsOneWidget);
    expect(find.text(AppStrings.nothingYet), findsOneWidget);
  });

  testWidgets('+ adds an expense with the keypad', (tester) async {
    final money = await _pumpWallet(tester, seed: false);
    await tester.tap(find.byType(HomeAddButton).hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(AddEntrySheet), findsOneWidget);
    await _type(tester, '125');
    expect(find.text('₱125.00'), findsOneWidget);
    await _tapText(tester, AppStrings.categoryHint);
    await _tapText(tester, 'Transportation');
    await _tapText(tester, AppStrings.addExpenseButton);
    expect(find.byType(AddEntrySheet), findsNothing);
    expect(money.expenses.single.amount, const Money(12500));
    expect(money.expenses.single.categoryId, 'transport');
    expect(find.text('- ₱125.00'), findsOneWidget);
  });

  testWidgets('Income tab adds income and a budget', (tester) async {
    final money = await _pumpWallet(tester, seed: false);
    await tester.tap(find.byType(HomeAddButton).hitTestable());
    await tester.pumpAndSettle();
    await _tapText(tester, AppStrings.incomeTab);
    await _type(tester, '900');
    await _tapText(tester, AppStrings.categoryHint);
    await _tapText(tester, 'Salary');
    await _tapText(tester, AppStrings.budgetFieldLabel);
    await _type(tester, '300');
    await _tapText(tester, AppStrings.periodHint);
    await _tapText(tester, AppStrings.weekly);
    await _tapText(tester, AppStrings.addIncomeBudgetButton);
    expect(money.income.single.amount, const Money(90000));
    expect(money.budgets.single.amount, const Money(30000));
    expect(money.budgets.single.period, PeriodType.weekly);
  });

  group('the button says what is missing', () {
    SheetChoiceField<String> category(WidgetTester tester) =>
        tester.widget(find.byType(SheetChoiceField<String>));

    testWidgets('for an expense', (tester) async {
      final money = await _pumpWallet(tester, seed: false);
      await tester.tap(find.byType(HomeAddButton).hitTestable());
      await tester.pumpAndSettle();
      await _tapText(tester, AppStrings.addExpenseButton);
      expect(find.text(AppStrings.needAmount), findsOneWidget);
      expect(
        tester.widget<SheetAmountField>(find.byType(SheetAmountField)).missing,
        isTrue,
      );

      // Typing takes the message away; the next gap has its own.
      await _type(tester, '5');
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.needAmount), findsNothing);
      expect(category(tester).missing, isFalse);
      await _tapText(tester, AppStrings.addExpenseButton);
      expect(find.text(AppStrings.needCategory), findsOneWidget);
      expect(category(tester).missing, isTrue);
      expect(money.expenses, isEmpty);

      await _tapText(tester, AppStrings.categoryHint);
      await _tapText(tester, 'Transportation');
      expect(find.text(AppStrings.needCategory), findsNothing);
      await _tapText(tester, AppStrings.addExpenseButton);
      expect(money.expenses, hasLength(1));
    });

    testWidgets('for income and a budget', (tester) async {
      final money = await _pumpWallet(tester, seed: false);
      await tester.tap(find.byType(HomeAddButton).hitTestable());
      await tester.pumpAndSettle();
      await _tapText(tester, AppStrings.incomeTab);
      await _tapText(tester, AppStrings.budgetFieldLabel);
      await _type(tester, '300');
      await _tapText(tester, AppStrings.addIncomeBudgetButton);
      expect(find.text(AppStrings.needPeriod), findsOneWidget);
      await _tapText(tester, AppStrings.periodHint);
      await _tapText(tester, AppStrings.weekly);
      await _tapText(tester, AppStrings.addIncomeBudgetButton);
      expect(money.budgets, hasLength(1)); // a budget alone is fine
      expect(money.income, isEmpty);
    });

    testWidgets('for a bill', (tester) async {
      final money = await _pumpWallet(tester, seed: false);
      await _tapText(tester, AppStrings.addToPay);
      await _tapText(tester, AppStrings.addToPayTitle);
      expect(find.text(AppStrings.needAmount), findsOneWidget);
      await _type(tester, '5');
      await _tapText(tester, AppStrings.addToPayTitle);
      expect(find.text(AppStrings.needBillName), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Water');
      await tester.pump();
      await _tapText(tester, AppStrings.addToPayTitle);
      expect(find.text(AppStrings.needDueDate), findsOneWidget);
      expect(money.toPayItems, isEmpty);
    });

    testWidgets('for a goal', (tester) async {
      final money = await _pumpWallet(tester, seed: false);
      await _tapText(tester, AppStrings.addNewGoal);
      await _tapText(tester, AppStrings.addGoalButton);
      expect(find.text(AppStrings.needGoalName), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Trip');
      await tester.pump();
      await _tapText(tester, AppStrings.addGoalButton);
      expect(find.text(AppStrings.needTarget), findsOneWidget);
      expect(money.goals, isEmpty);
    });
  });

  testWidgets('Cancel closes a sheet and saves nothing', (tester) async {
    final money = await _pumpWallet(tester, seed: false);
    for (final open in [AppStrings.addToPay, AppStrings.addNewGoal]) {
      await _tapText(tester, open);
      expect(find.byType(SheetPanel), findsOneWidget);
      await _type(tester, '5');
      final cancel = tester.getRect(find.text(AppStrings.cancel));
      expect(cancel.left, 20);
      expect(
        cancel.center.dy,
        moreOrLessEquals(
          tester
              .getCenter(
                find.descendant(
                  of: find.byType(SheetTitle),
                  matching: find.byType(Text),
                ),
              )
              .dy,
          epsilon: 1,
        ),
      );
      await _tapText(tester, AppStrings.cancel);
      expect(find.byType(SheetPanel), findsNothing);
    }
    await tester.tap(find.byType(HomeAddButton).hitTestable());
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.text(AppStrings.cancel)).dy,
      moreOrLessEquals(
        tester.getCenter(find.text(AppStrings.expensesTab)).dy,
        epsilon: 1,
      ),
    );
    await _tapText(tester, AppStrings.cancel);
    expect(find.byType(SheetPanel), findsNothing);
    expect(money.toPayItems, isEmpty);
    expect(money.goals, isEmpty);
  });

  testWidgets('every section starts on the same line', (tester) async {
    await _pumpWallet(tester);
    expect([
      tester.getRect(find.byType(WalletToPayRow)).left,
      tester.getRect(find.byType(WalletGoalRow)).left,
      tester.getRect(find.byType(WalletTransactionRow)).left,
    ], everyElement(18));
    expect([
      for (final e in find.byType(WalletSectionHeader).evaluate())
        tester.getRect(find.byWidget(e.widget)).left,
      tester.getRect(find.byType(WalletRecentHeader)).left,
    ], everyElement(24));
    // One note per section, not one under every row.
    expect(find.text(AppStrings.toPayNote), findsOneWidget);
    expect(find.text(AppStrings.goalNote), findsOneWidget);
  });

  testWidgets('checking Paid records the bill as an expense', (tester) async {
    final money = await _pumpWallet(tester);
    await tester.tap(find.byType(PaidCheck));
    await tester.pumpAndSettle();
    expect(money.toPayItems.single.isPaid, isTrue);
    expect(money.expenses.where((e) => e.categoryId == 'bills'), hasLength(1));
  });

  testWidgets('Add To Pay takes an amount, name and due date', (tester) async {
    final money = await _pumpWallet(tester, seed: false);
    await _tapText(tester, AppStrings.addToPay);
    expect(find.byType(AddToPaySheet), findsOneWidget);
    await _type(tester, '1500');
    await tester.enterText(find.byType(TextField), 'Water Bill');
    await tester.pump();
    await _tapText(tester, AppStrings.dueDateHint);
    await _tapText(tester, 'OK');
    await _tapText(tester, AppStrings.addToPayTitle);
    expect(money.toPayItems.single.name, 'Water Bill');
    expect(money.toPayItems.single.amount, const Money(150000));
    expect(find.text('Water Bill'), findsOneWidget);
  });

  testWidgets('a new goal, then savings toward it', (tester) async {
    final money = await _pumpWallet(tester, seed: false);
    await _tapText(tester, AppStrings.addNewGoal);
    await _type(tester, '2000'); // target is the first field typed into
    await tester.enterText(find.byType(TextField), 'Trip');
    await tester.pump();
    await _tapText(tester, AppStrings.addGoalButton);
    expect(money.goals.single.target, const Money(200000));
    await _tapText(tester, 'Trip');
    expect(find.byType(GoalSavingsSheet), findsOneWidget);
    await _type(tester, '250');
    await _tapText(tester, AppStrings.addSavingsButton);
    expect(money.contributions.single.amount, const Money(25000));
    expect(find.text('₱ 250.00'), findsOneWidget);
    expect(find.text(AppStrings.goalReached('Trip')), findsNothing);

    // The rest of it: Athena cheers.
    await _tapText(tester, 'Trip');
    await _type(tester, '1750');
    await _tapText(tester, AppStrings.addSavingsButton);
    expect(find.text(AppStrings.goalReached('Trip')), findsOneWidget);
  });

  testWidgets('a failed save keeps the sheet open with a message', (
    tester,
  ) async {
    final money = await _pumpWallet(tester, seed: false);
    money.failWith = const MoneyFailure(MoneyFailureKind.network);
    await tester.tap(find.byType(HomeAddButton).hitTestable());
    await tester.pumpAndSettle();
    await _type(tester, '5');
    await _tapText(tester, AppStrings.categoryHint);
    await _tapText(tester, 'Transportation');
    await _tapText(tester, AppStrings.addExpenseButton);
    expect(find.byType(AddEntrySheet), findsOneWidget);
    expect(find.text(AppStrings.moneyOffline), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is AthenaAvatar && w.notice == AthenaNotice.offline,
      ),
      findsOneWidget,
    );
  });

  testWidgets('a failed Paid check shows Athena in a snackbar', (tester) async {
    final money = await _pumpWallet(tester);
    money.failWith = const MoneyFailure(MoneyFailureKind.notAllowed);
    await tester.tap(find.byType(PaidCheck));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text(AppStrings.moneyNotAllowed), findsOneWidget);
    expect(_athena(AthenaNotice.notAllowed), findsOneWidget);
  });

  testWidgets('the keypad adds up a sum, and backspace edits it', (
    tester,
  ) async {
    final money = await _pumpWallet(tester, seed: false);
    await tester.tap(find.byType(HomeAddButton).hitTestable());
    await tester.pumpAndSettle();
    await _type(tester, '120+30');
    expect(find.text('₱120 + 30'), findsOneWidget);
    expect(find.text('= ₱150.00'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(AppStrings.keypadBackspace));
    await tester.pump();
    expect(find.text('₱120 + 3'), findsOneWidget);
    await _type(tester, '5');
    await _tapText(tester, AppStrings.categoryHint);
    await _tapText(tester, 'Transportation');
    await _tapText(tester, AppStrings.addExpenseButton);
    expect(money.expenses.single.amount, const Money(15500));
  });

  testWidgets('shared view: each row says whose it is, and filters by person', (
    tester,
  ) async {
    final money = await _pumpWallet(tester, partner: true);
    money.expenses.add(
      LedgerEntry(
        id: 'x3',
        ownerId: 'u1',
        categoryId: 'food',
        amount: const Money(15000),
        date: const CalendarDate(2026, 12, 9),
        visibility: RowVisibility.shared,
        createdAt: DateTime(2026, 12, 9, 9),
      ),
    );
    money.expenses.add(
      LedgerEntry(
        id: 'x2',
        ownerId: 'u2',
        categoryId: 'transport',
        amount: const Money(20000),
        date: const CalendarDate(2026, 12, 8),
        visibility: RowVisibility.shared,
        createdAt: DateTime(2026, 12, 8, 9),
      ),
    );
    final c = ProviderScope.containerOf(
      tester.element(find.byType(WalletScreen)),
    );
    await c.read(moneyProvider.notifier).reload();
    // My spending: no chips, no names.
    expect(find.byType(WalletMemberFilter), findsNothing);

    c.read(scopeProvider.notifier).select(Scope.ours);
    await tester.pumpAndSettle();
    expect(find.byType(WalletMemberFilter), findsOneWidget);
    expect(find.byType(WalletTransactionRow), findsNWidgets(2));
    expect(find.textContaining('· charles'), findsOneWidget);
    expect(find.textContaining('· Andrea'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(AppStrings.showOnly('charles')));
    await tester.pumpAndSettle();
    expect(find.byType(WalletTransactionRow), findsOneWidget);
    expect(find.textContaining('· Andrea'), findsNothing);

    await tester.tap(find.bySemanticsLabel(AppStrings.everyone));
    await tester.pumpAndSettle();
    expect(find.byType(WalletTransactionRow), findsNWidgets(2));
  });
}
