import 'package:athena/app.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/home/presentation/home_screen.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';
import 'package:athena/features/wallet/presentation/money_sheets.dart';
import 'package:athena/features/wallet/presentation/wallet_parts.dart';
import 'package:athena/features/wallet/presentation/wallet_screen.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/fake_backend.dart';
import '../helpers/fake_money.dart';

ToPayItem _bill({
  String owner = 'u1',
  RowVisibility visibility = RowVisibility.private,
  DateTime? paidAt,
}) => ToPayItem(
  id: 't1',
  ownerId: owner,
  name: 'Water',
  amount: const Money(30000),
  dueDate: const CalendarDate(2026, 12, 30),
  visibility: visibility,
  paidAt: paidAt,
);

Future<FakeMoneyRepository> _open(
  WidgetTester tester,
  ToPayItem bill, {
  bool shared = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 1200);
  addTearDown(tester.view.reset);
  final auth = FakeAuthRepository(
    signedIn: const AuthUser(id: 'u1', email: 'a@test.ph'),
  );
  final money = FakeMoneyRepository(auth)..toPayItems.add(bill);
  final households = FakeHouseholdStore();
  households.addMember(
    households.create('u1', 'Home'),
    'u2',
    email: 'b@test.ph',
  );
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
  GoRouter.of(tester.element(find.byType(HomeScreen))).go(AppRoutes.wallet);
  await tester.pumpAndSettle();
  if (shared) {
    ProviderScope.containerOf(
      tester.element(find.byType(WalletScreen)),
    ).read(scopeProvider.notifier).select(Scope.ours);
    await tester.pumpAndSettle();
  }
  await _tap(
    tester,
    find.descendant(
      of: find.byType(WalletToPayRow),
      matching: find.text('Water'),
    ),
  );
  expect(find.byType(BillSheet), findsOneWidget);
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

void main() {
  testWidgets('a bill can be changed, and changed back', (tester) async {
    final money = await _open(tester, _bill());
    expect(find.text('₱300.00'), findsWidgets);
    expect(find.text('30 December 2026'), findsWidgets);
    await _type(tester, '450');
    await tester.enterText(find.byType(TextField), 'Water and gas');
    await tester.pump();
    await _tap(tester, find.text(AppStrings.shareWithPartner));
    await _tap(tester, find.text(AppStrings.saveChanges));

    expect(find.byType(BillSheet), findsNothing);
    final after = money.toPayItems.single;
    expect(after.name, 'Water and gas');
    expect(after.amount, const Money(45000));
    expect(after.visibility, RowVisibility.shared);
    expect(after.dueDate, const CalendarDate(2026, 12, 30));
    expect(find.text(AppStrings.changesSaved), findsOneWidget);

    await _tap(tester, find.text(AppStrings.undo));
    expect(money.toPayItems.single.name, 'Water');
    expect(money.toPayItems.single.amount, const Money(30000));
    expect(money.toPayItems.single.visibility, RowVisibility.private);
  });

  testWidgets('saving without a change just closes', (tester) async {
    final money = await _open(tester, _bill());
    money.failWith = const MoneyFailure(MoneyFailureKind.network);
    await _tap(tester, find.text(AppStrings.saveChanges));
    expect(find.byType(BillSheet), findsNothing);
    expect(find.text(AppStrings.changesSaved), findsNothing);
  });

  testWidgets('a bill needs its name', (tester) async {
    final money = await _open(tester, _bill());
    await tester.enterText(find.byType(TextField), ' ');
    await tester.pump();
    await _tap(tester, find.text(AppStrings.saveChanges));
    expect(find.text(AppStrings.needBillName), findsOneWidget);
    await _tap(tester, find.text(AppStrings.markPaid));
    expect(find.byType(BillSheet), findsOneWidget);
    expect(money.toPayItems.single.isPaid, isFalse);
  });

  testWidgets('Mark as paid pays the amount in the field', (tester) async {
    final money = await _open(tester, _bill());
    await _type(tester, '320');
    await _tap(tester, find.text(AppStrings.markPaid));
    expect(money.toPayItems.single.isPaid, isTrue);
    expect(money.toPayItems.single.amount, const Money(32000));
    expect(money.expenses.single.amount, const Money(32000));
    expect(find.text(AppStrings.billPaid('Water')), findsOneWidget);

    await _tap(tester, find.text(AppStrings.undo));
    expect(money.toPayItems.single.isPaid, isFalse);
    expect(money.expenses, isEmpty);
  });

  testWidgets('a paid bill can only be marked as not paid, or deleted', (
    tester,
  ) async {
    final money = await _open(tester, _bill(paidAt: DateTime(2026, 12, 20)));
    expect(find.text(AppStrings.paidBill), findsOneWidget);
    expect(find.byType(SheetKeypad), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.text(AppStrings.billPaidNote), findsOneWidget);
    await _tap(tester, find.text(AppStrings.markUnpaidButton));
    expect(find.byType(BillSheet), findsNothing);
    expect(money.toPayItems.single.isPaid, isFalse);
    expect(find.text(AppStrings.billNotPaid('Water')), findsOneWidget);
  });

  testWidgets('deleting your own bill can be undone', (tester) async {
    final paid = DateTime(2026, 12, 20);
    final money = await _open(tester, _bill(paidAt: paid));
    await _tap(tester, find.text(AppStrings.delete));
    expect(money.toPayItems, isEmpty);
    expect(find.text(AppStrings.billDeleted('Water')), findsOneWidget);
    await _tap(tester, find.text(AppStrings.undo));
    expect(money.toPayItems.single.id, 't1');
    expect(money.toPayItems.single.paidAt, paid);
  });

  testWidgets("your partner's bill asks before it goes", (tester) async {
    final money = await _open(
      tester,
      _bill(owner: 'u2', visibility: RowVisibility.shared),
      shared: true,
    );
    // Who sees it is up to its owner.
    expect(find.text(AppStrings.shareWithPartner), findsNothing);
    await _tap(tester, find.text(AppStrings.delete));
    expect(find.text(AppStrings.deleteBillQuestion('Water')), findsOneWidget);
    await _tap(tester, find.widgetWithText(TextButton, AppStrings.cancel));
    expect(money.toPayItems, hasLength(1));

    await _tap(tester, find.text(AppStrings.delete));
    await _tap(tester, find.widgetWithText(TextButton, AppStrings.delete));
    expect(money.toPayItems, isEmpty);
    expect(find.text(AppStrings.billDeleted('Water')), findsOneWidget);
    expect(find.text(AppStrings.undo), findsNothing);
  });

  testWidgets('a failed change keeps the bill open and says why', (
    tester,
  ) async {
    final money = await _open(tester, _bill());
    money.failWith = const MoneyFailure(MoneyFailureKind.network);
    await _type(tester, '9');
    await _tap(tester, find.text(AppStrings.saveChanges));
    expect(find.byType(BillSheet), findsOneWidget);
    expect(find.text(AppStrings.moneyOffline), findsOneWidget);
    expect(money.toPayItems.single.amount, const Money(30000));
  });
}
