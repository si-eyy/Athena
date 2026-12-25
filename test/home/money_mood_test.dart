import 'package:athena/app.dart';
import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/assistant/application/chat_controller.dart';
import 'package:athena/features/assistant/presentation/chat_parts.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/home/application/money_mood.dart';
import 'package:athena/features/home/domain/empty_engine_data.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_ai_button.dart';
import 'package:athena/shared/widgets/athena_sprite.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_backend.dart';

LedgerEntry _entry(String id, int minor, {bool shared = false}) => LedgerEntry(
  id: id,
  ownerId: 'u1',
  categoryId: 'food',
  amount: Money(minor),
  date: const CalendarDate(2026, 12, 7),
  visibility: shared ? RowVisibility.shared : RowVisibility.private,
);

EngineData _data({int income = 0, int spent = 0, bool shared = false}) =>
    EngineData(
      currentUserId: 'u1',
      anchor: const CalendarDate(2026, 12, 7),
      categories: const [],
      income: [if (income > 0) _entry('i', income, shared: shared)],
      expenses: [if (spent > 0) _entry('e', spent, shared: shared)],
    );

MoneyMood _mood(EngineData data, [Scope scope = Scope.mine]) =>
    MoneyMood.of(homeSummary(data, scope));

void main() {
  test('worried below 200, sad with nothing left, otherwise fine', () {
    expect(_mood(_data(income: 100000)), MoneyMood.fine);
    expect(_mood(_data(income: 20000)), MoneyMood.fine);
    expect(_mood(_data(income: 19999)), MoneyMood.worried);
    expect(_mood(_data(income: 50000, spent: 49999)), MoneyMood.worried);
    expect(_mood(_data(income: 50000, spent: 50000)), MoneyMood.sad);
    expect(_mood(_data(spent: 5000)), MoneyMood.sad);
  });

  test('a new account is not sad, nor is an empty shared budget', () {
    expect(_mood(_data()), MoneyMood.fine);
    // Private money says nothing about the shared budget.
    expect(_mood(_data(spent: 5000), Scope.ours), MoneyMood.fine);
    expect(_mood(_data(spent: 5000, shared: true), Scope.ours), MoneyMood.sad);
  });

  test('what she says fits the balance', () {
    String? says(MoneyMood mood, int minor) => mood.message(Money(minor), kPhp);
    expect(says(MoneyMood.fine, 500000), isNull);
    expect(says(MoneyMood.worried, 15000), contains('Only ₱150.00 left'));
    expect(says(MoneyMood.sad, 0), AppStrings.moodEmpty);
    expect(says(MoneyMood.sad, -7500), contains("We're ₱75.00 short"));
  });

  Future<ProviderContainer> pump(WidgetTester tester, EngineData data) async {
    await tester.runAsync(AthenaAvatars.load);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...fakeBackend(
            auth: FakeAuthRepository(
              signedIn: const AuthUser(id: 'u1', email: 'a@test.ph'),
            ),
            profiles: FakeProfileRepository()
              ..onboarded.add('u1')
              ..names['u1'] = 'Charles',
            initial: AppSession.ready,
            offline: FakeOfflineModel(isInstalled: true),
          ),
          engineDataProvider.overrideWithValue(data),
        ],
        child: const AthenaApp(),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(AthenaApp)));
  }

  AthenaAction action(WidgetTester tester, [Finder? within]) => tester
      .widget<AthenaSprite>(
        within == null
            ? find.byType(AthenaSprite)
            : find.descendant(of: within, matching: find.byType(AthenaSprite)),
      )
      .action;

  testWidgets('with enough money she waves on Home and says nothing', (
    tester,
  ) async {
    await pump(tester, _data(income: 500000));
    expect(action(tester), AthenaAction.wave);
    expect(find.byType(HomeAthenaBubble), findsNothing);
  });

  testWidgets('low: worried on Home and in the chat, and the AI knows', (
    tester,
  ) async {
    final c = await pump(tester, _data(income: 15000));
    expect(action(tester), AthenaAction.worried);
    expect(find.text(AppStrings.moodWorried('₱150.00')), findsOneWidget);
    expect(
      c.read(chatBudgetContextProvider),
      contains('Total balance now: ₱150, very low'),
    );

    await tester.tap(find.byType(AthenaAiButton));
    await tester.pumpAndSettle();
    expect(action(tester, find.byType(ChatMascot)), AthenaAction.worried);
  });

  testWidgets('nothing left: sad on Home', (tester) async {
    await pump(tester, _data(income: 10000, spent: 10000));
    expect(action(tester), AthenaAction.sad);
    expect(find.text(AppStrings.moodEmpty), findsOneWidget);
  });
}
