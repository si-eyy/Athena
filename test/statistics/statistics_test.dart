import 'package:athena/app.dart';
import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/home/presentation/home_screen.dart';
import 'package:athena/features/statistics/presentation/statistics_notice.dart';
import 'package:athena/features/statistics/presentation/statistics_parts.dart';
import 'package:athena/features/statistics/presentation/statistics_screen.dart';
import 'package:athena/features/transactions/application/money_controller.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/floating_nav_pill.dart';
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
  double height = 1000,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(390, height);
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
    // Legend, top spending and the transaction.
    expect(find.text('Food & Dining'), findsNWidgets(3));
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

  testWidgets('the header lines up on one column', (tester) async {
    await _pumpStats(tester);
    final screen = find.byType(StatisticsScreen);
    Rect rect(Finder f) =>
        tester.getRect(find.descendant(of: screen, matching: f));
    final title = rect(find.text(AppStrings.navStatistics));
    // What is drawn; both take taps on 44.
    final button = rect(
      find.byType(HomePartnerButton),
    ).deflate(HomePartnerButton.margin);
    final chip = EdgeInsets.symmetric(
      vertical: StatsModeChip.margin,
    ).deflateRect(rect(find.byKey(const ValueKey('mode-chip'))));
    final tabs = rect(find.byType(StatsPeriodTabs));
    expect([title.left, chip.left, tabs.left], everyElement(20));
    expect([button.right, chip.right, tabs.right], everyElement(370));
    expect(title.center.dy, moreOrLessEquals(button.center.dy, epsilon: 1));
    expect(chip.top - button.bottom, 12);
    expect(tabs.top - chip.bottom, 12);
    expect(tabs.height, 44);

    // The white pill: the same gap all round, centred on each label.
    final pill = find.byKey(const ValueKey('period-pill'));
    expect(rect(pill).top - tabs.top, tabs.bottom - rect(pill).bottom);
    expect(rect(pill).left - tabs.left, 4);
    for (final label in [
      AppStrings.daily,
      AppStrings.weekly,
      AppStrings.monthly,
    ]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(
        rect(find.text(label)).center.dx,
        moreOrLessEquals(rect(pill).center.dx, epsilon: 0.6),
      );
    }
    expect(tabs.right - rect(pill).right, 4);
  });

  testWidgets('the notice stays put while the page scrolls under it', (
    tester,
  ) async {
    await _pumpStats(tester, height: 700);
    final notice = find.byType(StatsStatusBanner);
    final before = tester.getRect(notice);
    final nav = tester.getRect(find.byType(FloatingNavPill));
    expect(before.bottom, lessThanOrEqualTo(nav.top - 8));

    await tester.drag(find.byType(StatsSpendingCard), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(tester.getRect(notice), before);
    // Scrolled to the end, the last card is clear of the notice.
    expect(
      tester.getRect(find.byType(StatsSnapshotCard)).bottom,
      lessThan(before.top),
    );
  });

  testWidgets('the notice shrinks to a small Athena, and a tap opens it', (
    tester,
  ) async {
    await _pumpStats(tester, height: 844);
    final words = find.byType(StatsStatusBanner);
    final small = find.bySemanticsLabel(
      AppStrings.readAgain(
        AppStrings.statusTitle('Charles', BudgetStatus.noBudget),
      ),
    );
    expect(words, findsOneWidget);
    expect(small, findsNothing);

    Future<void> read() async {
      await tester.pump(StatsPinnedNotice.reading);
      await tester.pumpAndSettle();
    }

    await read();
    expect(words, findsNothing);
    final rect = tester.getRect(small);
    expect(rect.shortestSide, greaterThanOrEqualTo(44));
    expect(rect.right, 374); // in line with the cards
    expect(
      rect.bottom,
      lessThan(tester.getRect(find.byType(FloatingNavPill)).top),
    );

    await tester.tap(small);
    await tester.pumpAndSettle();
    expect(words, findsOneWidget);
    expect(small, findsNothing);
    await read();
    expect(small, findsOneWidget);
  });

  testWidgets('the notice waits for you while another tab is open', (
    tester,
  ) async {
    await _pumpStats(tester);
    final router = GoRouter.of(tester.element(find.byType(StatisticsScreen)));
    router.go(AppRoutes.home);
    await tester.pumpAndSettle();
    await tester.pump(StatsPinnedNotice.reading * 2);
    router.go(AppRoutes.statistics);
    await tester.pumpAndSettle();
    expect(find.byType(StatsStatusBanner), findsOneWidget);
  });

  testWidgets('with a screen reader the notice stays in words', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _pumpStats(tester);
    await tester.pump(StatsPinnedNotice.reading * 2);
    await tester.pumpAndSettle();
    expect(find.byType(StatsStatusBanner), findsOneWidget);
  });

  testWidgets('the chart leaves out what was not spent on', (tester) async {
    await _pumpStats(tester, seed: (m) => m.expenses.add(_spend('food', 700)));
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('0%'), findsNothing);
  });

  testWidgets('a closed notice comes back only with something new', (
    tester,
  ) async {
    late FakeMoneyRepository money;
    await _pumpStats(tester, seed: (m) => money = m);
    final notice = find.byType(StatsStatusBanner);
    expect(notice, findsOneWidget);

    await tester.tap(find.bySemanticsLabel(AppStrings.closeNotice));
    await tester.pumpAndSettle();
    expect(notice, findsNothing);

    final c = ProviderScope.containerOf(
      tester.element(find.byType(StatisticsScreen)),
    );
    await c.read(moneyProvider.notifier).reload();
    await tester.pumpAndSettle();
    expect(notice, findsNothing); // same news

    money
      ..expenses.add(_spend('food', 700))
      ..budgets.add(
        const Budget(
          id: 'b1',
          ownerId: 'u1',
          amount: Money(50000),
          period: PeriodType.daily,
          visibility: RowVisibility.private,
        ),
      );
    await c.read(moneyProvider.notifier).reload();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    // On its way up.
    final rising = tester.getRect(notice).top;
    await tester.pumpAndSettle();
    expect(tester.getRect(notice).top, lessThan(rising));
    expect(_athena(AthenaNotice.overspending), findsOneWidget);

    // Swiping down puts it away too.
    await tester.fling(notice, const Offset(0, 120), 900);
    await tester.pumpAndSettle();
    expect(find.byType(StatsPinnedNotice), findsOneWidget);
    expect(notice, findsNothing);
  });
}
