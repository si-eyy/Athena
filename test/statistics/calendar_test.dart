import 'package:athena/app.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/home/domain/empty_engine_data.dart';
import 'package:athena/features/home/presentation/day_strip.dart';
import 'package:athena/features/statistics/presentation/statistics_notice.dart';
import 'package:athena/features/statistics/presentation/statistics_parts.dart';
import 'package:athena/features/statistics/presentation/statistics_screen.dart';
import 'package:athena/features/statistics/presentation/stats_days.dart';
import 'package:athena/features/transactions/domain/seed_categories.dart';
import 'package:athena/features/wallet/presentation/money_sheets.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_backend.dart';

const _today = CalendarDate(2026, 12, 25); // a Friday

LedgerEntry _e(String id, String cat, int pesos, int day, int hour) =>
    LedgerEntry(
      id: id,
      ownerId: 'u1',
      categoryId: cat,
      amount: Money(pesos * 100),
      date: CalendarDate(2026, 12, day),
      visibility: RowVisibility.private,
      createdAt: DateTime(2026, 12, day, hour),
    );

final _data = EngineData(
  currentUserId: 'u1',
  anchor: _today,
  categories: kSeedExpenseCategories,
  income: [_e('i', 'salary', 1500, 22, 10)],
  expenses: [
    _e('a', 'food', 145, 25, 19),
    for (var i = 0; i < 6; i++) _e('m$i', 'bills', 100 + i, 21, 8 + i),
  ],
);

Future<void> _pump(
  WidgetTester tester, {
  Size size = const Size(390, 1600),
  double text = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...fakeBackend(
          auth: FakeAuthRepository(
            signedIn: const AuthUser(id: 'u1', email: 'c@test.ph'),
          ),
          profiles: FakeProfileRepository()
            ..onboarded.add('u1')
            ..names['u1'] = 'Charles',
          initial: AppSession.ready,
        ),
        engineDataProvider.overrideWithValue(_data),
      ],
      child: const AthenaApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// The number tile of a December day.
Finder _day(int n) =>
    find.descendant(of: find.byType(DayStrip), matching: find.text('$n'));

Finder _inList(String text) => find.descendant(
  of: find.byType(StatsTransactionsCard),
  matching: find.text(text),
);

Future<void> _openStats(WidgetTester tester) async {
  await tester.tap(_day(25));
  await tester.pumpAndSettle();
  expect(find.byType(StatisticsScreen), findsOneWidget);
}

void main() {
  testWidgets('Home shows what each day cost, and opens it', (tester) async {
    await _pump(tester);
    expect(find.text(AppStrings.dailySnapshot), findsOneWidget);
    expect(find.text('₱145'), findsWidgets); // under today
    expect(find.text('₱615'), findsOneWidget); // under the 21st
    expect(find.text('+₱1,500'), findsOneWidget); // only income on the 22nd

    await tester.tap(_day(21));
    await tester.pumpAndSettle();
    expect(find.byType(StatisticsScreen), findsOneWidget);
    expect(find.text('Monday, 21 December'), findsOneWidget);
    expect(find.text(AppStrings.entryCount(6)), findsOneWidget);
  });

  testWidgets('tomorrow cannot be opened', (tester) async {
    await _pump(tester);
    await tester.tap(_day(26), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(StatisticsScreen), findsNothing);
  });

  testWidgets('a day changes the figures and the list, Today goes back', (
    tester,
  ) async {
    await _pump(tester);
    await _openStats(tester);
    expect(find.text('Friday, 25 December'), findsOneWidget);
    expect(_inList('₱145.00'), findsOneWidget);
    expect(_inList('7pm'), findsOneWidget);
    expect(find.byType(StatsStatusBanner), findsOneWidget);

    await tester.tap(_day(22));
    await tester.pumpAndSettle();
    expect(_inList('+₱1,500.00'), findsOneWidget);
    expect(_inList('₱145.00'), findsNothing);
    // Athena's notice is about now, not a day gone by.
    expect(find.byType(StatsStatusBanner), findsNothing);
    expect(find.byType(StatsPinnedNotice), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(AppStrings.backToToday));
    await tester.pumpAndSettle();
    expect(find.text('Friday, 25 December'), findsOneWidget);
    expect(find.bySemanticsLabel(AppStrings.backToToday), findsNothing);
  });

  testWidgets('Weekly lists the week around the day, a few at first', (
    tester,
  ) async {
    await _pump(tester);
    await _openStats(tester);
    await tester.tap(find.text(AppStrings.weekly));
    await tester.pumpAndSettle();
    expect(find.text('21 – 27 December'), findsOneWidget);
    expect(_inList(AppStrings.entryCount(8)), findsOneWidget);
    expect(_inList('25 Dec · 7pm'), findsOneWidget);
    expect(_inList('₱100.00'), findsNothing);

    await tester.tap(_inList(AppStrings.showAll(8)));
    await tester.pumpAndSettle();
    expect(_inList('₱100.00'), findsOneWidget);
    await tester.tap(_inList(AppStrings.showLess));
    await tester.pumpAndSettle();
    expect(_inList('₱100.00'), findsNothing);
  });

  testWidgets('an empty day says so; only today offers to add', (tester) async {
    await _pump(tester);
    await _openStats(tester);
    await tester.tap(_day(23));
    await tester.pumpAndSettle();
    expect(_inList(AppStrings.nothingThen), findsOneWidget);
    expect(_inList(AppStrings.addOne), findsNothing);
  });

  testWidgets('the month calendar jumps to a day off the strip', (
    tester,
  ) async {
    await _pump(tester, size: const Size(390, 844));
    await _openStats(tester);
    expect(_day(2), findsNothing);
    await tester.tap(find.bySemanticsLabel(AppStrings.pickDate));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(Dialog), matching: find.text('2')),
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Wednesday, 2 December'), findsOneWidget);
    final strip = tester.getRect(find.byType(DayStrip));
    final day = tester.getRect(_day(2));
    expect(strip.contains(day.center), isTrue);
  });

  testWidgets('swiping shows older days', (tester) async {
    await _pump(tester);
    expect(_day(12), findsNothing);
    await tester.drag(find.byType(DayStrip), const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(_day(12), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    await _pump(tester, size: const Size(320, 568), text: 1.6);
    await tester.ensureVisible(_day(25));
    await tester.pumpAndSettle();
    await _openStats(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the calculator reaches both sides and the bottom', (
    tester,
  ) async {
    await _pump(tester, size: const Size(390, 844));
    tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    for (final open in [
      showAddEntrySheet,
      showAddToPaySheet,
      showAddGoalSheet,
    ]) {
      open(tester.element(find.byType(DayStrip)));
      await tester.pumpAndSettle();
      final pad = tester.getRect(find.byType(SheetKeypad));
      expect(pad.left, 0);
      expect(pad.right, 390);
      expect(pad.bottom, 844);
      final one = tester.getRect(
        find.descendant(
          of: find.byType(SheetKeypad),
          matching: find.bySemanticsLabel('1'),
        ),
      );
      final three = tester.getRect(
        find.descendant(
          of: find.byType(SheetKeypad),
          matching: find.bySemanticsLabel('3'),
        ),
      );
      expect(one.left, 390 - three.right); // the same space on both sides
      await tester.tapAt(const Offset(195, 10));
      await tester.pumpAndSettle();
    }
  });
}
