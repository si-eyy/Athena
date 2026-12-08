import 'package:athena/app.dart';
import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/home/presentation/home_screen.dart';
import 'package:athena/features/statistics/presentation/statistics_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/fake_backend.dart';
import '../helpers/fake_money.dart';

const me = AuthUser(id: 'u1', email: 'c@test.ph');

Future<void> _pumpStats(
  WidgetTester tester, {
  void Function(FakeMoneyRepository money)? seed,
  bool partner = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 1000);
  addTearDown(tester.view.reset);
  final auth = FakeAuthRepository(signedIn: me);
  final money = FakeMoneyRepository(auth);
  seed?.call(money);
  final profiles = FakeProfileRepository()
    ..onboarded.add('u1')
    ..names['u1'] = 'Charles';
  final households = FakeHouseholdStore();
  if (partner) {
    final h = households.create('u1', 'Home');
    households.addMember(h, 'u2', email: 'andrea@test.ph');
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
  GoRouter.of(tester.element(find.byType(HomeScreen))).go(AppRoutes.statistics);
  await tester.pumpAndSettle();
}

LedgerEntry _spend(String cat, int pesos) => LedgerEntry(
  id: 'x$cat',
  ownerId: 'u1',
  categoryId: cat,
  amount: Money(pesos * 100),
  date: CalendarDate.fromDateTime(DateTime.now()),
  visibility: RowVisibility.private,
  createdAt: DateTime.now(),
);

Finder _athena(AthenaNotice notice) =>
    find.byWidgetPredicate((w) => w is AthenaNoticeImage && w.notice == notice);

void main() {
  testWidgets('with no budget Athena asks for one', (tester) async {
    await _pumpStats(tester);
    expect(find.text(AppStrings.dailySpending), findsOneWidget);
    expect(find.text(AppStrings.separateBudget('Charles')), findsOneWidget);
    expect(find.text(AppStrings.noPeriodBudget), findsOneWidget);
    expect(find.textContaining("Let's set a budget, Charles"), findsOneWidget);
    expect(_athena(AthenaNotice.noBudget), findsOneWidget);
  });

  testWidgets('over budget shows the red figures', (tester) async {
    await _pumpStats(
      tester,
      seed: (m) => m
        ..expenses.addAll([_spend('food', 700), _spend('bills', 420)])
        ..budgets.add(
          const Budget(
            id: 'b1',
            ownerId: 'u1',
            amount: Money(100000),
            period: PeriodType.daily,
            visibility: RowVisibility.private,
          ),
        ),
    );
    expect(find.text(AppStrings.ofPeriodBudget('112%')), findsOneWidget);
    expect(find.text('₱1,120 / ₱1,000'), findsOneWidget);
    expect(find.text(AppStrings.usedPct('112%')), findsWidgets);
    expect(find.text(AppStrings.overBy('₱120')), findsOneWidget);
    expect(
      find.text(AppStrings.statusTitle('Charles', BudgetStatus.overspending)),
      findsOneWidget,
    );
    expect(find.text('Food & Dining'), findsNWidgets(2)); // legend + top
    expect(find.byType(StatsMemberCard), findsOneWidget);
    expect(_athena(AthenaNotice.overspending), findsOneWidget);
  });

  testWidgets('the tabs switch the period', (tester) async {
    await _pumpStats(tester);
    await tester.tap(find.text(AppStrings.monthly));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.monthlySpendingTitle), findsOneWidget);
    await tester.tap(find.text(AppStrings.weekly));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.weeklySpending), findsOneWidget);
  });

  testWidgets('with a partner the chip switches to the shared view', (
    tester,
  ) async {
    await _pumpStats(tester, partner: true);
    expect(find.text(AppStrings.separateBudget('Charles')), findsOneWidget);
    expect(find.byType(StatsMemberCard), findsOneWidget);
    await tester.tap(find.byType(StatsModeChip));
    await tester.pumpAndSettle();
    expect(
      find.text(AppStrings.sharedBudget('Charles', 'andrea')),
      findsOneWidget,
    );
    expect(find.byType(StatsMemberCard), findsNWidgets(2));
    expect(find.text(AppStrings.sharedBadge), findsOneWidget);
  });
}
