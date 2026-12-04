import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_theme.dart';
import 'package:athena/shared/widgets/widgets.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../engine/helpers.dart';

Widget host(Widget child, {double textScale = 1, ThemeData? theme}) {
  return MaterialApp(
    theme: theme ?? AppTheme.light(),
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    ),
  );
}

void setScreen(WidgetTester tester, double width) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 1400);
  addTearDown(tester.view.reset);
}

final Map<String, String> names = {for (final c in kCats) c.id: c.name};

List<CategoryTotal> breakdown(List<LedgerEntry> rows) =>
    categoryBreakdown(rows, kCats);

TransactionRow txRow({required bool expense, int minor = 65000}) =>
    TransactionRow(entry: entry('t', minor), isExpense: expense);

ToPayItem bill({bool paid = false}) => ToPayItem(
  id: 'b',
  ownerId: 'me',
  name: 'Electric bill',
  amount: const Money(120000),
  dueDate: d('2026-10-20'),
  visibility: RowVisibility.private,
  paidAt: paid ? DateTime.utc(2026, 10, 1) : null,
);

GoalProgress goalOf({int current = 25000, int target = 100000}) {
  final g = Goal(
    id: 'g',
    ownerId: 'me',
    name: 'Laptop',
    target: Money(target),
    visibility: RowVisibility.private,
  );
  final cur = Money(current);
  return GoalProgress(
    goal: g,
    current: cur,
    remaining: g.target > cur ? g.target - cur : Money.zero,
    progressBps: pctBps(current, target),
    completed: current >= target,
  );
}

void main() {
  group('DonutChart', () {
    testWidgets('empty data draws one gray ring and a zero center', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          DonutChart(
            categories: breakdown(const []),
            centerValue: Money.zero.format(kPhp, showFraction: false),
            centerCaption: 'TOTAL',
          ),
        ),
      );
      final chart = tester.widget<PieChart>(find.byType(PieChart));
      expect(chart.data.sections.length, 1);
      expect(find.text('₱0'), findsOneWidget);
      expect(find.text('TOTAL'), findsOneWidget);
    });

    testWidgets('draws one slice per category that has spending', (
      tester,
    ) async {
      final cats = breakdown([
        entry('a', 1000, cat: 'food'),
        entry('b', 1000, cat: 'bills'),
        entry('c', 1000, cat: 'health'),
      ]);
      await tester.pumpWidget(
        host(DonutChart(categories: cats, centerValue: '₱30')),
      );
      final chart = tester.widget<PieChart>(find.byType(PieChart));
      expect(chart.data.sections.length, 3);
      final total = chart.data.sections.fold<double>(0, (a, s) => a + s.value);
      expect(total, 10000);
    });
  });

  group('SpendSummaryCard', () {
    testWidgets('shows names, engine percents and the center total', (
      tester,
    ) async {
      final cats = breakdown([
        entry('a', 75000, cat: 'food'),
        entry('b', 25000, cat: 'bills'),
      ]);
      await tester.pumpWidget(
        host(
          SpendSummaryCard(
            title: 'Monthly Spending',
            subtitle: 'Distribution',
            badge: 'This Month',
            categories: cats,
            categoryNames: names,
            totalSpent: const Money(100000),
            currency: kPhp,
            centerCaption: 'Total Spent This Month',
          ),
        ),
      );
      expect(find.text('Monthly Spending'), findsOneWidget);
      expect(find.text('This Month'), findsOneWidget);
      expect(find.text('Food & Dining'), findsOneWidget);
      expect(find.text('75%'), findsOneWidget);
      expect(find.text('25%'), findsOneWidget);
      expect(find.text('₱1,000'), findsOneWidget);
      // Seven legend rows, zeros included.
      expect(find.byType(LegendRow), findsNWidgets(7));
    });

    testWidgets('empty state shows seven zero rows', (tester) async {
      await tester.pumpWidget(
        host(
          SpendSummaryCard(
            title: 'Monthly Spending',
            categories: breakdown(const []),
            categoryNames: names,
            totalSpent: Money.zero,
            currency: kPhp,
            centerCaption: 'Total Spent This Month',
          ),
        ),
      );
      expect(find.text('0%'), findsNWidgets(7));
      expect(find.text('₱0'), findsOneWidget);
    });
  });

  group('tiles', () {
    testWidgets('transaction signs and plain amount', (tester) async {
      await tester.pumpWidget(
        host(
          Column(
            children: [
              TransactionTile(
                row: txRow(expense: true),
                title: 'Food',
                subtitle: 'Item',
                currency: kPhp,
                tinted: true,
                showSign: true,
              ),
              TransactionTile(
                row: txRow(expense: false),
                title: 'Income',
                subtitle: 'Item',
                currency: kPhp,
                tinted: true,
                showSign: true,
              ),
              TransactionTile(
                row: txRow(expense: true),
                title: 'Plain',
                subtitle: 'Item',
                currency: kPhp,
              ),
            ],
          ),
        ),
      );
      expect(find.text('-₱650.00'), findsOneWidget);
      expect(find.text('+₱650.00'), findsOneWidget);
      expect(find.text('₱650.00'), findsOneWidget);
    });

    testWidgets('to-pay checkbox reports the new value', (tester) async {
      bool? got;
      await tester.pumpWidget(
        host(
          ToPayTile(
            item: bill(),
            currency: kPhp,
            checked: false,
            onChanged: (v) => got = v,
          ),
        ),
      );
      expect(find.text('Electric bill'), findsOneWidget);
      expect(find.text('Due 20 October, 2026'), findsOneWidget);
      expect(find.text('₱1,200.00'), findsOneWidget);
      await tester.tap(find.byType(Checkbox));
      expect(got, isTrue);
    });

    testWidgets('goal tile shows current of target and caps the bar', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(GoalTile(progress: goalOf(), currency: kPhp)),
      );
      expect(find.text('Laptop'), findsOneWidget);
      expect(find.text('₱250.00 of ₱1,000.00'), findsOneWidget);
      final bar = tester.widget<FractionallySizedBox>(
        find.byType(FractionallySizedBox),
      );
      expect(bar.widthFactor, closeTo(0.25, 1e-9));
    });
  });

  group('layout survives 320 px wide and text scale 1.3', () {
    Widget everything() => Column(
      children: [
        SpendSummaryCard(
          title: 'Monthly Spending and a long title',
          subtitle: 'Distribution',
          badge: 'This Month',
          categories: breakdown([
            entry('a', 1000, cat: 'food'),
            entry('b', 2000, cat: 'bills'),
          ]),
          categoryNames: names,
          totalSpent: const Money(3000),
          currency: kPhp,
          centerCaption: 'Total Spent This Month',
          footer: const LinearProgressBarThick(fillBps: 4000, height: 4),
        ),
        TransactionTile(
          row: txRow(expense: true, minor: 123456789),
          title: 'A very long transaction title here',
          subtitle: 'Item • 21 September, 2026 with extra words',
          currency: kPhp,
          tinted: true,
          showSign: true,
        ),
        ToPayTile(
          item: bill(),
          currency: kPhp,
          checked: false,
          onChanged: (_) {},
        ),
        GoalTile(progress: goalOf(), currency: kPhp),
      ],
    );

    for (final dark in [false, true]) {
      testWidgets(dark ? 'dark theme' : 'light theme', (tester) async {
        setScreen(tester, 320);
        await tester.pumpWidget(
          host(
            everything(),
            textScale: 1.3,
            theme: dark ? AppTheme.dark() : AppTheme.light(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
