import 'package:athena/core/router/session.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/onboarding/presentation/onboarding_screen.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, PostgrestException;

import '../helpers/fake_backend.dart';

class _FailingProfiles extends FakeProfileRepository {
  _FailingProfiles(this.error);

  final Exception error;

  @override
  Future<void> completeOnboarding(
    String userId, {
    String? displayName,
    String? currencyCode,
  }) async => throw error;
}

Future<FakeProfileRepository> _pump(
  WidgetTester tester, {
  FakeProfileRepository? profiles,
  bool reduceMotion = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  final repo = profiles ?? FakeProfileRepository();
  await tester.pumpWidget(
    ProviderScope(
      overrides: fakeBackend(
        auth: FakeAuthRepository(
          signedIn: const AuthUser(id: 'u1', email: 'a@test.ph'),
        ),
        profiles: repo,
        initial: AppSession.needsOnboarding,
      ),
      child: MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: reduceMotion),
            child: const OnboardingScreen(),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('the tour runs in the Figma order, one tap per page', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text(AppStrings.athenaIntro), findsOneWidget);
    expect(find.bySemanticsLabel(AppStrings.stepOf(1, 8)), findsOneWidget);

    await tester.tap(find.text(AppStrings.letsGetStarted));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.tourBudget), findsOneWidget);
    expect(find.text(AppStrings.tapToNext), findsOneWidget);

    // Tapping anywhere on a tour page moves on.
    await tester.tapAt(const Offset(195, 400));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.tourReports), findsOneWidget);
    await tester.tap(find.text(AppStrings.tapToNext));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.tapToNext));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.tourStats), findsOneWidget);
    await tester.tap(find.text(AppStrings.tapToNext));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.tourAlert), findsOneWidget);
    await tester.tap(find.text(AppStrings.tapToNext));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.whatToCallYou), findsOneWidget);
    expect(find.bySemanticsLabel(AppStrings.stepOf(7, 8)), findsOneWidget);
  });

  testWidgets('Next waits for a name, and the name greets you', (tester) async {
    await _pump(tester);
    await tester.tap(find.text(AppStrings.skipTour));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.next));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.whatToCallYou), findsOneWidget);

    await tester.enterText(find.byType(TextField), '  Andrea ');
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.next));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.welcomeName('Andrea')), findsOneWidget);
  });

  testWidgets('back goes to the previous page', (tester) async {
    await _pump(tester);
    await tester.tap(find.text(AppStrings.letsGetStarted));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.tapToNext));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.tourReports), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.tourBudget), findsOneWidget);
  });

  testWidgets('Start Budgeting needs a currency and saves both answers', (
    tester,
  ) async {
    final profiles = await _pump(tester);
    await tester.tap(find.text(AppStrings.skipTour));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Bea');
    await tester.pump();
    await tester.tap(find.text(AppStrings.next));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.startBudgeting));
    await tester.pumpAndSettle();
    expect(profiles.onboarded, isEmpty);

    await tester.tap(find.text(AppStrings.selectCurrency));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.currencyLabel('JPY')).last);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.currencyLabel('JPY')), findsOneWidget);

    await tester.tap(find.text(AppStrings.startBudgeting));
    await tester.pumpAndSettle();
    expect(profiles.onboarded, {'u1'});
    expect(profiles.names['u1'], 'Bea');
    expect(profiles.currencies['u1'], 'JPY');
  });

  for (final (error, message) in [
    (Exception('offline'), AppStrings.saveFailed),
    (const AuthException('gone'), AppStrings.saveSignInExpired),
    (
      const PostgrestException(message: 'no', code: '42501'),
      AppStrings.saveRefused('42501'),
    ),
  ]) {
    testWidgets('a failed save says why and keeps the answers: $message', (
      tester,
    ) async {
      await _pump(tester, profiles: _FailingProfiles(error));
      await tester.tap(find.text(AppStrings.skipTour));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Bea');
      await tester.pump();
      await tester.tap(find.text(AppStrings.next));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.selectCurrency));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.currencyLabel('PHP')).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.startBudgeting));
      await tester.pumpAndSettle();

      expect(find.text(message), findsOneWidget);
      expect(find.text(AppStrings.welcomeName('Bea')), findsOneWidget);
    });
  }

  testWidgets('with reduce motion on, pages appear at once', (tester) async {
    await _pump(tester, reduceMotion: true);
    await tester.tap(find.text(AppStrings.letsGetStarted));
    await tester.pump();
    final text = tester.widget<Opacity>(
      find
          .ancestor(
            of: find.text(AppStrings.tourBudget),
            matching: find.byType(Opacity),
          )
          .first,
    );
    expect(text.opacity, 1);
  });

  testWidgets('the illustration sits at its Figma box', (tester) async {
    await _pump(tester);
    await tester.tap(find.text(AppStrings.letsGetStarted));
    await tester.pumpAndSettle();
    final art = find.byWidgetPredicate(
      (w) =>
          w is Image &&
          (w.image as AssetImage).assetName.endsWith('bt_budget.png'),
    );
    expect(tester.getTopLeft(art), const Offset(74, 245));
    expect(tester.getSize(art), const Size(246, 246));
  });
}
