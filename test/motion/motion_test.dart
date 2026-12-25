import 'dart:ui' show instantiateImageCodec;

import 'package:athena/core/router/session.dart';
import 'package:athena/core/theme/app_theme.dart';
import 'package:athena/app.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/auth/presentation/splash_screen.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/app_shell.dart';
import 'package:athena/shared/widgets/floating_nav_pill.dart';
import 'package:athena/shared/widgets/tab_transition.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_backend.dart';

Widget _tabs(int index, {bool reduced = false}) => MaterialApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: TabTransition(
        index: index,
        children: [
          for (var i = 0; i < 3; i++)
            ListView(
              key: PageStorageKey(i),
              children: [
                for (var j = 0; j < 60; j++)
                  SizedBox(height: 40, child: Text('tab $i row $j')),
              ],
            ),
        ],
      ),
    ),
  ),
);

void main() {
  group('tabs', () {
    double seen(WidgetTester tester, String text) => tester
        .widget<Opacity>(
          find
              .ancestor(of: find.text(text), matching: find.byType(Opacity))
              .first,
        )
        .opacity;

    testWidgets('fade out, and pop in to their full size', (tester) async {
      await tester.pumpWidget(_tabs(0));
      expect(find.text('tab 1 row 0'), findsNothing);
      final full = tester.getSize(find.byType(TabTransition)).width;

      await tester.pumpWidget(_tabs(1));
      await tester.pump(const Duration(milliseconds: 70));
      expect(seen(tester, 'tab 0 row 0'), inExclusiveRange(0, 0.5));
      expect(seen(tester, 'tab 1 row 0'), inExclusiveRange(0, 0.5));
      final page = find.ancestor(
        of: find.text('tab 1 row 0'),
        matching: find.byType(ListView),
      );
      expect(tester.getRect(page).width, lessThan(full));
      expect(tester.getRect(page).center.dx, moreOrLessEquals(full / 2));

      // The old page has gone before the new one has settled.
      await tester.pump(const Duration(milliseconds: 70));
      expect(find.text('tab 0 row 0'), findsNothing);
      await tester.pumpAndSettle();
      expect(tester.getRect(page).width, full);
      expect(seen(tester, 'tab 1 row 0'), 1);
    });

    testWidgets('keep their scroll position', (tester) async {
      await tester.pumpWidget(_tabs(0));
      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(find.text('tab 0 row 0'), findsNothing);
      await tester.pumpWidget(_tabs(2));
      await tester.pumpAndSettle();
      await tester.pumpWidget(_tabs(0));
      await tester.pumpAndSettle();
      expect(find.text('tab 0 row 0'), findsNothing);
      expect(find.text('tab 0 row 12'), findsOneWidget);
    });

    testWidgets('switch at once with "reduce motion" on', (tester) async {
      await tester.pumpWidget(_tabs(0, reduced: true));
      await tester.pumpWidget(_tabs(1, reduced: true));
      await tester.pump();
      expect(tester.getTopLeft(find.text('tab 1 row 0')).dx, 0);
      expect(find.text('tab 0 row 0'), findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  testWidgets('the bottom bar never overflows while its labels trade places', (
    tester,
  ) async {
    for (final (width, scale) in [(390.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
      Widget bar(int i) => MaterialApp(
        theme: AppTheme.light(),
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Center(
            child: SizedBox(
              width: width - 90,
              child: FloatingNavPill(
                items: AppShell.items,
                selectedIndex: i,
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpWidget(bar(0));
      for (final next in [2, 3, 1, 0]) {
        await tester.pumpWidget(bar(next));
        for (var ms = 0; ms < 360; ms += 40) {
          await tester.pump(const Duration(milliseconds: 40));
          expect(tester.takeException(), isNull, reason: '$width x$scale');
        }
      }
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.navHome), findsOneWidget);
      expect(find.text(AppStrings.navStatistics), findsNothing);
    }
  });

  group('opening', () {
    Future<void> open(WidgetTester tester, {bool signedIn = false}) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: fakeBackend(
            auth: FakeAuthRepository(
              signedIn: signedIn
                  ? const AuthUser(id: 'u1', email: 'a@test.ph')
                  : null,
            ),
            profiles: FakeProfileRepository()..onboarded.add('u1'),
            initial: AppSession.launching,
          ),
          child: const AthenaApp(),
        ),
      );
    }

    final art = find.descendant(
      of: find.byType(SplashScreen),
      matching: find.byType(RawImage),
    );

    // On a 390 x 844 phone.
    const side = 390 * SplashScreen.artShare;
    const left = (390 - side) / 2;
    final bottom = rectMoreOrLessEquals(
      const Rect.fromLTWH(left, 844 - side, side, side),
    );
    final middle = rectMoreOrLessEquals(
      const Rect.fromLTWH(left, (844 - side) / 2, side, side),
    );

    /// Lets the art play until [count] pictures have shown.
    Future<void> play(WidgetTester tester, int count) async {
      Object? last;
      for (var shown = 0, i = 0; shown < count; i++) {
        expect(i, lessThan(5000), reason: 'the art stopped at $shown');
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 1)),
        );
        await tester.pump(const Duration(milliseconds: 14));
        final image = tester.widget<RawImage>(art).image;
        if (image != null && !identical(image, last)) shown++;
        last = image;
      }
    }

    testWidgets('the screen knows the art: its length and where the logo '
        'starts', (tester) async {
      await tester.runAsync(() async {
        final data = await rootBundle.load(SplashScreen.art);
        final codec = await instantiateImageCodec(data.buffer.asUint8List());
        expect(codec.frameCount, SplashScreen.lastFrame + 1);
        expect(codec.repetitionCount, 0, reason: 'plays once');
        const refresh = 1000 / 60;
        var saved = 0;
        var shown = 0.0;
        for (var i = 0; i < codec.frameCount; i++) {
          // Frame 32 of the video, where the ribbon starts.
          if (i == SplashScreen.logoFrame) expect(saved, 32 * 28);
          final frame = await codec.getNextFrame();
          final ms = frame.duration.inMilliseconds;
          saved += ms;
          shown += (ms / refresh).ceil() * refresh;
          frame.image.dispose();
        }
        // On a 60 Hz phone, with the logo's last moment.
        expect(shown + SplashScreen.endHold.inMilliseconds, closeTo(5000, 40));
        codec.dispose();
      });
    });

    testWidgets('Athena rises from the bottom of the screen, then the logo is '
        'drawn in the middle', (tester) async {
      await open(tester);
      await play(tester, SplashScreen.logoFrame);
      expect(tester.getRect(art), bottom);
      await play(tester, 2);
      expect(tester.getRect(art), middle);

      // A second opening starts from the beginning again.
      await tester.pumpWidget(const SizedBox());
      await open(tester);
      await play(tester, 1);
      expect(tester.getRect(art).bottom, moreOrLessEquals(844));
      await tester.tap(find.byType(SplashScreen));
      await tester.pumpAndSettle();
    });

    testWidgets('a tap skips to sign up', (tester) async {
      await open(tester);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.bySemanticsLabel(AppStrings.appLogo), findsOneWidget);
      await tester.tap(find.byType(SplashScreen));
      await tester.pumpAndSettle();
      expect(find.byType(SplashScreen), findsNothing);
      expect(find.text(AppStrings.createAccount), findsOneWidget);
    });

    testWidgets('art that never loads does not hold up the app', (
      tester,
    ) async {
      await open(tester, signedIn: true);
      await tester.pump(SplashScreen.startLimit);
      await tester.pumpAndSettle();
      expect(find.byType(AppShell), findsOneWidget);
    });

    testWidgets('with "reduce motion" on, the finished picture shows for a '
        'moment', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await open(tester);
      await play(tester, 1);
      expect(tester.getRect(art), middle);
      await tester.pump(SplashScreen.stillTime);
      await tester.pumpAndSettle();
      expect(find.byType(SplashScreen), findsNothing);
    });
  });
}
