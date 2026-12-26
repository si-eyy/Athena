import 'package:athena/app.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/home/presentation/home_screen.dart';
import 'package:athena/features/onboarding/presentation/onboarding_parts.dart';
import 'package:athena/features/wallet/presentation/money_sheets.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/app_fonts.dart';
import '../helpers/fake_backend.dart';
import '../helpers/fake_money.dart';

/// Apple's smallest text size on iPhone.
const _smallest = 11.0;

CalendarDate get _today => CalendarDate.fromDateTime(DateTime.now());

LedgerEntry _entry(String id, String category, int minor, [String? owner]) =>
    LedgerEntry(
      id: id,
      ownerId: owner ?? 'u1',
      categoryId: category,
      amount: Money(minor),
      date: _today,
      visibility: owner == null ? RowVisibility.private : RowVisibility.shared,
      createdAt: DateTime.now(),
    );

FakeMoneyRepository _money(FakeAuthRepository auth) => FakeMoneyRepository(auth)
  ..income.add(_entry('i1', 'salary', 123456789))
  ..expenses.addAll([
    _entry('e1', 'transport', 1234500),
    _entry('e2', 'bills', 98700),
    _entry('e3', 'food', 45600, 'u2'),
  ])
  ..budgets.add(
    const Budget(
      id: 'b1',
      ownerId: 'u1',
      amount: Money(5000000),
      period: PeriodType.monthly,
      visibility: RowVisibility.private,
    ),
  )
  ..toPayItems.addAll([
    ToPayItem(
      id: 't1',
      ownerId: 'u1',
      name: 'Electricity and water',
      amount: const Money(1234500),
      dueDate: _today,
      visibility: RowVisibility.private,
    ),
    ToPayItem(
      id: 't2',
      ownerId: 'u1',
      name: 'Rent',
      amount: const Money(98700),
      dueDate: _today,
      visibility: RowVisibility.private,
      paidAt: DateTime.now(),
    ),
  ])
  ..goals.add(
    const Goal(
      id: 'g1',
      ownerId: 'u1',
      name: 'Trip to Japan with family',
      target: Money(12345600),
      visibility: RowVisibility.private,
    ),
  );

Future<void> _pump(WidgetTester tester, Size size, double scale) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final auth = FakeAuthRepository(
    signedIn: const AuthUser(id: 'u1', email: 'someone.with.a.name@test.ph'),
  );
  final households = FakeHouseholdStore();
  households.addMember(
    households.create('u1', 'Home'),
    'u2',
    email: 'b@test.ph',
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: fakeBackend(
        auth: auth,
        profiles: FakeProfileRepository()
          ..onboarded.add('u1')
          ..names['u1'] = 'Andrea',
        households: households,
        money: _money(auth),
        initial: AppSession.ready,
      ),
      child: const AthenaApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Opens every page and sheet, scrolls each to its end, and runs [check].
Future<void> _everywhere(
  WidgetTester tester,
  void Function(String where) check,
) async {
  final router = GoRouter.of(tester.element(find.byType(HomeScreen)));
  Future<void> settle() async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  }

  for (final route in [
    AppRoutes.home,
    AppRoutes.wallet,
    AppRoutes.statistics,
    AppRoutes.profile,
    AppRoutes.athena,
  ]) {
    router.go(route);
    await settle();
    check(route);
    for (var i = 0; i < 4; i++) {
      final size = tester.view.physicalSize;
      await tester.dragFrom(
        Offset(size.width / 2, size.height * 0.45),
        const Offset(0, -400),
      );
      await settle();
      check('$route, scrolled');
    }
  }
  router.go(AppRoutes.home);
  await settle();
  final row = TransactionRow(
    entry: _entry('e1', 'transport', 1234500),
    isExpense: true,
  );
  for (final (name, open) in <(String, void Function(BuildContext))>[
    ('add expense', showAddEntrySheet),
    ('add income', (c) => showAddEntrySheet(c, income: true)),
    ('add to pay', showAddToPaySheet),
    ('add goal', showAddGoalSheet),
    ('edit', (c) => showEditEntrySheet(c, row)),
    (
      'bill',
      (c) => showBillSheet(c, _money(FakeAuthRepository()).toPayItems[0]),
    ),
    (
      'paid bill',
      (c) => showBillSheet(c, _money(FakeAuthRepository()).toPayItems[1]),
    ),
    (
      'goal',
      (c) => showGoalSheet(
        c,
        const Goal(
          id: 'g1',
          ownerId: 'u1',
          name: 'Trip to Japan with family',
          target: Money(12345600),
          visibility: RowVisibility.private,
        ),
      ),
    ),
  ]) {
    final page = tester.element(find.byType(HomeScreen));
    open(page);
    await settle();
    check(name);
    Navigator.of(page, rootNavigator: true).pop();
    await settle();
  }
}

/// The smallest text on screen, as the design sets it.
void _noTinyText(WidgetTester tester, String where) {
  for (final e in find.byType(RichText).evaluate()) {
    final paragraph = e.renderObject! as RenderParagraph;
    paragraph.text.visitChildren((span) {
      final style = span.style ?? paragraph.text.style;
      final icon = style?.fontFamily?.contains('Icons') ?? false;
      if (!icon && span is TextSpan && (span.text ?? '').trim().isNotEmpty) {
        final size = style?.fontSize ?? paragraph.text.style?.fontSize ?? 14;
        expect(
          size,
          greaterThanOrEqualTo(_smallest),
          reason: '"${span.text}" on $where',
        );
      }
      return true;
    });
  }
}

/// Everything that takes a tap is 44 by 44 or more, Apple's size for a
/// finger. Nothing inside another button is counted twice.
void _bigEnough(WidgetTester tester, String where, Set<String> small) {
  final targets = find.byWidgetPredicate(
    (w) =>
        (w is GestureDetector && w.onTap != null) ||
        (w is InkResponse && w.onTap != null),
  );
  for (final e in targets.evaluate()) {
    final size = tester.getRect(find.byWidget(e.widget)).size;
    if (size.width > 43.9 && size.height > 43.9) continue;
    // Flutter's own hidden handle under a text cursor.
    if (size.width == 0) continue;
    // The area or button it is a part of may be large enough.
    var inside = false;
    e.visitAncestorElements((a) {
      final w = a.widget;
      if ((w is InkResponse && w.onTap != null) ||
          (w is OnbTapArea && w.onTap != null)) {
        inside = true;
      }
      return !inside;
    });
    if (inside) continue;
    final words = <String>[];
    void read(Element c) {
      final w = c.widget;
      if (w is Text) words.add(w.data ?? '');
      if (w is Icon) words.add('${w.icon}');
      c.visitChildren(read);
    }

    e.visitChildren(read);
    small.add(
      '$where: ${size.width.round()} x ${size.height.round()} '
      '"${words.join(' ')}"',
    );
  }
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('everything you tap is at least 44 by 44', (tester) async {
    await _pump(tester, const Size(390, 844), 1);
    final small = <String>{};
    await _everywhere(tester, (where) => _bigEnough(tester, where, small));
    expect(small.join('\n'), isEmpty);
  });

  testWidgets('and so is everything before Home', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final small = <String>{};

    Future<void> start(FakeAuthRepository auth, AppSession session) async {
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: fakeBackend(
            auth: auth,
            profiles: FakeProfileRepository(),
            initial: session,
          ),
          child: const AthenaApp(),
        ),
      );
      await tester.pumpAndSettle();
    }

    await start(FakeAuthRepository(), AppSession.signedOut);
    for (final route in [
      AppRoutes.signUp,
      AppRoutes.signIn,
      AppRoutes.forgotPassword,
    ]) {
      GoRouter.of(tester.element(find.byType(Scaffold).first)).go(route);
      await tester.pumpAndSettle();
      _bigEnough(tester, route, small);
    }

    await start(
      FakeAuthRepository(
        signedIn: const AuthUser(id: 'u1', email: 'a@test.ph'),
      ),
      AppSession.needsOnboarding,
    );
    _bigEnough(tester, 'start', small);
    await tester.tap(find.text(AppStrings.skipTour));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Andrea');
    await tester.pumpAndSettle();
    _bigEnough(tester, 'name', small);
    await tester.tap(find.text(AppStrings.next));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.selectCurrency));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.currencyLabel('PHP')).last);
    await tester.pumpAndSettle();
    _bigEnough(tester, 'currency', small);
    expect(small.join('\n'), isEmpty);
  });

  testWidgets('no text is smaller than 11', (tester) async {
    await _pump(tester, const Size(390, 844), 1);
    await _everywhere(tester, (where) => _noTinyText(tester, where));
  });

  for (final (phone, size) in [
    ('iPhone 12', const Size(390, 844)),
    ('a small iPhone', const Size(375, 667)),
  ]) {
    for (final scale in [1.35, 2.0]) {
      testWidgets('every page fits text at $scale on $phone', (tester) async {
        await _pump(tester, size, scale);
        await _everywhere(
          tester,
          (where) => expect(tester.takeException(), isNull, reason: where),
        );
      });
    }
  }

  testWidgets('text stops growing at twice its size', (tester) async {
    await _pump(tester, const Size(390, 844), 3);
    expect(
      MediaQuery.textScalerOf(
        tester.element(find.text(AppStrings.navHome)),
      ).scale(10),
      lessThanOrEqualTo(20),
    );
    expect(
      MediaQuery.textScalerOf(
        tester.element(find.byType(HomeScreen)),
      ).scale(10),
      20,
    );
  });
}
