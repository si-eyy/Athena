import 'package:athena/app.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/core/theme/app_theme.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/auth/presentation/widgets/auth_layout.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/home/presentation/home_screen.dart';
import 'package:athena/features/onboarding/presentation/onboarding_parts.dart';
import 'package:athena/features/profile/presentation/profile_screen.dart';
import 'package:athena/features/statistics/presentation/statistics_parts.dart';
import 'package:athena/features/wallet/presentation/money_sheets.dart';
import 'package:athena/features/wallet/presentation/wallet_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/fake_backend.dart';

class _RefusingProfiles extends FakeProfileRepository {
  @override
  Future<void> setDarkMode(String userId, {required bool on}) async =>
      throw Exception('offline');
}

Future<void> _pump(WidgetTester tester, FakeProfileRepository profiles) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  profiles
    ..onboarded.add('u1')
    ..names['u1'] = 'Andrea';
  // A new key each time: a fresh start of the app.
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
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

Future<void> _go(WidgetTester tester, String route) async {
  final home = find.byType(HomeScreen, skipOffstage: false);
  GoRouter.of(tester.element(home)).go(route);
  await tester.pumpAndSettle();
}

Future<void> _tapSwitch(WidgetTester tester) async {
  final f = find.bySemanticsLabel(AppStrings.darkMode);
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

bool _isDark(WidgetTester tester, Type screen) =>
    tester.element(find.byType(screen)).isDark;

/// Where every piece of text on screen is.
List<(String?, Rect)> _layout(WidgetTester tester) => [
  for (final e in find.byType(Text).evaluate())
    (
      (e.widget as Text).data,
      tester.getRect(find.byElementPredicate((x) => x == e)),
    ),
];

double _contrast(Color ink, Color on) {
  final a = Color.alphaBlend(ink, on).computeLuminance();
  final b = on.computeLuminance();
  return a > b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05);
}

void main() {
  testWidgets('the switch turns the app dark and is remembered', (
    tester,
  ) async {
    final profiles = FakeProfileRepository();
    await _pump(tester, profiles);
    await _go(tester, AppRoutes.profile);
    expect(_isDark(tester, ProfileScreen), isFalse);

    await _tapSwitch(tester);
    expect(_isDark(tester, ProfileScreen), isTrue);
    expect(profiles.dark, {'u1'});

    // Closing and opening the app again.
    await _pump(tester, profiles);
    expect(_isDark(tester, HomeScreen), isTrue);

    await _go(tester, AppRoutes.profile);
    await _tapSwitch(tester);
    expect(_isDark(tester, ProfileScreen), isFalse);
    expect(profiles.dark, isEmpty);
  });

  testWidgets('if it cannot be saved it switches back and says so', (
    tester,
  ) async {
    await _pump(tester, _RefusingProfiles());
    await _go(tester, AppRoutes.profile);
    await _tapSwitch(tester);
    expect(_isDark(tester, ProfileScreen), isFalse);
    expect(find.text(AppStrings.saveFailed), findsOneWidget);
  });

  testWidgets('dark screens are laid out exactly like the light ones', (
    tester,
  ) async {
    const routes = [
      AppRoutes.home,
      AppRoutes.wallet,
      AppRoutes.statistics,
      AppRoutes.profile,
      AppRoutes.athena,
    ];
    Future<List<List<(String?, Rect)>>> all() async => [
      for (final r in routes) await _go(tester, r).then((_) => _layout(tester)),
    ];
    await _pump(tester, FakeProfileRepository());
    final light = await all();
    await _pump(tester, FakeProfileRepository()..dark.add('u1'));
    expect(_isDark(tester, HomeScreen), isTrue);
    final dark = await all();
    for (var i = 0; i < routes.length; i++) {
      expect(light[i], isNotEmpty);
      expect(dark[i], light[i], reason: routes[i]);
    }
  });

  testWidgets('dark text meets WCAG AA (4.5:1) on what is behind it', (
    tester,
  ) async {
    late BuildContext c;
    await tester.pumpWidget(
      Theme(
        data: AppTheme.dark(),
        child: Builder(
          builder: (context) {
            c = context;
            return const SizedBox();
          },
        ),
      ),
    );
    final t = c.tokens;
    final card = HomeSpec.card(c);
    final page = HomeSpec.pageTop(c);
    final pairs = <String, (Color, Color)>{
      'ink on card': (HomeSpec.ink(c), card),
      'muted on card': (HomeSpec.muted(c), card),
      'muted on page': (HomeSpec.muted(c), page),
      'accent on card': (HomeSpec.accent(c), card),
      'accent on chip': (HomeSpec.accent(c), HomeSpec.chip(c)),
      'link on page': (HomeSpec.link(c), page),
      'green on card': (HomeSpec.green(c), card),
      'red on card': (HomeSpec.red(c), card),
      'slate on card': (StatsSpec.slate(c), card),
      'steel on badge': (StatsSpec.steel(c), StatsSpec.badge(c)),
      'note on page': (WalletSpec.note(c), page),
      'expense row': (WalletSpec.expenseText(c), WalletSpec.expenseBg(c)),
      'income row': (WalletSpec.incomeText(c), WalletSpec.incomeBg(c)),
      'sheet label': (SheetSpec.fieldLabel(c), card),
      'onboarding': (OnbSpec.soft(c), OnbSpec.page(c)),
      'auth muted': (AuthSpec.muted(c), AuthSpec.page(c)),
      'auth button': (AuthSpec.onText(c), AuthSpec.text(c)),
      'header start': (Colors.white, HomeSpec.header(c).first),
      'header end': (Colors.white, HomeSpec.header(c).last),
      for (final s in BudgetStatus.values)
        'status ${s.name}': StatsSpec.status(c, s),
      for (final s in BudgetStatus.values)
        'token ${s.name}': (t.statusColor(s), t.statusTint(s)),
    };
    final low = {
      for (final e in pairs.entries)
        if (_contrast(e.value.$1, e.value.$2) < 4.5)
          e.key: _contrast(e.value.$1, e.value.$2).toStringAsFixed(2),
    };
    expect(low, isEmpty);
    // The coloured buttons carry bold text: 3:1.
    final cta = t.ctaGradient as LinearGradient;
    for (final color in cta.colors) {
      expect(_contrast(Colors.white, color), greaterThan(3));
    }
  });
}
