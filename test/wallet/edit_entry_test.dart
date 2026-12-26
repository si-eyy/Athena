import 'package:athena/app.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/home/presentation/home_screen.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/statistics/presentation/stats_days.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';
import 'package:athena/features/wallet/presentation/money_sheets.dart';
import 'package:athena/features/wallet/presentation/wallet_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/app_fonts.dart';
import '../helpers/fake_backend.dart';
import '../helpers/fake_money.dart';

const _me = AuthUser(id: 'u1', email: 'a@test.ph');

LedgerEntry _entry(
  String id, {
  String owner = 'u1',
  String category = 'food',
  int minor = 65000,
  RowVisibility visibility = RowVisibility.private,
  String? billId,
}) => LedgerEntry(
  id: id,
  ownerId: owner,
  categoryId: category,
  amount: Money(minor),
  date: CalendarDate.fromDateTime(DateTime.now()),
  visibility: visibility,
  createdAt: DateTime.now(),
  billId: billId,
);

Future<FakeMoneyRepository> _pump(
  WidgetTester tester, {
  String route = AppRoutes.wallet,
  bool partner = false,
  void Function(FakeMoneyRepository money)? seed,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 1500);
  addTearDown(tester.view.reset);
  final auth = FakeAuthRepository(signedIn: _me);
  final money = FakeMoneyRepository(auth);
  seed == null ? money.expenses.add(_entry('x1')) : seed(money);
  final households = FakeHouseholdStore();
  if (partner) {
    final h = households.create('u1', 'Home');
    households.addMember(h, 'u2', email: 'b@test.ph');
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: fakeBackend(
        auth: auth,
        profiles: FakeProfileRepository()
          ..onboarded.add('u1')
          ..names['u1'] = 'Andrea',
        households: households,
        money: money,
        initial: AppSession.ready,
      ),
      child: const AthenaApp(),
    ),
  );
  await tester.pumpAndSettle();
  if (route != AppRoutes.home) {
    GoRouter.of(tester.element(find.byType(HomeScreen))).go(route);
    await tester.pumpAndSettle();
  }
  return money;
}

Future<void> _tap(WidgetTester tester, Finder what) async {
  await tester.tap(what.hitTestable().last);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String digits) async {
  for (final d in digits.split('')) {
    await tester.tap(
      find.descendant(of: find.byType(SheetKeypad), matching: find.text(d)),
    );
    await tester.pump();
  }
}

Finder get _row => find.descendant(
  of: find.byType(WalletTransactionRow),
  matching: find.text('Food & Dining'),
);

void main() {
  setUpAll(loadAppFonts);

  testWidgets('tapping an expense opens it, and saving changes it', (
    tester,
  ) async {
    final money = await _pump(tester);
    final before = money.expenses.single;
    await _tap(tester, _row);
    expect(find.text(AppStrings.editExpense), findsOneWidget);
    expect(find.text('₱650.00'), findsWidgets);

    // The first digit starts a new amount.
    await _type(tester, '80');
    await _tap(tester, find.text('Food & Dining'));
    await _tap(tester, find.text('Transportation'));
    await _tap(tester, find.text(AppStrings.shareWithPartner));
    await _tap(tester, find.text(AppStrings.saveChanges));

    final after = money.expenses.single;
    expect(find.byType(EditEntrySheet), findsNothing);
    expect(after.id, before.id);
    expect(after.amount, const Money(8000));
    expect(after.categoryId, 'transport');
    expect(after.visibility, RowVisibility.shared);
    expect(after.date, before.date);
    expect(after.createdAt, before.createdAt);

    expect(find.text(AppStrings.changesSaved), findsOneWidget);
    await _tap(tester, find.text(AppStrings.undo));
    final undone = money.expenses.single;
    expect(undone.amount, before.amount);
    expect(undone.categoryId, 'food');
    expect(undone.visibility, RowVisibility.private);
  });

  testWidgets('+ works on the amount that is already there', (tester) async {
    final money = await _pump(tester);
    await _tap(tester, _row);
    await _type(tester, '+50');
    await _tap(tester, find.text(AppStrings.saveChanges));
    expect(money.expenses.single.amount, const Money(70000));
  });

  testWidgets('saving without a change only closes the sheet', (tester) async {
    final money = await _pump(tester);
    // Any write would fail.
    money.failWith = const MoneyFailure(MoneyFailureKind.network);
    await _tap(tester, _row);
    await _tap(tester, find.text(AppStrings.saveChanges));
    expect(find.byType(EditEntrySheet), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('an expense can be deleted, and Undo brings it back', (
    tester,
  ) async {
    final money = await _pump(tester);
    final before = money.expenses.single;
    await _tap(tester, _row);
    await _tap(tester, find.text(AppStrings.delete));
    expect(money.expenses, isEmpty);
    expect(find.text(AppStrings.expenseDeleted), findsOneWidget);
    expect(_row, findsNothing);

    // The message leaves the tab bar free.
    final bar = tester.getRect(find.text(AppStrings.navWallet));
    final undo = tester.getRect(find.text(AppStrings.undo));
    expect(undo.bottom, lessThan(bar.top));

    await _tap(tester, find.text(AppStrings.undo));
    expect(money.expenses.single, same(before));
    expect(_row, findsOneWidget);
  });

  testWidgets('income can be deleted too', (tester) async {
    final money = await _pump(
      tester,
      seed: (m) => m.income.add(_entry('i1', category: 'salary')),
    );
    await _tap(
      tester,
      find.descendant(
        of: find.byType(WalletTransactionRow),
        matching: find.text('Salary'),
      ),
    );
    expect(find.text(AppStrings.editIncome), findsOneWidget);
    await _tap(tester, find.text(AppStrings.delete));
    expect(money.income, isEmpty);
    expect(find.text(AppStrings.incomeDeleted), findsOneWidget);
    await _tap(tester, find.text(AppStrings.undo));
    expect(money.income.single.id, 'i1');
  });

  testWidgets('deleting a bill payment marks the bill as not paid', (
    tester,
  ) async {
    final money = await _pump(
      tester,
      seed: (m) {
        m.expenses.add(_entry('x1', category: 'bills', billId: 't1'));
        m.toPayItems.add(
          ToPayItem(
            id: 't1',
            ownerId: 'u1',
            name: 'Internet',
            amount: const Money(65000),
            dueDate: CalendarDate.fromDateTime(DateTime.now()),
            visibility: RowVisibility.private,
            paidAt: DateTime.now(),
          ),
        );
      },
    );
    await _tap(
      tester,
      find.descendant(
        of: find.byType(WalletTransactionRow),
        matching: find.text('Bills & Utilities'),
      ),
    );
    // It says so before you delete.
    expect(find.text(AppStrings.paidThisBill('Internet')), findsOneWidget);
    await _tap(tester, find.text(AppStrings.delete));
    expect(money.expenses, isEmpty);
    expect(money.toPayItems.single.isPaid, isFalse);
    expect(find.text(AppStrings.billUnpaidAgain('Internet')), findsOneWidget);

    await _tap(tester, find.text(AppStrings.undo));
    expect(money.expenses.single.billId, 't1');
    expect(money.toPayItems.single.isPaid, isTrue);
  });

  testWidgets('a delete that fails keeps the sheet and says why', (
    tester,
  ) async {
    final money = await _pump(tester);
    money.failWith = const MoneyFailure(MoneyFailureKind.network);
    await _tap(tester, _row);
    await _tap(tester, find.text(AppStrings.delete));
    expect(find.byType(EditEntrySheet), findsOneWidget);
    expect(find.text(AppStrings.moneyOffline), findsOneWidget);
    expect(money.expenses, hasLength(1));
  });

  testWidgets('with large text the sheet scrolls to the error', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final money = await _pump(tester);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    money.failWith = const MoneyFailure(MoneyFailureKind.network);
    await tester.ensureVisible(_row);
    await tester.pumpAndSettle();
    await tester.tap(_row);
    await tester.pumpAndSettle();
    await _tap(tester, find.text(AppStrings.delete));
    expect(find.text(AppStrings.moneyOffline).hitTestable(), findsOneWidget);
  });

  testWidgets("your partner's entries do not open", (tester) async {
    await _pump(
      tester,
      partner: true,
      seed: (m) => m.expenses.add(
        _entry('x2', owner: 'u2', visibility: RowVisibility.shared),
      ),
    );
    ProviderScope.containerOf(
      tester.element(find.byType(AthenaApp)),
    ).read(scopeProvider.notifier).select(Scope.ours);
    await tester.pumpAndSettle();
    expect(_row, findsOneWidget);
    await _tap(tester, _row);
    expect(find.byType(EditEntrySheet), findsNothing);
  });

  testWidgets('Home and Statistics open an entry too', (tester) async {
    await _pump(tester, route: AppRoutes.home);
    await _tap(
      tester,
      find.descendant(
        of: find.byType(HomeRecentCard),
        matching: find.text('Food & Dining'),
      ),
    );
    expect(find.byType(EditEntrySheet), findsOneWidget);
    Navigator.of(tester.element(find.byType(EditEntrySheet))).pop();
    await tester.pumpAndSettle();

    GoRouter.of(
      tester.element(find.byType(HomeScreen)),
    ).go(AppRoutes.statistics);
    await tester.pumpAndSettle();
    final row = find.descendant(
      of: find.byType(StatsTransactionsCard),
      matching: find.text('Food & Dining'),
    );
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await _tap(tester, row);
    expect(find.byType(EditEntrySheet), findsOneWidget);
  });

  testWidgets('a bill shows an empty box until it is paid', (tester) async {
    final money = await _pump(
      tester,
      seed: (m) => m.toPayItems.add(
        ToPayItem(
          id: 't1',
          ownerId: 'u1',
          name: 'Water',
          amount: const Money(38000),
          dueDate: CalendarDate.fromDateTime(DateTime.now()),
          visibility: RowVisibility.private,
        ),
      ),
    );
    Finder tick() => find.descendant(
      of: find.byType(PaidCheck),
      matching: find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is CheckPainter,
      ),
    );
    expect(tick(), findsNothing);
    final check = tester.getSemantics(
      find.bySemanticsLabel('${AppStrings.paid}: Water'),
    );
    expect(
      check,
      isSemantics(hasCheckedState: true, isChecked: false, hasTapAction: true),
    );
    await _tap(tester, find.byType(PaidCheck));
    expect(money.toPayItems.single.isPaid, isTrue);
    expect(tick(), findsOneWidget);
  });

  test('an amount goes into the keypad as if it was typed', () {
    expect(CalcState.of(const Money(12000), kPhp).text, '120');
    expect(CalcState.of(const Money(12050), kPhp).text, '120.50');
    expect(CalcState.of(const Money(12005), kPhp).text, '120.05');
    expect(CalcState.of(const Money(120), kCurrencies['JPY']!).text, '120');
  });
}
