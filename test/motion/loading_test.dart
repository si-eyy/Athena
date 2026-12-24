import 'dart:async';

import 'package:athena/app.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/home/presentation/home_screen.dart';
import 'package:athena/features/transactions/application/page_status.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';
import 'package:athena/features/transactions/presentation/load_failed_card.dart';
import 'package:athena/features/wallet/presentation/wallet_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/fake_backend.dart';
import '../helpers/fake_money.dart';

/// Holds the first load until [answer], and fails while [offline].
class _SlowMoney extends FakeMoneyRepository {
  _SlowMoney(super.auth);

  final Completer<void> answer = Completer<void>();
  bool offline = false;

  @override
  Future<MoneySnapshot> load() async {
    if (offline) throw const MoneyFailure(MoneyFailureKind.network);
    await answer.future;
    return super.load();
  }
}

Future<_SlowMoney> _pump(WidgetTester tester, {bool offline = false}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 1120);
  addTearDown(tester.view.reset);
  final auth = FakeAuthRepository(
    signedIn: const AuthUser(id: 'u1', email: 'a@test.ph'),
  );
  final money = _SlowMoney(auth)
    ..offline = offline
    ..income.add(
      LedgerEntry(
        id: 'i1',
        ownerId: 'u1',
        categoryId: 'salary',
        amount: const Money(500000),
        date: CalendarDate.fromDateTime(DateTime.now()),
        visibility: RowVisibility.private,
        createdAt: DateTime(2026, 12, 7, 9),
      ),
    );
  await tester.pumpWidget(
    ProviderScope(
      // No automatic retries, so the test decides when to try again.
      retry: (_, _) => null,
      overrides: fakeBackend(
        auth: auth,
        profiles: FakeProfileRepository()
          ..onboarded.add('u1')
          ..names['u1'] = 'Andrea',
        money: money,
        initial: AppSession.ready,
      ),
      child: const AthenaApp(),
    ),
  );
  await tester.pumpAndSettle();
  return money;
}

bool _covered(WidgetTester tester) => SkeletonScope.showing(
  tester.element(
    find
        .descendant(of: find.byType(SkeletonScope), matching: find.byType(Bone))
        .first,
  ),
);

void main() {
  testWidgets('Home shows placeholders, never zeros, until the money loads', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final money = await _pump(tester);
    expect(_covered(tester), isTrue);
    // Heard once as "Loading"; the covered zeros and greeting are not read.
    expect(find.bySemanticsLabel(AppStrings.loading), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('₱')), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Hello')), findsNothing);
    expect(find.text(AppStrings.nothingYet), findsNothing);

    money.answer.complete();
    await tester.pumpAndSettle();
    expect(_covered(tester), isFalse);
    expect(find.bySemanticsLabel(AppStrings.loading), findsNothing);
    expect(find.bySemanticsLabel(RegExp('₱5,000.00')), findsWidgets);
    expect(find.text('Hello, Andrea!'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('Wallet shows placeholder rows, not "nothing yet"', (
    tester,
  ) async {
    final money = await _pump(tester);
    GoRouter.of(tester.element(find.byType(HomeScreen))).go(AppRoutes.wallet);
    await tester.pumpAndSettle();
    expect(find.byType(WalletRowBone), findsNWidgets(5));
    expect(find.byType(WalletEmptyLine), findsNothing);

    money.answer.complete();
    await tester.pumpAndSettle();
    expect(find.byType(WalletRowBone), findsNothing);
    expect(find.text(AppStrings.nothingToPay), findsOneWidget);
    expect(find.byType(WalletTransactionRow), findsOneWidget);
  });

  testWidgets('a first load that fails says so, and Try again recovers', (
    tester,
  ) async {
    final money = await _pump(tester, offline: true);
    expect(find.text(AppStrings.loadFailedTitle), findsOneWidget);
    expect(find.text(AppStrings.moneyOffline), findsOneWidget);
    expect(_covered(tester), isTrue);

    // Still offline: the card stays, ready for another go.
    await tester.tap(find.text(AppStrings.retry));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.retry), findsOneWidget);

    money
      ..offline = false
      ..answer.complete();
    await tester.tap(find.text(AppStrings.retry));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.loadFailedTitle), findsNothing);
    expect(_covered(tester), isFalse);
  });

  testWidgets('the failure card keeps off Profile', (tester) async {
    await _pump(tester, offline: true);
    expect(find.byType(LoadFailedCard), findsOneWidget);
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.loadFailedTitle), findsNothing);
  });

  testWidgets('a reload after a change does not bring placeholders back', (
    tester,
  ) async {
    final money = await _pump(tester);
    money.answer.complete();
    await tester.pumpAndSettle();
    final scope = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    );
    final seen = <PageStatus>[];
    scope.listen(pageStatusProvider, (_, s) => seen.add(s));
    money.pushChange();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(seen, isEmpty);
    expect(_covered(tester), isFalse);
  });
}
