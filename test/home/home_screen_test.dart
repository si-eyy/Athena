import 'package:athena/app.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/home/domain/empty_engine_data.dart';
import 'package:athena/features/home/presentation/home_screen.dart';
import 'package:athena/features/household/presentation/partner_sheet.dart';
import 'package:athena/features/transactions/domain/seed_categories.dart';
import 'package:athena/features/wallet/presentation/money_sheets.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_backend.dart';

LedgerEntry _entry(String id, String cat, int pesos, int day, int hour) =>
    LedgerEntry(
      id: id,
      ownerId: 'u1',
      categoryId: cat,
      amount: Money(pesos * 100),
      date: CalendarDate(2026, 12, day),
      visibility: RowVisibility.private,
      createdAt: DateTime(2026, 12, day, hour),
    );

EngineData _sample() => EngineData(
  currentUserId: 'u1',
  anchor: const CalendarDate(2026, 12, 7),
  categories: kSeedExpenseCategories,
  income: [_entry('i1', 'food', 15000, 1, 8)],
  expenses: [_entry('x1', 'food', 650, 7, 9), _entry('x2', 'bills', 30, 5, 17)],
  budgets: const [
    Budget(
      id: 'b1',
      ownerId: 'u1',
      amount: Money(1500000),
      period: PeriodType.monthly,
      visibility: RowVisibility.private,
    ),
  ],
  toPayItems: const [
    ToPayItem(
      id: 't1',
      ownerId: 'u1',
      name: 'Electric Bill',
      amount: Money(250000),
      dueDate: CalendarDate(2026, 12, 26),
      visibility: RowVisibility.private,
    ),
  ],
);

Future<void> _pump(
  WidgetTester tester, {
  String name = 'Andrea',
  String currency = 'PHP',
  EngineData? data,
  bool settle = true,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 1016);
  addTearDown(tester.view.reset);
  final profiles = FakeProfileRepository()
    ..onboarded.add('u1')
    ..names['u1'] = name
    ..currencies['u1'] = currency;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...fakeBackend(
          auth: FakeAuthRepository(
            signedIn: const AuthUser(id: 'u1', email: 'a@test.ph'),
          ),
          profiles: profiles,
          initial: AppSession.ready,
        ),
        if (data != null) engineDataProvider.overrideWithValue(data),
      ],
      child: const AthenaApp(),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump();
  }
}

void main() {
  testWidgets('greets the user by the name from onboarding', (tester) async {
    await _pump(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text(AppStrings.helloName('Andrea')), findsOneWidget);
  });

  testWidgets('without a name it says Hello!', (tester) async {
    await _pump(tester, name: '');
    expect(find.text(AppStrings.helloThere), findsOneWidget);
  });

  testWidgets('a fresh account shows zero and nothing due', (tester) async {
    await _pump(tester);
    expect(find.text('₱0.00'), findsNWidgets(3)); // total, income, expenses
    expect(find.text(AppStrings.setBudget), findsOneWidget);
    expect(find.text(AppStrings.noBudgetYet), findsOneWidget);
    expect(find.text('PESO'), findsOneWidget);
    expect(find.text(AppStrings.nothingDue), findsOneWidget);
    expect(find.text(AppStrings.addBill), findsOneWidget);
    expect(find.text(AppStrings.nothingYet), findsOneWidget);
    expect(find.text(AppStrings.expand), findsNothing);
  });

  testWidgets('uses the currency chosen in onboarding', (tester) async {
    await _pump(tester, currency: 'USD');
    expect(find.text(r'$0.00'), findsNWidgets(3));
    expect(find.text('DOLLAR'), findsOneWidget);
  });

  testWidgets('shows the month figures, the next bill and recent rows', (
    tester,
  ) async {
    await _pump(tester, data: _sample());
    expect(find.text('₱15,000.00'), findsOneWidget); // income
    expect(find.text('₱680.00'), findsOneWidget); // expenses
    expect(find.text('₱14,320.00'), findsOneWidget); // left of the budget
    expect(find.text('of ₱15,000 a month'), findsOneWidget);
    // The savings wait for the month to end.
    expect(find.text('₱0.00'), findsOneWidget);
    expect(find.text('+₱14,320 joins on 1 Jan'), findsOneWidget);
    expect(find.text('26 December'), findsOneWidget);
    expect(find.text('Electric Bill'), findsOneWidget);
    expect(find.text('₱2,500.00'), findsOneWidget); // what it costs
    expect(find.text(AppStrings.viewBill), findsOneWidget);
    expect(find.text('₱680'), findsNWidgets(2)); // donut and progress
    expect(find.text('₱15,000 budget'), findsOneWidget);

    // One row like Figma, newest first.
    expect(find.text('9am · 7 December 2026'), findsOneWidget);
    expect(find.text('₱ 650.00'), findsOneWidget);
    expect(find.text('₱ 30.00'), findsNothing);

    await tester.ensureVisible(find.text(AppStrings.expand));
    await tester.tap(find.text(AppStrings.expand));
    await tester.pumpAndSettle();
    expect(find.text('₱ 30.00'), findsOneWidget);
    expect(find.text('+₱ 15,000.00'), findsOneWidget);
    await tester.tap(find.text(AppStrings.showLess));
    await tester.pumpAndSettle();
    expect(find.text('₱ 30.00'), findsNothing);
  });

  testWidgets('Balance opens Add on the budget, with its period', (
    tester,
  ) async {
    await _pump(tester, data: _sample());
    await tester.tap(find.text(AppStrings.balanceLabel));
    await tester.pumpAndSettle();
    final sheet = tester.widget<AddEntrySheet>(find.byType(AddEntrySheet));
    expect(sheet.startOnBudget, isTrue);
    expect(sheet.period, PeriodType.monthly);
    expect(find.text(AppStrings.addBudgetTitle), findsOneWidget);
    expect(find.text(AppStrings.monthly), findsOneWidget);
  });

  testWidgets('Set Budget saves a budget and Balance counts it down', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text(AppStrings.setBudget));
    await tester.pumpAndSettle();
    // The keypad types the budget, not the income above it.
    for (final key in ['5', '0', '0']) {
      await tester.tap(find.text(key).last);
      await tester.pump();
    }
    await tester.tap(find.text(AppStrings.periodHint));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.daily).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.addIncomeBudgetButton));
    await tester.pumpAndSettle();
    expect(find.byType(AddEntrySheet), findsNothing);
    expect(find.text('₱500.00'), findsOneWidget);
    expect(find.text('of ₱500 today'), findsOneWidget);
    expect(find.text('Ends today'), findsOneWidget);
  });

  testWidgets('once a month has ended the card says what was saved', (
    tester,
  ) async {
    final last = _sample();
    await _pump(
      tester,
      data: EngineData(
        currentUserId: 'u1',
        anchor: const CalendarDate(2027, 1, 1),
        categories: last.categories,
        income: last.income,
        expenses: last.expenses,
        budgets: last.budgets,
      ),
    );
    expect(find.text('₱14,320.00'), findsOneWidget); // now in the total
    expect(find.text('Saved ₱14,320 last month'), findsOneWidget);
    expect(find.text('₱15,000.00'), findsOneWidget); // a whole new budget
  });

  testWidgets('the partner button opens the partner sheet', (tester) async {
    await _pump(tester);
    await tester.tap(find.bySemanticsLabel(AppStrings.yourPartner));
    await tester.pumpAndSettle();
    expect(find.byType(PartnerSheet), findsOneWidget);
  });

  testWidgets('+ opens Add, and Add Bill opens To Pay', (tester) async {
    await _pump(tester);
    await tester.tap(find.bySemanticsLabel(AppStrings.addEntry));
    await tester.pumpAndSettle();
    expect(find.byType(AddEntrySheet), findsOneWidget);
    await tester.tapAt(const Offset(195, 10)); // the dimmed page closes it
    await tester.pumpAndSettle();
    expect(find.byType(AddEntrySheet), findsNothing);
    await tester.tap(find.text(AppStrings.addBill));
    await tester.pumpAndSettle();
    expect(find.byType(AddToPaySheet), findsOneWidget);
  });

  testWidgets('View Bill opens the bill that is due', (tester) async {
    await _pump(tester, data: _sample());
    await tester.tap(find.text(AppStrings.viewBill));
    await tester.pumpAndSettle();
    expect(find.byType(BillSheet), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Electric Bill'), findsOneWidget);
    expect(find.text(AppStrings.markPaid), findsOneWidget);
  });

  testWidgets('categories with nothing spent are left out', (tester) async {
    await _pump(tester, data: _sample());
    expect(find.text('0%'), findsNothing);
    expect(find.text(AppStrings.nothingSpent), findsNothing);
  });

  testWidgets('with nothing spent the chart says so', (tester) async {
    await _pump(tester);
    expect(find.text('0%'), findsNothing);
    expect(find.text(AppStrings.nothingSpent), findsOneWidget);
  });

  testWidgets('Savings goes to Wallet', (tester) async {
    await _pump(tester);
    await tester.tap(find.text(AppStrings.savings));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsNothing);
    expect(find.text(AppStrings.balanceDetails), findsOneWidget);
  });

  testWidgets('with reduce motion on, amounts show at once', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _pump(tester, data: _sample(), settle: false);
    // No count-up: the final figure is there on the first frames.
    expect(find.text('₱15,000.00'), findsOneWidget);
  });
}
