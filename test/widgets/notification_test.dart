import 'package:athena/app.dart';
import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/assistant/presentation/chat_parts.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_bubble.dart';
import 'package:athena/shared/widgets/athena_notification.dart';
import 'package:athena/shared/widgets/athena_snack.dart';
import 'package:athena/shared/widgets/floating_nav_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/app_fonts.dart';
import '../helpers/fake_backend.dart';
import '../helpers/fake_money.dart';

class _OfflineMoney extends FakeMoneyRepository {
  _OfflineMoney(super.auth);

  @override
  Future<MoneySnapshot> load() async =>
      throw const MoneyFailure(MoneyFailureKind.network);
}

/// Athena's head reaches this far over the strip.
const _overhang = 24.0;

Finder _notice = find.byType(AthenaNotification);

BuildContext _page(WidgetTester tester) =>
    tester.element(find.byType(FloatingNavPill));

Future<void> _pump(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  bool offline = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  const safe = FakeViewPadding(top: 47, bottom: 34);
  tester.view.padding = safe;
  tester.view.viewPadding = safe;
  addTearDown(tester.view.reset);
  final auth = FakeAuthRepository(
    signedIn: const AuthUser(id: 'u1', email: 'a@test.ph'),
  );
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: fakeBackend(
        auth: auth,
        profiles: FakeProfileRepository()
          ..onboarded.add('u1')
          ..names['u1'] = 'Andrea',
        money: offline ? _OfflineMoney(auth) : FakeMoneyRepository(auth),
        initial: AppSession.ready,
        offline: FakeOfflineModel(isInstalled: true),
      ),
      child: const AthenaApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _say(
  WidgetTester tester,
  String text, {
  VoidCallback? undo,
}) async {
  showAthenaSnack(
    _page(tester),
    aboveNav: true,
    notice: AthenaNotice.hello,
    text: text,
    actionLabel: undo == null ? null : AppStrings.undo,
    onAction: undo,
  );
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(loadAppFonts);

  for (final size in const [Size(390, 844), Size(360, 740), Size(430, 932)]) {
    testWidgets('a message matches the Statistics notice at ${size.width}', (
      tester,
    ) async {
      await _pump(tester, size: size);
      GoRouter.of(_page(tester)).go(AppRoutes.statistics);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final statistics = tester.getRect(_notice);
      final pill = tester.getRect(find.byType(FloatingNavPill));
      expect(pill.top - statistics.bottom, closeTo(10, 0.1));

      GoRouter.of(_page(tester)).go(AppRoutes.profile);
      await tester.pumpAndSettle();
      expect(_notice, findsNothing);
      await _say(tester, AppStrings.photoSaved);
      final message = tester.getRect(_notice);
      expect(message.left, closeTo(statistics.left, 0.1));
      expect(message.right, closeTo(statistics.right, 0.1));
      expect(message.bottom, closeTo(statistics.bottom, 0.1));
      expect(message.height, closeTo(120 * size.width / 390, 0.1));
    });
  }

  testWidgets('the bubble has the same margin on every side', (tester) async {
    await _pump(tester);
    for (final undo in [null, () {}]) {
      await _say(tester, AppStrings.photoSaved, undo: undo);
      final strip = tester.getRect(_notice);
      final bubble = tester.getRect(find.byType(AthenaBubble));
      expect(bubble.top - strip.top - _overhang, 16);
      expect(strip.bottom - bubble.bottom, 16);
      expect(strip.right - bubble.right, 16);
      expect(strip.height, 120);
      ScaffoldMessenger.of(_page(tester)).removeCurrentSnackBar();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a message closes with its button or a swipe down', (
    tester,
  ) async {
    await _pump(tester);
    await _say(tester, AppStrings.photoSaved);
    await tester.tap(find.bySemanticsLabel(AppStrings.closeNotice));
    await tester.pumpAndSettle();
    expect(_notice, findsNothing);

    await _say(tester, AppStrings.photoSaved);
    await tester.fling(
      find.text(AppStrings.photoSaved),
      const Offset(0, 120),
      900,
    );
    await tester.pumpAndSettle();
    expect(_notice, findsNothing);
  });

  testWidgets('a budget that did not load uses the same notification', (
    tester,
  ) async {
    await _pump(tester, offline: true);
    expect(find.text(AppStrings.loadFailedTitle), findsOneWidget);
    final card = tester.getRect(_notice);
    final pill = tester.getRect(find.byType(FloatingNavPill));
    expect(card.left, 16);
    expect(card.right, 374);
    expect(pill.top - card.bottom, closeTo(10, 0.1));
    expect(
      tester.getSize(find.bySemanticsLabel(AppStrings.retry)).height,
      greaterThanOrEqualTo(44),
    );
  });

  for (final keyboard in [0.0, 300.0]) {
    testWidgets(
      'in the chat it stays over the typing box, keyboard $keyboard',
      (tester) async {
        await _pump(tester);
        GoRouter.of(_page(tester)).go(AppRoutes.athena);
        await tester.pumpAndSettle();
        await tester.tap(find.text(AppStrings.chatSaveTitle));
        await tester.pumpAndSettle();
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel(AppStrings.chatCopy));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        final box = tester.getRect(find.byType(ChatComposer));
        expect(find.text(AppStrings.chatCopied), findsOneWidget);
        expect(box.top - tester.getRect(_notice).bottom, closeTo(10, 0.1));
      },
    );
  }
}
