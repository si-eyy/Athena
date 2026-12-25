import 'package:athena/app.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/assistant/application/chat_controller.dart';
import 'package:athena/features/assistant/domain/chat_message.dart';
import 'package:athena/features/assistant/presentation/about_athena_dialog.dart';
import 'package:athena/features/assistant/presentation/athena_chat_screen.dart';
import 'package:athena/features/assistant/presentation/chat_parts.dart';
import 'package:athena/features/assistant/presentation/offline_athena_sheet.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/home/presentation/home_screen.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_ai_button.dart';
import 'package:athena/shared/widgets/floating_nav_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_backend.dart';

const me = AuthUser(id: 'u1', email: 'c@test.ph');

/// Answers at once, numbering each reply.
class _Echo implements AthenaChatRepository {
  var calls = 0;

  @override
  Future<String> reply(List<ChatMessage> history) async =>
      'Answer ${++calls} to ${history.last.text}';
}

Future<_Echo> _pumpApp(
  WidgetTester tester, {
  AthenaChatRepository? chat,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  final auth = FakeAuthRepository(signedIn: me);
  final profiles = FakeProfileRepository()
    ..onboarded.add('u1')
    ..names['u1'] = 'Charles';
  final echo = _Echo();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...fakeBackend(
          auth: auth,
          profiles: profiles,
          initial: AppSession.ready,
          offline: FakeOfflineModel(isInstalled: true),
        ),
        athenaChatRepositoryProvider.overrideWithValue(chat ?? echo),
      ],
      child: const AthenaApp(),
    ),
  );
  await tester.pumpAndSettle();
  return echo;
}

Future<void> _openChat(WidgetTester tester) async {
  await tester.tap(find.byType(AthenaAiButton));
  await tester.pumpAndSettle();
  expect(find.byType(AthenaChatScreen), findsOneWidget);
}

void main() {
  testWidgets('the sparkle button sits beside the nav pill, same height', (
    tester,
  ) async {
    await _pumpApp(tester);
    final pill = tester.getRect(find.byType(FloatingNavPill));
    final button = tester.getRect(find.byType(AthenaAiButton));
    expect(button.height, pill.height);
    expect(button.top, pill.top);
    expect(button.left - pill.right, AthenaAiButton.gap);
    // The pair is centred on the screen.
    expect(pill.left, closeTo(390 - button.right, 0.5));
  });

  testWidgets('the button opens the chat and back returns home', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _openChat(tester);
    expect(find.text(AppStrings.chatHello('Charles')), findsOneWidget);
    expect(find.text(AppStrings.chatHelpQuestion), findsOneWidget);
    expect(find.text(AppStrings.chatPlanTitle), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(AppStrings.chatBack));
    await tester.pumpAndSettle();
    expect(find.byType(AthenaChatScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('a suggestion card asks Athena, and she answers', (tester) async {
    await _pumpApp(tester);
    await _openChat(tester);
    await tester.tap(find.text(AppStrings.chatPlanTitle));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.chatPlanPrompt), findsOneWidget);
    expect(
      find.text('Answer 1 to ${AppStrings.chatPlanPrompt}'),
      findsOneWidget,
    );
    expect(find.text(AppStrings.chatOnPhone), findsOneWidget);
  });

  testWidgets('typing and sending, then try again and New chat', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _openChat(tester);
    await tester.enterText(find.byType(TextField), 'Can I buy shoes?');
    await tester.pump();
    await tester.tap(find.bySemanticsLabel(AppStrings.chatSend));
    await tester.pumpAndSettle();
    expect(find.text('Can I buy shoes?'), findsOneWidget);
    expect(find.text('Answer 1 to Can I buy shoes?'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(AppStrings.chatRetry));
    await tester.pumpAndSettle();
    expect(find.text('Answer 1 to Can I buy shoes?'), findsNothing);
    expect(find.text('Answer 2 to Can I buy shoes?'), findsOneWidget);

    await tester.tap(find.text(AppStrings.chatNewChat));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.chatHelpQuestion), findsOneWidget);
  });

  testWidgets('the idea button fills in a question', (tester) async {
    await _pumpApp(tester);
    await _openChat(tester);
    await tester.tap(find.bySemanticsLabel(AppStrings.chatIdea));
    await tester.pump();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, AppStrings.chatIdeas.first);
  });

  group('ChatController', () {
    ProviderContainer container(AthenaChatRepository repo) {
      final c = ProviderContainer(
        overrides: [
          athenaChatRepositoryProvider.overrideWithValue(repo),
          ...fakeBackend(auth: FakeAuthRepository(signedIn: me)),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('ratings toggle and blank messages are ignored', () async {
      final c = container(_Echo());
      final chat = c.read(chatProvider.notifier);
      await chat.send('   ');
      expect(c.read(chatProvider).messages, isEmpty);
      await chat.send('hi');
      final answer = c.read(chatProvider).messages.last;
      chat.rate(answer.id, true);
      expect(c.read(chatProvider).messages.last.feedback, isTrue);
      chat.rate(answer.id, null);
      expect(c.read(chatProvider).messages.last.feedback, isNull);
    });

    test('no limit: every question gets an answer', () async {
      final c = container(_Echo());
      final chat = c.read(chatProvider.notifier);
      for (var i = 0; i < 30; i++) {
        await chat.send('q$i');
      }
      expect(c.read(chatProvider).messages, hasLength(60));
    });

    test('not downloaded yet: Athena says how to get her', () async {
      final c = container(_Missing());
      await c.read(chatProvider.notifier).send('hello');
      final state = c.read(chatProvider);
      expect(state.messages.last.text, AppStrings.chatNotDownloaded);
      expect(state.messages.last.failed, isTrue);
    });

    test('a failed reply becomes a friendly message', () async {
      final c = container(_Failing());
      await c.read(chatProvider.notifier).send('hello');
      final state = c.read(chatProvider);
      expect(state.typing, isFalse);
      expect(state.messages.last.text, AppStrings.chatFailed);
      expect(state.messages.last.failed, isTrue);
      expect(state.messages.last.detail, isNotEmpty);
    });
  });

  testWidgets('when Athena cannot answer, Details says why', (tester) async {
    await _pumpApp(tester, chat: _Failing());
    await _openChat(tester);
    await tester.enterText(find.byType(TextField), 'hello');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    if (find.text(AppStrings.chatFailed).evaluate().isEmpty) {
      await tester.tap(find.bySemanticsLabel(AppStrings.chatSend));
      await tester.pumpAndSettle();
    }
    expect(find.text(AppStrings.chatFailed), findsOneWidget);
    expect(find.bySemanticsLabel(AppStrings.chatCopy), findsNothing);
    expect(find.bySemanticsLabel(AppStrings.chatRetry), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(AppStrings.chatDetails));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.chatDetailsTitle), findsOneWidget);
    await tester.tap(find.text(AppStrings.close));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.chatDetailsTitle), findsNothing);
  });

  testWidgets('copy puts the answer on the clipboard', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    await _pumpApp(tester);
    await _openChat(tester);
    await tester.tap(find.text(AppStrings.chatSaveTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(AppStrings.chatCopy));
    await tester.pumpAndSettle();
    expect(copied, 'Answer 1 to ${AppStrings.chatSavePrompt}');
    expect(find.text(AppStrings.chatCopied), findsOneWidget);
  });

  testWidgets('the menu lines up under its button, icons and labels in two '
      'columns', (tester) async {
    await _pumpApp(tester);
    await _openChat(tester);
    await _openMenu(tester);
    final button = tester.getRect(
      find.widgetWithIcon(ChatCircleButton, Icons.more_vert_rounded),
    );
    final items = find.byType(PopupMenuItem<String>);
    expect(items, findsNWidgets(4));
    final first = tester.getRect(items.first);
    expect(first.right, closeTo(button.right, 0.5));
    expect(first.top, greaterThan(button.bottom));

    final icons = <double>{};
    final labels = <double>{};
    for (var i = 0; i < 3; i++) {
      final item = items.at(i);
      expect(tester.getSize(item).height, greaterThanOrEqualTo(48));
      final icon = find.descendant(of: item, matching: find.byType(Icon));
      final label = find.descendant(of: item, matching: find.byType(Text));
      icons.add(tester.getRect(icon).left);
      labels.add(tester.getRect(label).left);
      expect(tester.getCenter(icon).dy, closeTo(tester.getCenter(label).dy, 1));
    }
    expect(icons, hasLength(1));
    expect(labels, hasLength(1));
  });

  testWidgets('About Athena AI: one text column, a full-width OK that closes '
      'it', (tester) async {
    await _pumpApp(tester);
    await _openChat(tester);
    await _openMenu(tester);
    await tester.tap(find.text(AppStrings.chatAbout));
    await tester.pumpAndSettle();
    final dialog = find.byType(AboutAthenaDialog);
    final lefts = {
      for (final s in [
        AppStrings.chatAbout,
        AppStrings.chatAboutNumbers,
        AppStrings.chatAboutNumbersBody,
        AppStrings.chatAboutPrivate,
        AppStrings.chatAboutPrivateBody,
        AppStrings.chatAboutTips,
        AppStrings.chatAboutTipsBody,
      ])
        tester
            .getRect(find.descendant(of: dialog, matching: find.text(s)))
            .left,
    };
    expect(lefts, hasLength(1));

    final ok = find.descendant(
      of: dialog,
      matching: find.byType(ChatWideButton),
    );
    final button = tester.getRect(ok);
    final card = tester.getRect(
      find.descendant(of: dialog, matching: find.byType(Material)).first,
    );
    expect(button.left - card.left, closeTo(20, 0.5));
    expect(card.right - button.right, closeTo(20, 0.5));
    expect(card.bottom - button.bottom, closeTo(20, 0.5));
    expect(button.height, greaterThanOrEqualTo(44));
    await tester.tap(ok);
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
  });

  testWidgets('the menu and About fit a small phone with large text', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _openChat(tester);
    await _openMenu(tester);
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.tap(find.text(AppStrings.chatAbout));
    await tester.pumpAndSettle();
    final dialog = find.byType(AboutAthenaDialog);
    final ok = find.descendant(
      of: dialog,
      matching: find.byType(ChatWideButton),
    );
    await tester.ensureVisible(ok);
    await tester.pumpAndSettle();
    await tester.tap(ok);
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
  });
}

Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.more_vert_rounded));
  await tester.pumpAndSettle();
}

class _Failing implements AthenaChatRepository {
  @override
  Future<String> reply(List<ChatMessage> history) =>
      Future.error(Exception('down'));
}

class _Missing implements AthenaChatRepository {
  @override
  Future<String> reply(List<ChatMessage> history) =>
      Future.error(const ChatModelMissing());
}
