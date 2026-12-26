import 'package:athena/app.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/home/presentation/home_screen.dart';
import 'package:athena/features/profile/presentation/profile_screen.dart';
import 'package:athena/features/statistics/presentation/statistics_screen.dart';
import 'package:athena/features/wallet/presentation/wallet_parts.dart';
import 'package:athena/features/wallet/presentation/wallet_screen.dart';
import 'package:athena/shared/widgets/top_bar_tint.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/fake_backend.dart';

/// An iPhone 12: 390 x 844 with a 47 px status bar and a 34 px home bar.
/// [bar] 0 is the VS Code phone preview, which draws its own bar above us.
Future<void> pumpPhone(
  WidgetTester tester, {
  double bar = 47,
  double height = 844,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(390, height);
  tester.view.padding = FakeViewPadding(top: bar, bottom: bar == 0 ? 0 : 34);
  addTearDown(tester.view.reset);
  final profiles = FakeProfileRepository()
    ..onboarded.add('u1')
    ..names['u1'] = 'Andrea';
  await tester.pumpWidget(
    ProviderScope(
      overrides: fakeBackend(
        auth: FakeAuthRepository(
          signedIn: const AuthUser(id: 'u1', email: 'a@test.ph'),
        ),
        profiles: profiles,
        initial: AppSession.ready,
      ),
      child: const AthenaApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> goTo(WidgetTester tester, String route) async {
  final home = find.byType(HomeScreen, skipOffstage: false);
  GoRouter.of(tester.element(home)).go(route);
  await tester.pumpAndSettle();
}

void main() {
  Finder inside(Type screen, Type part) =>
      find.descendant(of: find.byType(screen), matching: find.byType(part));

  for (final bar in [0.0, 47.0]) {
    testWidgets('headers keep clear of the top, status bar $bar', (
      tester,
    ) async {
      await pumpPhone(tester, bar: bar);
      // The circle, not the tap area around it.
      final button = tester
          .getRect(inside(HomeScreen, HomePartnerButton))
          .deflate(HomePartnerButton.margin);
      final card = tester.getRect(find.byType(HomeBalanceCard));
      expect(button.top - bar, moreOrLessEquals(14, epsilon: 0.1));
      expect(card.top - button.bottom, moreOrLessEquals(14, epsilon: 0.1));

      await goTo(tester, AppRoutes.wallet);
      final hero = tester.getRect(find.byType(WalletHeaderCard));
      final toPay = tester.getRect(find.byType(WalletSectionHeader).first);
      expect(hero.top - bar, moreOrLessEquals(19, epsilon: 0.1));
      expect(toPay.top - hero.bottom, moreOrLessEquals(19, epsilon: 0.1));

      await goTo(tester, AppRoutes.statistics);
      final stats = tester
          .getRect(inside(StatisticsScreen, HomePartnerButton))
          .deflate(HomePartnerButton.margin);
      expect(stats.top - bar, moreOrLessEquals(14, epsilon: 0.1));
    });
  }

  testWidgets('the clock is white on blue headers and dark on light pages', (
    tester,
  ) async {
    await pumpPhone(tester, height: 600);
    Brightness? clock() => SystemChrome.latestStyle?.statusBarIconBrightness;
    expect(clock(), Brightness.light);

    // Scroll Home's blue header away, then back.
    final scroll = inside(HomeScreen, SingleChildScrollView).first;
    await tester.drag(scroll, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(clock(), Brightness.dark);
    await tester.drag(scroll, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(clock(), Brightness.light);

    await goTo(tester, AppRoutes.wallet);
    expect(find.byType(WalletScreen), findsOneWidget);
    expect(clock(), Brightness.dark);
    await goTo(tester, AppRoutes.statistics);
    expect(clock(), Brightness.light);
    await goTo(tester, AppRoutes.profile);
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(clock(), Brightness.light);
  });

  testWidgets('with no status bar the strip takes no space', (tester) async {
    await pumpPhone(tester, bar: 0);
    final strip = find.descendant(
      of: inside(HomeScreen, TopBarTint),
      matching: find.byType(AnimatedOpacity),
    );
    expect(tester.getSize(strip.last).height, 0);
  });
}
