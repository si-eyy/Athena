import 'package:athena/core/athena/athena_art.dart';
import 'package:athena/core/athena/athena_copy.dart';
import 'package:athena/core/athena/athena_presentation.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_theme.dart';
import 'package:athena/shared/widgets/widgets.dart';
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

Widget fullScreen(Widget child, {double textScale = 1}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(body: child),
      ),
    ),
  );
}

void setScreen(WidgetTester tester, double width, [double height = 1400]) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height);
  addTearDown(tester.view.reset);
}

AthenaMessageRef ref(
  String key,
  BudgetStatus status, {
  required int pct,
  required int spent,
  required int budget,
  int left = 0,
  int over = 0,
}) => AthenaMessageRef(
  key: key,
  memberId: 'me',
  status: status,
  pctBps: pct,
  spent: Money(spent),
  budget: Money(budget),
  left: Money(left),
  over: Money(over),
);

String render(AthenaMessageRef r, {String period = 'daily'}) =>
    AthenaCopy.render(r, name: 'Charles', currency: kPhp, period: period);

void main() {
  group('athenaFor', () {
    test('maps each status to a mood, art and message key', () {
      expect(athenaFor(BudgetStatus.onTrack).mood, AthenaMood.onTrack);
      expect(athenaFor(BudgetStatus.onTrack).art, AthenaArt.piggyHappy);
      expect(
        athenaFor(BudgetStatus.overspending).mood,
        AthenaMood.overspending,
      );
      expect(athenaFor(BudgetStatus.overspending).art, AthenaArt.stopHand);
      expect(
        athenaFor(BudgetStatus.gettingClose).mood,
        AthenaMood.gettingClose,
      );
      expect(athenaFor(BudgetStatus.noBudget).mood, AthenaMood.guiding);
    });

    test('message keys match the keys the engine produces', () {
      final stats = periodStats(
        data(
          expenses: [entry('e', 88000)],
          budgets: [budget('b', 80000, PeriodType.daily)],
        ),
        PeriodType.daily,
        Scope.mine,
      );
      expect(stats.athena.key, athenaFor(stats.athena.status).messageKey);
      expect(
        render(stats.athena),
        allOf(contains('110%'), contains('₱880'), contains('₱800')),
      );
    });

    test('art files are unique except the two documented fallbacks', () {
      final files = AthenaArt.values.map((a) => a.file).toSet();
      expect(files.length, AthenaArt.values.length - 2);
      expect(AthenaArt.stopHand.file, AthenaArt.alertWarning.file);
      expect(AthenaArt.speechPointing.file, AthenaArt.pointingUi.file);
    });
  });

  group('AthenaCopy', () {
    test('on track copy matches the frame wording', () {
      final r = ref(
        'athena.onTrack',
        BudgetStatus.onTrack,
        pct: 6500,
        spent: 45500,
        budget: 70000,
        left: 24500,
      );
      expect(
        render(r),
        "Great job! You've used 65% of your daily plan. "
        'Still ₱245 left to spend wisely.',
      );
    });

    test('overspending copy matches the frame wording', () {
      final r = ref(
        'athena.overspending',
        BudgetStatus.overspending,
        pct: 11000,
        spent: 88000,
        budget: 80000,
        over: 8000,
      );
      expect(
        render(r),
        "Careful, Charles! You've already spent 110% of your daily budget: "
        "₱880 out of ₱800. Let's slow down to stay on track.",
      );
    });

    test('no template leaves a placeholder behind', () {
      for (final key in AthenaCopy.templates.keys) {
        final text = render(
          ref(
            key,
            BudgetStatus.gettingClose,
            pct: 8000,
            spent: 1,
            budget: 2,
            left: 1,
          ),
          period: 'weekly',
        );
        expect(text, isNotEmpty);
        expect(text.contains('{'), isFalse, reason: key);
      }
    });

    test('tutorial copy fills the name', () {
      expect(
        AthenaCopy.addFirstBalance('Charles'),
        "Hello Charles! Let's add your first balance. Click + to add.",
      );
    });
  });

  group('ProgressSegmentsBar', () {
    testWidgets('has eight segments', (tester) async {
      setScreen(tester, 390);
      await tester.pumpWidget(host(const ProgressSegmentsBar(filled: 3)));
      final segments = find.descendant(
        of: find.byType(ProgressSegmentsBar),
        matching: find.byType(Expanded),
      );
      expect(segments, findsNWidgets(8));
    });

    testWidgets('announces the step', (tester) async {
      final handle = tester.ensureSemantics();
      setScreen(tester, 390);
      await tester.pumpWidget(host(const ProgressSegmentsBar(filled: 3)));
      expect(find.bySemanticsLabel('Step 3 of 8'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('sprite starts at the far left and ends at the far right', (
      tester,
    ) async {
      setScreen(tester, 390);
      await tester.pumpWidget(host(const ProgressSegmentsBar(filled: 0)));
      await tester.pumpAndSettle();
      // 16 px page padding. Bar width is 390 - 32 = 358. Sprite is 32 wide.
      expect(tester.getTopLeft(find.byType(AthenaImage)).dx, 16);

      await tester.pumpWidget(host(const ProgressSegmentsBar(filled: 8)));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(AthenaImage)).dx, 16 + 358 - 32);
    });

    testWidgets('out of range values are clamped', (tester) async {
      setScreen(tester, 390);
      await tester.pumpWidget(host(const ProgressSegmentsBar(filled: 99)));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(AthenaImage)).dx, 16 + 358 - 32);
      await tester.pumpWidget(host(const ProgressSegmentsBar(filled: -4)));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(AthenaImage)).dx, 16);
    });
  });

  group('TutorialOverlay', () {
    const target = Rect.fromLTWH(100, 300, 56, 56);

    testWidgets('shows the message and reports taps', (tester) async {
      setScreen(tester, 390, 800);
      var targetTaps = 0;
      var scrimTaps = 0;
      var skips = 0;
      await tester.pumpWidget(
        fullScreen(
          TutorialOverlay(
            target: target,
            message: AthenaCopy.addFirstBalance('Charles'),
            onSkip: () => skips++,
            onTargetTap: () => targetTaps++,
            onScrimTap: () => scrimTaps++,
          ),
        ),
      );
      expect(
        find.textContaining("Let's add your first balance"),
        findsOneWidget,
      );

      await tester.tapAt(target.center); // inside the spotlight
      expect(targetTaps, 1);
      expect(scrimTaps, 0);

      await tester.tapAt(const Offset(10, 700)); // on the dim area
      expect(scrimTaps, 1);

      await tester.tap(find.text('Skip Tour'));
      expect(skips, 1);
    });

    testWidgets('works without a target', (tester) async {
      setScreen(tester, 390, 800);
      await tester.pumpWidget(
        fullScreen(TutorialOverlay(message: 'Hello', onSkip: () {})),
      );
      expect(find.text('Hello'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('survives 320 px wide and text scale 1.3', (tester) async {
      setScreen(tester, 320, 700);
      for (final r in const [
        Rect.fromLTWH(240, 600, 56, 56), // bottom: bubble goes above
        Rect.fromLTWH(240, 80, 56, 56), // top: bubble goes below
      ]) {
        await tester.pumpWidget(
          fullScreen(
            TutorialOverlay(
              target: r,
              message: AthenaCopy.addPartner,
              onSkip: () {},
            ),
            textScale: 1.3,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('banner and bubble', () {
    testWidgets('banner shows the message for each status', (tester) async {
      setScreen(tester, 390);
      await tester.pumpWidget(
        host(
          Column(
            children: [
              for (final s in BudgetStatus.values)
                AthenaBanner(status: s, message: 'Message for ${s.name}'),
            ],
          ),
        ),
      );
      for (final s in BudgetStatus.values) {
        expect(find.text('Message for ${s.name}'), findsOneWidget);
      }
    });

    testWidgets('banner and bubble survive 320 px and text scale 1.3', (
      tester,
    ) async {
      setScreen(tester, 320);
      const long =
          "Careful, Charles! You've already spent 110% of your daily budget: "
          "₱880 out of ₱800. Let's slow down to stay on track.";
      for (final dark in [false, true]) {
        await tester.pumpWidget(
          host(
            Column(
              children: [
                for (final s in BudgetStatus.values)
                  AthenaBanner(status: s, message: long),
                const AthenaBubble(message: long),
                const AthenaBubble(message: long, tailOnLeft: false),
              ],
            ),
            textScale: 1.3,
            theme: dark ? AppTheme.dark() : AppTheme.light(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('an Athena image does not crash the tree', (tester) async {
      await tester.pumpWidget(
        host(const AthenaImage(art: AthenaArt.wave, width: 50, height: 50)),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
