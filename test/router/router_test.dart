import 'package:athena/app.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/core/theme/app_theme.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/auth/presentation/splash_screen.dart';
import 'package:athena/shared/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_backend.dart';
import '../helpers/onboarding_steps.dart';

/// Signed in as "me" unless the session starts signed out or launching.
FakeAuthRepository defaultAuth(AppSession initial) => FakeAuthRepository(
  signedIn: initial == AppSession.ready || initial == AppSession.needsOnboarding
      ? const AuthUser(id: 'u-me', email: 'me@test.ph')
      : null,
);

Widget app(
  AppSession initial, {
  FakeAuthRepository? auth,
  FakeHouseholdStore? households,
}) => ProviderScope(
  overrides: fakeBackend(
    auth: auth ?? defaultAuth(initial),
    households: households,
    initial: initial,
  ),
  child: const AthenaApp(),
);

void setScreen(WidgetTester tester, double width, [double height = 844]) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height);
  addTearDown(tester.view.reset);
}

void main() {
  group('redirectFor', () {
    test('launching only allows the splash screen', () {
      expect(redirectFor(AppSession.launching, '/splash'), isNull);
      expect(redirectFor(AppSession.launching, '/home'), '/splash');
      expect(redirectFor(AppSession.launching, '/sign-up'), '/splash');
    });

    test('signed out sends app screens to sign up', () {
      expect(redirectFor(AppSession.signedOut, '/sign-up'), isNull);
      expect(redirectFor(AppSession.signedOut, '/home'), '/sign-up');
      expect(redirectFor(AppSession.signedOut, '/splash'), '/sign-up');
      expect(redirectFor(AppSession.signedOut, '/onboarding'), '/sign-up');
    });

    test('signed out may move between the auth screens', () {
      for (final ok in [
        '/sign-up',
        '/sign-in',
        '/verify-email',
        '/forgot-password',
      ]) {
        expect(redirectFor(AppSession.signedOut, ok), isNull, reason: ok);
        expect(redirectFor(AppSession.ready, ok), '/home', reason: ok);
        expect(
          redirectFor(AppSession.needsOnboarding, ok),
          '/onboarding',
          reason: ok,
        );
      }
    });

    test('needs onboarding only allows onboarding', () {
      expect(redirectFor(AppSession.needsOnboarding, '/onboarding'), isNull);
      expect(redirectFor(AppSession.needsOnboarding, '/home'), '/onboarding');
      expect(
        redirectFor(AppSession.needsOnboarding, '/sign-up'),
        '/onboarding',
      );
    });

    test('ready users reach the app and never the entry screens again', () {
      for (final ok in ['/home', '/wallet', '/statistics', '/profile']) {
        expect(redirectFor(AppSession.ready, ok), isNull, reason: ok);
      }
      for (final gated in ['/', '/splash', '/sign-up', '/onboarding']) {
        expect(redirectFor(AppSession.ready, gated), '/home', reason: gated);
      }
    });
  });

  group('app flow', () {
    testWidgets('splash leads to sign up', (tester) async {
      setScreen(tester, 390);
      await tester.pumpWidget(app(AppSession.launching));
      expect(find.byType(SplashScreen), findsOneWidget);
      await tester.pump(SplashScreen.startLimit);
      await tester.pumpAndSettle();
      expect(find.text('Create an account'), findsOneWidget);
    });

    testWidgets('sign up, onboarding, then the app', (tester) async {
      setScreen(tester, 390);
      final auth = FakeAuthRepository(requireVerification: false);
      await tester.pumpWidget(app(AppSession.signedOut, auth: auth));
      await tester.pumpAndSettle();
      expect(find.text('Create an account'), findsWidgets);

      await tester.enterText(find.byType(TextField).first, 'andrea@test.ph');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'longenough');
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      expect(find.text("Let's Get Started"), findsOneWidget);

      await finishOnboarding(tester);
      expect(find.text('Hello, Andrea!'), findsOneWidget);
      expect(find.byType(FloatingNavPill), findsOneWidget);
    });

    testWidgets('a ready user lands on Home with zeros everywhere', (
      tester,
    ) async {
      setScreen(tester, 390);
      await tester.pumpWidget(app(AppSession.ready));
      await tester.pumpAndSettle();
      expect(find.text('Hello!'), findsOneWidget);
      // Total balance, INCOME and EXPENSES. BALANCE waits for a budget.
      expect(find.text('₱0.00'), findsNWidgets(3));
      expect(find.text('Set Budget'), findsOneWidget);
      expect(find.text('PESO'), findsOneWidget);
      expect(find.text('0%'), findsNothing); // no empty rows
      expect(find.text('Nothing spent yet'), findsOneWidget);
      expect(find.text('Nothing here yet.'), findsOneWidget);
    });

    testWidgets('the nav pill switches between the four tabs', (tester) async {
      setScreen(tester, 390);
      await tester.pumpWidget(app(AppSession.ready));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.account_balance_wallet_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Balance Details'), findsOneWidget);
      expect(find.text('Add To Pay'), findsOneWidget);
      expect(find.text('Add New Goal'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.bar_chart_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Daily Spending'), findsOneWidget);
      expect(find.textContaining("Let's set a budget"), findsOneWidget);

      await tester.tap(find.text('Weekly'));
      await tester.pumpAndSettle();
      expect(find.text('Weekly Spending'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.person_outline));
      await tester.pumpAndSettle();
      expect(find.text('User Info'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.home_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Hello!'), findsOneWidget);
    });

    testWidgets('signing out returns to sign up', (tester) async {
      setScreen(tester, 390);
      await tester.pumpWidget(app(AppSession.ready));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.person_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      // It asks first.
      await tester.tap(find.widgetWithText(TextButton, 'Sign out'));
      await tester.pumpAndSettle();
      expect(find.text('Create an account'), findsOneWidget);
    });

    testWidgets('every tab survives 320 px wide and text scale 1.3', (
      tester,
    ) async {
      setScreen(tester, 320, 700);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(app(AppSession.ready));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      for (final icon in [
        Icons.account_balance_wallet_outlined,
        Icons.bar_chart_rounded,
        Icons.person_outline,
        Icons.home_outlined,
      ]) {
        await tester.tap(find.byIcon(icon));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$icon');
      }
    });
  });

  group('BalanceGlassCard', () {
    Widget host(Widget child) => MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: child),
    );

    testWidgets('shows the engine amount and the currency name', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(const BalanceGlassCard(total: Money(123456), currency: kPhp)),
      );
      expect(find.text('TOTAL BALANCE'), findsOneWidget);
      expect(find.text('₱1,234.56'), findsOneWidget);
      expect(find.text('PESO'), findsOneWidget);
    });

    testWidgets('a negative balance shows in red', (tester) async {
      await tester.pumpWidget(
        host(const BalanceGlassCard(total: Money(-5000), currency: kPhp)),
      );
      final text = tester.widget<Text>(find.text('-₱50.00'));
      expect(text.style!.color, AthenaTokens.light.danger);
    });
  });
}
