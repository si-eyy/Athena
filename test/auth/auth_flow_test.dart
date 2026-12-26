import 'package:athena/app.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/auth/data/supabase_auth_repository.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/auth/presentation/splash_screen.dart';
import 'package:athena/features/auth/domain/auth_validation.dart';
import 'package:athena/features/auth/presentation/widgets/auth_layout.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_backend.dart';
import '../helpers/onboarding_steps.dart';

const email = 'andrea@test.ph';
const password = 'longenough';

Future<void> pumpApp(
  WidgetTester tester,
  FakeAuthRepository auth, {
  FakeProfileRepository? profiles,
  AppSession initial = AppSession.signedOut,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: fakeBackend(auth: auth, profiles: profiles, initial: initial),
      child: const AthenaApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Finder field(String hint) => find.widgetWithText(TextField, hint);

void main() {
  group('AuthValidation', () {
    test('emails', () {
      expect(AuthValidation.isValidEmail(' andrea@test.ph '), isTrue);
      expect(AuthValidation.isValidEmail('andrea@test'), isFalse);
      expect(AuthValidation.isValidEmail('andrea test@x.ph'), isFalse);
      expect(AuthValidation.normalizeEmail(' Andrea@Test.PH '), email);
    });

    test('passwords need 8 characters', () {
      expect(AuthValidation.isValidPassword('1234567'), isFalse);
      expect(AuthValidation.isValidPassword('12345678'), isTrue);
    });

    test('codes are 6 to 10 digits, spaces ignored', () {
      expect(AuthValidation.isValidCode('123 456'), isTrue);
      expect(AuthValidation.isValidCode('12345'), isFalse);
      expect(AuthValidation.isValidCode('12345a'), isFalse);
      expect(AuthValidation.isValidCode('12345678'), isTrue);
    });
  });

  testWidgets('only ways in that work are shown', (tester) async {
    await pumpApp(tester, FakeAuthRepository());
    expect(find.byType(AuthButton), findsOneWidget);
    expect(find.text(AppStrings.continueWithGoogle), findsNothing);
    expect(find.text(AppStrings.continueWithApple), findsNothing);
    expect(find.byType(TermsNote), findsNothing);
  });

  test('Supabase error codes map to friendly kinds', () {
    const k = SupabaseAuthRepository.kindFor;
    expect(k('invalid_credentials'), AuthFailureKind.invalidCredentials);
    expect(k('email_not_confirmed'), AuthFailureKind.emailNotConfirmed);
    expect(k('user_already_exists'), AuthFailureKind.emailTaken);
    expect(k('weak_password'), AuthFailureKind.weakPassword);
    expect(k('otp_expired'), AuthFailureKind.invalidCode);
    expect(k('over_email_send_rate_limit'), AuthFailureKind.rateLimited);
    expect(k(null, '429'), AuthFailureKind.rateLimited);
    expect(k('something_new'), AuthFailureKind.unknown);
  });

  test('only a missing answer counts as a connection problem', () {
    const r = SupabaseAuthRepository.retryableKind;
    expect(
      r(null, 'ClientException: Failed to fetch'),
      AuthFailureKind.network,
    );
    expect(
      r(
        '500',
        '{"code":"unexpected_failure","msg":"Error sending recovery email"}',
      ),
      AuthFailureKind.emailNotSent,
    );
    expect(
      r('500', '{"msg":"Error sending confirmation email"}'),
      AuthFailureKind.emailNotSent,
    );
    expect(r('503', 'upstream unavailable'), AuthFailureKind.server);
  });

  group('sign up', () {
    testWidgets('a bad email is caught before any request', (tester) async {
      final auth = FakeAuthRepository();
      await pumpApp(tester, auth);
      await tester.enterText(field('email@domain.com'), 'not-an-email');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(find.text('Create account'), findsNothing);
    });

    testWidgets('short passwords are refused', (tester) async {
      final auth = FakeAuthRepository();
      await pumpApp(tester, auth);
      await tester.enterText(field('email@domain.com'), email);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Password'), 'short');
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      expect(find.text('Use at least 8 characters.'), findsWidgets);
      expect(auth.accounts, isEmpty);
    });

    testWidgets('with email confirmation: code, then onboarding', (
      tester,
    ) async {
      final auth = FakeAuthRepository();
      await pumpApp(tester, auth);
      await tester.enterText(field('email@domain.com'), email);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Password'), password);
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      expect(find.text('Check your email'), findsOneWidget);
      expect(find.textContaining(email), findsOneWidget);
      expect(auth.sentEmails, ['signup:$email']);

      await tester.enterText(field('Code from the email'), '000000');
      await tester.tap(find.text('Verify'));
      await tester.pumpAndSettle();
      expect(
        find.text('That code is wrong or has expired. Ask for a new one.'),
        findsOneWidget,
      );

      await tester.enterText(field('Code from the email'), '123456');
      await tester.tap(find.text('Verify'));
      await tester.pumpAndSettle();
      expect(find.text("Let's Get Started"), findsOneWidget);
    });

    testWidgets('resend waits 60 seconds', (tester) async {
      final auth = FakeAuthRepository();
      await pumpApp(tester, auth);
      await tester.enterText(field('email@domain.com'), email);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Password'), password);
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      expect(find.text('Resend code in 60s'), findsOneWidget);
      await tester.pump(const Duration(seconds: 61));
      await tester.tap(find.text('Resend code'));
      await tester.pumpAndSettle();
      expect(find.text('A new code is on its way.'), findsOneWidget);
      expect(auth.sentEmails, ['signup:$email', 'signup:$email']);
    });

    testWidgets('an email that already has an account says so', (tester) async {
      final auth = FakeAuthRepository(requireVerification: false)
        ..addAccount(email, password);
      await pumpApp(tester, auth);
      await tester.enterText(field('email@domain.com'), email);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Password'), password);
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      expect(
        find.text('This email already has an account. Log in instead.'),
        findsOneWidget,
      );
    });
  });

  group('log in', () {
    Future<void> openLogIn(WidgetTester tester) async {
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
    }

    testWidgets('wrong password shows an error and stays put', (tester) async {
      final auth = FakeAuthRepository()..addAccount(email, password);
      await pumpApp(tester, auth);
      await openLogIn(tester);
      await tester.enterText(field('email@domain.com'), email);
      await tester.enterText(field('Password'), 'wrongpass');
      await tester.tap(find.text('Log in').last);
      await tester.pumpAndSettle();
      expect(find.text('Wrong email or password.'), findsOneWidget);
      expect(auth.currentUser, isNull);
    });

    testWidgets('an onboarded user goes straight to Home', (tester) async {
      final auth = FakeAuthRepository()..addAccount(email, password);
      final profiles = FakeProfileRepository()
        ..onboarded.add(auth.accounts[email]!.id);
      await pumpApp(tester, auth, profiles: profiles);
      await openLogIn(tester);
      await tester.enterText(field('email@domain.com'), email);
      await tester.enterText(field('Password'), password);
      await tester.tap(find.text('Log in').last);
      await tester.pumpAndSettle();
      expect(find.text('Hello!'), findsOneWidget);
    });

    testWidgets('an unconfirmed account is sent to verify with a new code', (
      tester,
    ) async {
      final auth = FakeAuthRepository()
        ..addAccount(email, password, confirmed: false);
      await pumpApp(tester, auth);
      await openLogIn(tester);
      await tester.enterText(field('email@domain.com'), email);
      await tester.enterText(field('Password'), password);
      await tester.tap(find.text('Log in').last);
      await tester.pumpAndSettle();
      expect(find.text('Check your email'), findsOneWidget);
      expect(auth.sentEmails, ['signup:$email']);
    });

    testWidgets('forgot password: code and new password sign you in', (
      tester,
    ) async {
      final auth = FakeAuthRepository()..addAccount(email, 'oldpassword');
      await pumpApp(tester, auth);
      await openLogIn(tester);
      await tester.enterText(field('email@domain.com'), email);
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      expect(find.text('Reset your password'), findsOneWidget);

      await tester.tap(find.text('Send code'));
      await tester.pumpAndSettle();
      expect(auth.sentEmails, ['reset:$email']);

      await tester.enterText(field('Code from the email'), '123456');
      await tester.enterText(field('New password'), 'brandnewpass');
      await tester.tap(find.text('Set new password'));
      await tester.pumpAndSettle();
      expect(auth.accounts[email]!.password, 'brandnewpass');
      expect(find.text("Let's Get Started"), findsOneWidget);
    });

    testWidgets('no connection shows a friendly message', (tester) async {
      final auth = FakeAuthRepository()..addAccount(email, password);
      await pumpApp(tester, auth);
      await openLogIn(tester);
      auth.failNext = AuthFailureKind.network;
      await tester.enterText(field('email@domain.com'), email);
      await tester.enterText(field('Password'), password);
      await tester.tap(find.text('Log in').last);
      await tester.pumpAndSettle();
      expect(
        find.text("Can't reach the server. Check your connection."),
        findsOneWidget,
      );
    });
  });

  group('session', () {
    testWidgets('a saved session skips sign in after the splash', (
      tester,
    ) async {
      final auth = FakeAuthRepository(
        signedIn: const AuthUser(id: 'u1', email: email),
      );
      final profiles = FakeProfileRepository()..onboarded.add('u1');
      await pumpApp(
        tester,
        auth,
        profiles: profiles,
        initial: AppSession.launching,
      );
      await tester.pump(SplashScreen.startLimit);
      await tester.pumpAndSettle();
      expect(find.text('Hello!'), findsOneWidget);
    });

    testWidgets('finishing onboarding is saved to the profile', (tester) async {
      final auth = FakeAuthRepository(
        signedIn: const AuthUser(id: 'u1', email: email),
      );
      final profiles = FakeProfileRepository();
      await pumpApp(
        tester,
        auth,
        profiles: profiles,
        initial: AppSession.needsOnboarding,
      );
      await finishOnboarding(tester, name: 'Charles', currency: 'USD');
      expect(profiles.onboarded, {'u1'});
      expect(profiles.names['u1'], 'Charles');
      expect(profiles.currencies['u1'], 'USD');
      // Home greets by the saved name and shows the saved currency.
      expect(find.text('Hello, Charles!'), findsOneWidget);
      expect(find.text('DOLLAR'), findsOneWidget);
    });
  });
}
