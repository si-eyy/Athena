import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_theme.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/shared/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
  tester.view.physicalSize = Size(width, 900);
  addTearDown(tester.view.reset);
}

void main() {
  group('themes', () {
    test('light and dark both carry the Athena tokens', () {
      expect(AppTheme.light().extension<AthenaTokens>(), isNotNull);
      expect(AppTheme.dark().extension<AthenaTokens>(), isNotNull);
    });

    test('status colors are distinct', () {
      const t = AthenaTokens.light;
      final colors = {for (final s in BudgetStatus.values) t.statusColor(s)};
      expect(colors.length, BudgetStatus.values.length);
    });
  });

  group('interaction', () {
    testWidgets('SegmentedTabs reports the tapped index', (tester) async {
      int? picked;
      await tester.pumpWidget(
        host(
          SegmentedTabs(
            labels: const ['Daily', 'Weekly', 'Monthly'],
            selectedIndex: 0,
            onChanged: (i) => picked = i,
          ),
        ),
      );
      await tester.tap(find.text('Weekly'));
      expect(picked, 1);
    });

    testWidgets('AmountKeypad reports keys', (tester) async {
      final keys = <String>[];
      await tester.pumpWidget(host(AmountKeypad(onKey: keys.add)));
      await tester.tap(find.text('7'));
      await tester.tap(find.text(kKeypadDot));
      await tester.tap(find.text(kKeypadClear));
      expect(keys, ['7', '.', 'AC']);
    });

    testWidgets('keypad plus engine reducer builds an amount', (tester) async {
      var state = const KeypadState();
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => AmountKeypad(
              onKey: (k) =>
                  setState(() => state = keypadReduce(state, k, kPhp)),
            ),
          ),
        ),
      );
      for (final k in ['1', '2', '.', '5']) {
        await tester.tap(find.text(k));
      }
      expect(state.amount(kPhp), const Money(1250));
    });

    testWidgets('PrimaryGradientButton ignores taps when disabled', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        host(
          Column(
            children: [
              PrimaryGradientButton(label: 'On', onPressed: () => taps++),
              const PrimaryGradientButton(label: 'Off', onPressed: null),
            ],
          ),
        ),
      );
      await tester.tap(find.text('On'));
      await tester.tap(find.text('Off'), warnIfMissed: false);
      expect(taps, 1);
    });

    testWidgets('loading button shows a spinner and ignores taps', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        host(
          PrimaryGradientButton(
            label: 'Next',
            onPressed: () => taps++,
            loading: true,
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(PrimaryGradientButton));
      expect(taps, 0);
    });
  });

  group('display', () {
    testWidgets('StatusChip shows the status text', (tester) async {
      await tester.pumpWidget(
        host(
          Column(
            children: [
              for (final s in BudgetStatus.values) StatusChip(status: s),
            ],
          ),
        ),
      );
      expect(find.text('No budget'), findsOneWidget);
      expect(find.text('On track'), findsOneWidget);
      expect(find.text('Getting close'), findsOneWidget);
      expect(find.text('Overspending'), findsOneWidget);
    });

    testWidgets('progress bar width follows basis points and is capped', (
      tester,
    ) async {
      double factor() => tester
          .widget<FractionallySizedBox>(find.byType(FractionallySizedBox))
          .widthFactor!;

      await tester.pumpWidget(
        host(const LinearProgressBarThick(fillBps: 6500)),
      );
      expect(factor(), closeTo(0.65, 1e-9));

      await tester.pumpWidget(
        host(const LinearProgressBarThick(fillBps: 12000)),
      );
      expect(factor(), 1.0);

      await tester.pumpWidget(host(const LinearProgressBarThick(fillBps: -5)));
      expect(factor(), 0.0);
    });

    testWidgets('dark theme renders components', (tester) async {
      await tester.pumpWidget(
        host(
          const Column(
            children: [
              AppCard(child: Text('Card')),
              StatusChip(status: BudgetStatus.overspending),
            ],
          ),
          theme: AppTheme.dark(),
        ),
      );
      expect(find.text('Card'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('layout survives 320 px wide and text scale 1.3', () {
    Widget everything() {
      return Column(
        children: [
          const GradientHeader(
            title: 'Balance Details and a very long title',
            trailing: Icon(Icons.group),
          ),
          const GlassCard(child: Text('TOTAL BALANCE')),
          const AppCard(child: Text('Monthly Spending')),
          PrimaryGradientButton(label: "Let's Get Started", onPressed: () {}),
          OutlineButton(label: 'Skip Tour', onPressed: () {}),
          BlackButton(label: 'Continue', onPressed: () {}),
          SocialButton(
            label: 'Continue with Google',
            icon: const Icon(Icons.g_mobiledata_rounded),
            onPressed: () {},
          ),
          const AppTextField(label: 'Email', hint: 'email@domain.com'),
          AppDropdown<String>(
            label: 'Category',
            hint: 'Please select a category',
            onChanged: (_) {},
            items: const [
              DropdownMenuItem(value: 'a', child: Text('Food & Dining')),
            ],
          ),
          SegmentedTabs(
            labels: const ['Daily', 'Weekly', 'Monthly'],
            selectedIndex: 1,
            onChanged: (_) {},
          ),
          SheetTabs(
            labels: const ['Expenses', 'Income'],
            selectedIndex: 0,
            onChanged: (_) {},
          ),
          const StatusChip(status: BudgetStatus.gettingClose, expand: true),
          const LinearProgressBarThick(fillBps: 7000),
          const LegendRow(
            color: Colors.orange,
            label: 'Bills & Utilities and more',
            percentText: '30%',
          ),
          AmountKeypad(onKey: (_) {}),
          FloatingNavPill(
            selectedIndex: 2,
            onChanged: (_) {},
            items: const [
              NavPillItem(icon: Icons.home_outlined, label: 'Home'),
              NavPillItem(
                icon: Icons.account_balance_wallet_outlined,
                label: 'Wallet',
              ),
              NavPillItem(icon: Icons.bar_chart_rounded, label: 'Statistics'),
              NavPillItem(icon: Icons.person_outline, label: 'Profile'),
            ],
          ),
        ],
      );
    }

    for (final theme in ['light', 'dark']) {
      testWidgets('$theme theme', (tester) async {
        setScreen(tester, 320);
        await tester.pumpWidget(
          host(
            everything(),
            textScale: 1.3,
            theme: theme == 'light' ? AppTheme.light() : AppTheme.dark(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
