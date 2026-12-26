import 'package:athena/app.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/assistant/presentation/athena_chat_screen.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/tour/application/tour_controller.dart';
import 'package:athena/features/tour/application/tour_stops.dart';
import 'package:athena/features/tour/presentation/tour_guide.dart';
import 'package:athena/features/wallet/presentation/money_sheets.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_image.dart';
import 'package:athena/shared/widgets/tour_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_fonts.dart';
import '../helpers/fake_backend.dart';
import '../helpers/onboarding_steps.dart';

const _me = AuthUser(id: 'u1', email: 'andrea@test.ph');

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  AppSession initial = AppSession.ready,
  bool partner = false,
  Size size = const Size(390, 844),
  double textScale = 1,
  bool reduceMotion = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = size.height > 600
      ? const FakeViewPadding(top: 47, bottom: 34)
      : const FakeViewPadding(top: 20);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  if (reduceMotion) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
  }
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final households = FakeHouseholdStore();
  if (partner) {
    households.addMember(households.create('u1', 'Home'), 'u2');
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: fakeBackend(
        auth: FakeAuthRepository(signedIn: _me),
        profiles: initial == AppSession.ready
            ? (FakeProfileRepository()
                ..onboarded.add('u1')
                ..names['u1'] = 'Andrea')
            : FakeProfileRepository(),
        households: households,
        initial: initial,
      ),
      child: const AthenaApp(),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(AthenaApp)));
}

Future<void> _start(WidgetTester tester, ProviderContainer app) async {
  app.read(tourProvider.notifier).start();
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).hitTestable().last);
  await tester.pumpAndSettle();
}

/// Goes on with the bubble's own button: Next, or Later on a button stop.
Future<void> _next(WidgetTester tester) async {
  final next = find.descendant(
    of: find.byType(TourGuide),
    matching: find.text(AppStrings.next),
  );
  await _tap(
    tester,
    next.evaluate().isEmpty ? AppStrings.tourLater : AppStrings.next,
  );
}

Future<void> _goTo(
  WidgetTester tester,
  ProviderContainer app,
  TourSpot spot,
) async {
  while (app.read(tourProvider)!.stop.spot != spot) {
    await _next(tester);
  }
}

TourGuide _guide(WidgetTester tester) => tester.widget(find.byType(TourGuide));

void main() {
  setUpAll(loadAppFonts);

  group('starting', () {
    testWidgets('begins by itself when onboarding is done, and once', (
      tester,
    ) async {
      final app = await _pump(tester, initial: AppSession.needsOnboarding);
      expect(find.byType(TourGuide), findsNothing);
      await finishOnboarding(tester);
      expect(
        find.text("Hello Andrea! Let's add your first balance. Tap + to add."),
        findsOneWidget,
      );
      expect(find.text('1 of 19'), findsOneWidget);

      await _tap(tester, AppStrings.skipTour);
      expect(app.read(tourProvider), isNull);
      expect(find.byType(TourGuide), findsNothing);
      expect(find.text(AppStrings.tourSkipped), findsOneWidget);
    });

    testWidgets('does not bother someone who already uses the app', (
      tester,
    ) async {
      final app = await _pump(tester);
      expect(app.read(tourProvider), isNull);
      expect(find.byType(TourGuide), findsNothing);
    });

    testWidgets('can be taken again from Profile', (tester) async {
      await _pump(tester);
      await tester.tap(find.byIcon(Icons.person_outline));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(AppStrings.takeTour));
      await tester.pumpAndSettle();
      await _tap(tester, AppStrings.takeTour);
      expect(find.text('1 of 19'), findsOneWidget);
      expect(find.text('Hello, Andrea!').hitTestable(), findsNothing);
    });

    testWidgets('ending it at once leaves nothing over the app', (
      tester,
    ) async {
      final app = await _pump(tester);
      app.read(tourProvider.notifier)
        ..start()
        ..end();
      await tester.pumpAndSettle();
      expect(find.byType(TourGuide), findsNothing);
      app.read(tourProvider.notifier).start();
      await tester.pump();
      app.read(tourProvider.notifier).end();
      await tester.pumpAndSettle();
      expect(find.byType(TourGuide), findsNothing);
      expect(find.text('Hello, Andrea!').hitTestable(), findsOneWidget);
    });

    testWidgets('ends when the session does', (tester) async {
      final app = await _pump(tester);
      await _start(tester, app);
      await app.read(sessionProvider.notifier).signOut();
      await tester.pumpAndSettle();
      expect(app.read(tourProvider), isNull);
      expect(find.byType(TourGuide), findsNothing);
    });
  });

  group('the way through', () {
    testWidgets('visits every feature in order, each one sharp and in view', (
      tester,
    ) async {
      final app = await _pump(tester);
      await _start(tester, app);
      final seen = <TourSpot?>[];
      final parts = <String>{};
      while (!app.read(tourProvider)!.isLast) {
        final stop = app.read(tourProvider)!.stop;
        final guide = _guide(tester);
        seen.add(stop.spot);
        parts.add(guide.part!);
        expect(guide.step, '${seen.length} of 19');
        expect(guide.ready, isTrue);
        if (stop.spot != null) {
          final sharp = guide.target!.rect;
          expect(sharp.top, greaterThanOrEqualTo(47), reason: '${stop.spot}');
          expect(sharp.bottom, lessThanOrEqualTo(844), reason: '${stop.spot}');
          expect(
            sharp.contains(TourMark.find(stop.spot!)!.rect.center),
            isTrue,
            reason: '${stop.spot}',
          );
        }
        await _next(tester);
      }
      expect(seen.whereType<TourSpot>().toSet(), TourSpot.values.toSet());
      expect(parts, {for (final p in TourPart.values) p.label});

      expect(find.textContaining("That's everything, Andrea!"), findsOneWidget);
      expect(find.text(AppStrings.skipTour), findsNothing);
      await _tap(tester, AppStrings.startBudgeting);
      expect(find.byType(TourGuide), findsNothing);
      expect(find.text('Hello, Andrea!').hitTestable(), findsOneWidget);
    });

    testWidgets('a tap anywhere goes on, except when a button is asked for', (
      tester,
    ) async {
      final app = await _pump(tester);
      await _start(tester, app);
      await tester.tapAt(const Offset(195, 700));
      await tester.pumpAndSettle();
      expect(app.read(tourProvider)!.index, 0);

      await _next(tester);
      await tester.tapAt(const Offset(195, 700));
      await tester.pumpAndSettle();
      expect(app.read(tourProvider)!.stop.spot, TourSpot.figures);
    });

    testWidgets('what is blurred cannot be tapped', (tester) async {
      final app = await _pump(tester);
      await _start(tester, app);
      await _next(tester);
      // The Wallet tab, under the blur: only goes to the next stop.
      await tester.tapAt(tester.getCenter(find.byIcon(Icons.person_outline)));
      await tester.pumpAndSettle();
      expect(app.read(tourProvider)!.stop.tab, 0);
    });

    testWidgets('goes back with the arrow and with the phone', (tester) async {
      final app = await _pump(tester);
      await _start(tester, app);
      expect(find.bySemanticsLabel(AppStrings.tourBack), findsNothing);
      await _next(tester);
      await _next(tester);
      await tester.tap(find.bySemanticsLabel(AppStrings.tourBack));
      await tester.pumpAndSettle();
      expect(app.read(tourProvider)!.stop.spot, TourSpot.balance);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(app.read(tourProvider)!.stop.spot, TourSpot.add);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(app.read(tourProvider), isNull);
    });
  });

  group('the real buttons', () {
    Future<void> key(WidgetTester tester, String digits) async {
      for (final d in digits.split('')) {
        await tester.tap(
          find.descendant(of: find.byType(SheetKeypad), matching: find.text(d)),
        );
        await tester.pump();
      }
    }

    testWidgets('+ opens the real sheet, and Athena sees what was added', (
      tester,
    ) async {
      final app = await _pump(tester);
      await _start(tester, app);
      await tester.tapAt(_guide(tester).target!.rect.center);
      await tester.pumpAndSettle();
      expect(find.byType(AddEntrySheet), findsOneWidget);
      expect(_guide(tester).ready, isFalse);

      await _tap(tester, AppStrings.incomeTab);
      await key(tester, '900');
      await _tap(tester, AppStrings.categoryHint);
      await _tap(tester, 'Salary');
      await _tap(tester, AppStrings.addIncomeBudgetButton);
      expect(find.byType(AddEntrySheet), findsNothing);
      expect(app.read(tourProvider)!.stop.spot, TourSpot.balance);
      expect(find.textContaining("Nice, it's saved!"), findsOneWidget);
    });

    testWidgets('closing the sheet with nothing added goes on too', (
      tester,
    ) async {
      final app = await _pump(tester);
      await _start(tester, app);
      await tester.tapAt(_guide(tester).target!.rect.center);
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(AddEntrySheet))).pop();
      await tester.pumpAndSettle();
      expect(app.read(tourProvider)!.stop.spot, TourSpot.balance);
      expect(find.textContaining("Nice, it's saved!"), findsNothing);
      expect(_guide(tester).ready, isTrue);
    });

    testWidgets('Profile, then + for the partner, as in the design', (
      tester,
    ) async {
      final app = await _pump(tester);
      await _start(tester, app);
      await _goTo(tester, app, TourSpot.profileTab);
      expect(
        find.text(
          "Nice! Now, let's add your financial buddy. Tap Profile to add your "
          'partner.',
        ),
        findsOneWidget,
      );
      await tester.tapAt(_guide(tester).target!.rect.center);
      await tester.pumpAndSettle();
      expect(
        find.text("Let's add your financial buddy. Tap + to add a partner."),
        findsOneWidget,
      );
      await tester.tapAt(_guide(tester).target!.rect.center);
      await tester.pumpAndSettle();
      expect(find.text('YOUR INVITATION CODE'), findsOneWidget);
      Navigator.of(tester.element(find.text('YOUR INVITATION CODE'))).pop();
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.tourExampleCode), findsOneWidget);
      await _next(tester);
      expect(find.text(AppStrings.ourSpending), findsOneWidget);
    });

    testWidgets('the last one opens the chat, and coming back ends the tour', (
      tester,
    ) async {
      final app = await _pump(tester);
      await _start(tester, app);
      await _goTo(tester, app, TourSpot.athenaAi);
      await tester.tapAt(_guide(tester).target!.rect.center);
      await tester.pumpAndSettle();
      expect(find.byType(AthenaChatScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AthenaChatScreen), findsNothing);
      expect(app.read(tourProvider)!.isLast, isTrue);
    });
  });

  testWidgets('with a partner it is one shorter and says so', (tester) async {
    final app = await _pump(tester, partner: true);
    await _start(tester, app);
    expect(find.text('1 of 18'), findsOneWidget);
    await _goTo(tester, app, TourSpot.partner);
    expect(find.textContaining("Here's your financial buddy"), findsOneWidget);
    await _next(tester);
    expect(find.text(AppStrings.tourExampleCode), findsNothing);
    expect(find.textContaining('Tick Share with partner'), findsOneWidget);
    expect(find.text('15 of 18'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(AppStrings.tourBack));
    await tester.pumpAndSettle();
    expect(app.read(tourProvider)!.stop.spot, TourSpot.partner);
  });

  testWidgets('with Reduce Motion each stop is simply there', (tester) async {
    final app = await _pump(tester, reduceMotion: true);
    app.read(tourProvider.notifier).start();
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(_guide(tester).ready, isTrue);
    expect(_guide(tester).blur, 1);
    while (!app.read(tourProvider)!.isLast) {
      await _next(tester);
    }
    expect(tester.takeException(), isNull);
  });

  group('fits', () {
    for (final (name, size, scale) in [
      ('an iPhone 12', const Size(390, 844), 1.0),
      ('larger text', const Size(390, 844), 1.35),
      ('text at 200%', const Size(390, 844), 2.0),
      ('a small phone with larger text', const Size(320, 568), 1.35),
    ]) {
      testWidgets(name, (tester) async {
        final semantics = tester.ensureSemantics();
        final app = await _pump(tester, size: size, textScale: scale);
        await _start(tester, app);
        final screen = Offset.zero & size;
        while (true) {
          final tour = app.read(tourProvider)!;
          final why = 'stop ${tour.index + 1}';
          expect(tester.takeException(), isNull, reason: why);
          await expectLater(
            tester,
            meetsGuideline(iOSTapTargetGuideline),
            reason: why,
          );
          await expectLater(
            tester,
            meetsGuideline(labeledTapTargetGuideline),
            reason: why,
          );
          final button = find.descendant(
            of: find.byType(TourGuide),
            matching: find.text(_guide(tester).nextLabel),
          );
          expect(button.hitTestable(), findsOneWidget, reason: why);
          final words = tester.getRect(
            find.descendant(
              of: find.byType(TourGuide),
              matching: find.text(_guide(tester).message),
            ),
          );
          expect(screen.contains(words.topLeft), isTrue, reason: why);
          expect(screen.contains(words.bottomRight), isTrue, reason: why);
          // Athena never covers the part she is talking about.
          final sharp = _guide(tester).target?.rect;
          if (sharp != null) {
            final bubble = tester.getRect(button).expandToInclude(words);
            expect(
              bubble.deflate(1).overlaps(sharp.deflate(5)),
              isFalse,
              reason: why,
            );
            expect(
              tester
                  .getRect(
                    find.descendant(
                      of: find.byType(TourGuide),
                      matching: find.byType(AthenaImage),
                    ),
                  )
                  .deflate(6)
                  .overlaps(sharp.deflate(5)),
              isFalse,
              reason: why,
            );
          }
          if (tour.isLast) break;
          await _next(tester);
        }
        semantics.dispose();
      });
    }
  });
}
