import 'package:athena/app.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/assistant/application/athena_archive.dart';
import 'package:athena/features/assistant/application/athena_memory.dart';
import 'package:athena/features/assistant/application/chat_controller.dart';
import 'package:athena/features/assistant/domain/athena_store.dart';
import 'package:athena/features/assistant/domain/chat_message.dart';
import 'package:athena/features/assistant/presentation/athena_chat_screen.dart';
import 'package:athena/features/assistant/presentation/athena_knows_screen.dart';
import 'package:athena/features/assistant/presentation/chat_history_screen.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_ai_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_athena.dart';
import '../helpers/fake_backend.dart';

const me = AuthUser(id: 'u1', email: 'c@test.ph');

class _Echo implements AthenaChatRepository {
  Object? error;

  @override
  Future<String> reply(List<ChatMessage> history) async {
    final e = error;
    if (e != null) throw e;
    return 'Answer to ${history.last.text}';
  }
}

void main() {
  late FakeAthenaStore store;
  late FakePhoneNotes notes;
  late _Echo athena;

  setUp(() {
    store = FakeAthenaStore();
    notes = FakePhoneNotes();
    athena = _Echo();
  });

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 5));

  /// The app starting: what [store] and [notes] hold is all that is left
  /// from before.
  Future<ProviderContainer> start({AuthUser user = me}) async {
    final c = ProviderContainer(
      overrides: [
        ...fakeBackend(
          auth: FakeAuthRepository(signedIn: user),
          athena: store,
          notes: notes,
        ),
        athenaChatRepositoryProvider.overrideWithValue(athena),
      ],
    );
    addTearDown(c.dispose);
    c.listen(chatProvider, (_, _) {});
    await settle();
    return c;
  }

  List<String> texts(ProviderContainer c) => [
    for (final m in c.read(chatProvider).messages) m.text,
  ];

  group('chats', () {
    test('the last chat is there again after closing the app', () async {
      var c = await start();
      await c.read(chatProvider.notifier).send('Can I buy shoes?');
      await settle();
      c.dispose();

      c = await start();
      expect(texts(c), ['Can I buy shoes?', 'Answer to Can I buy shoes?']);
      await c.read(chatProvider.notifier).send('And a bag?');
      await settle();
      expect(store.rows[AthenaTable.chats], hasLength(1));
      expect(store.rows[AthenaTable.messages], hasLength(4));
    });

    test('and on a new phone, from the database', () async {
      final now = DateTime.now();
      store
        ..addChat('old', 'Rent', now.subtract(const Duration(days: 3)))
        ..addChat('new', 'Shoes', now);
      final c = await start();
      expect(c.read(chatProvider).opening, isFalse);
      expect(texts(c), ['Shoes', 'Answer to Shoes']);
    });

    test('New chat starts another one; both stay in the history', () async {
      final c = await start();
      final chat = c.read(chatProvider.notifier);
      await chat.send('First');
      chat.clear();
      expect(texts(c), isEmpty);
      await chat.send('Second');
      await settle();
      final list = await c.read(chatListProvider.future);
      expect([for (final s in list) s.title], ['Second', 'First']);

      await chat.open(list.last.id);
      expect(texts(c), ['First', 'Answer to First']);
      // Carrying on with it brings it back to the top.
      await chat.send('More');
      await settle();
      final again = await c.refresh(chatListProvider.future);
      expect(again.first.title, 'First');
    });

    test('without internet nothing is lost, and it is sent later', () async {
      var c = await start();
      store.error = StateError('offline');
      await c.read(chatProvider.notifier).send('Remember my rent is 9,000');
      await c.read(chatProvider.notifier).send('Hello');
      await settle();
      expect(store.writes, isEmpty);
      c.dispose();

      // Closed and opened again, still offline: the chat is on the phone.
      c = await start();
      expect(texts(c), hasLength(4));
      c.dispose();

      store.error = null;
      c = await start();
      await settle();
      expect(store.rows[AthenaTable.chats], hasLength(1));
      expect(store.rows[AthenaTable.messages], hasLength(4));
      expect(store.memoryTexts, ['me: My rent is 9,000']);
      expect(notes.notes.keys, isNot(contains('athena.waiting.u1')));
    });

    test('a change the database refuses does not block the rest', () async {
      final c = await start();
      final archive = c.read(athenaArchiveProvider)!;
      await archive.save([
        const AthenaWrite.save(AthenaTable.messages, {
          'id': 'x',
          'chat_id': 'gone',
          'body': 'lost',
        }),
        const AthenaWrite.save(AthenaTable.chats, {'id': 'c', 'title': 'ok'}),
      ]);
      expect(store.rows[AthenaTable.messages], isEmpty);
      expect(store.rows[AthenaTable.chats], hasLength(1));
      expect(archive.upToDate, isTrue);
    });

    test('every row says whose it is, and accounts never mix', () async {
      var c = await start();
      await c.read(chatProvider.notifier).send('My rent is 9,000');
      await settle();
      final saved = store.writes.where((w) => !w.delete);
      expect(saved, isNotEmpty);
      expect(saved.every((w) => w.row['user_id'] == 'u1'), isTrue);
      c.dispose();

      // Someone else on this phone (the database hides u1's rows from them).
      store = FakeAthenaStore();
      c = await start(
        user: const AuthUser(id: 'u2', email: 'b@test.ph'),
      );
      expect(texts(c), isEmpty);
      expect(await c.read(memoryProvider.future), isEmpty);
    });

    test('failures are not saved; closed too early offers a retry', () async {
      athena.error = StateError('no memory');
      var c = await start();
      await c.read(chatProvider.notifier).send('Hello');
      await settle();
      expect(texts(c), ['Hello', AppStrings.chatFailed]);
      expect(store.rows[AthenaTable.messages], hasLength(1));
      c.dispose();
      notes.notes.clear();

      athena.error = null;
      c = await start();
      expect(texts(c), ['Hello', AppStrings.chatUnanswered]);
      final chat = c.read(chatProvider.notifier);
      await chat.retry(c.read(chatProvider).messages.last.id);
      expect(texts(c), ['Hello', 'Answer to Hello']);
      await settle();

      // Asking again replaces the answer in the database too.
      await chat.retry(c.read(chatProvider).messages.last.id);
      await settle();
      expect(store.rows[AthenaTable.messages], hasLength(2));
    });

    test('ratings are saved, and deleting removes everything', () async {
      final c = await start();
      final chat = c.read(chatProvider.notifier);
      await chat.send('Hello');
      final answer = c.read(chatProvider).messages.last;
      chat.rate(answer.id, true);
      await settle();
      expect(store.rows[AthenaTable.messages]![answer.id]!['feedback'], true);

      await chat.delete([c.read(chatProvider).chatId!]);
      await settle();
      expect(texts(c), isEmpty);
      expect(store.rows[AthenaTable.chats], isEmpty);
      expect(store.rows[AthenaTable.messages], isEmpty);
      expect(notes.notes.keys, isNot(contains('athena.chat.u1')));
    });

    test('titles are the first question, cut at a word', () {
      expect(
        ChatController.titleFor(' Can I\nbuy shoes? '),
        'Can I buy shoes?',
      );
      final long = ChatController.titleFor('budget ' * 20);
      expect(long.length, lessThanOrEqualTo(ChatController.titleLength + 3));
      expect(long, endsWith('budget...'));
    });
  });

  group('what Athena knows', () {
    test('she answers "remember that" herself, and is told later', () async {
      athena.error = StateError('the AI is not needed for this');
      final c = await start();
      await c
          .read(chatProvider.notifier)
          .send('Remember that my partner loves coffee');
      await settle();
      expect(texts(c).last, AppStrings.chatRemembered);
      expect(c.read(chatProvider).messages.first.remembered, isTrue);
      expect(store.memoryTexts, ['partner: My partner loves coffee']);
      expect(
        c.read(chatBudgetContextProvider),
        contains(
          'The user told you about their partner:\n- My partner loves coffee',
        ),
      );
    });

    test('a newer fact replaces the older one; repeats are ignored', () async {
      final c = await start();
      final memory = c.read(memoryProvider.notifier);
      expect(await memory.add(MemoryAbout.me, 'My payday is the 30th'), isTrue);
      expect(await memory.add(MemoryAbout.me, 'We rent a flat'), isTrue);
      expect(await memory.add(MemoryAbout.me, 'my payday is the 15th'), isTrue);
      expect(await memory.add(MemoryAbout.me, 'WE RENT A FLAT'), isFalse);
      await settle();
      expect(store.memoryTexts, [
        'me: We rent a flat',
        'me: my payday is the 15th',
      ]);

      final flat = c.read(memoryProvider).value!.first;
      await memory.edit(flat.id, 'We rent a house');
      await memory.forget(c.read(memoryProvider).value!.last.id);
      await settle();
      expect(store.memoryTexts, ['me: We rent a house']);
    });

    test('notes from another phone arrive', () async {
      var c = await start();
      await c.read(memoryProvider.notifier).add(MemoryAbout.me, 'I bike');
      await settle();
      c.dispose();
      store.rows[AthenaTable.memories]!['m2'] = {
        'id': 'm2',
        'about': 'me',
        'body': 'I cook',
        'created_at': '2099-01-01T00:00:00Z',
      };
      c = await start();
      await settle();
      expect(
        [for (final m in c.read(memoryProvider).value!) m.text],
        ['I bike', 'I cook'],
      );
    });
  });

  group('pages', () {
    Future<void> pump(WidgetTester tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final households = FakeHouseholdStore();
      households.addMember(
        households.create('u1', 'Home'),
        'u2',
        email: 'andrea@test.ph',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...fakeBackend(
              auth: FakeAuthRepository(signedIn: me),
              profiles: FakeProfileRepository()
                ..onboarded.add('u1')
                ..names['u1'] = 'Charles',
              households: households,
              initial: AppSession.ready,
              offline: FakeOfflineModel(isInstalled: true),
              athena: store,
              notes: notes,
            ),
            athenaChatRepositoryProvider.overrideWithValue(athena),
          ],
          child: const AthenaApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(AthenaAiButton));
      await tester.pumpAndSettle();
      expect(find.byType(AthenaChatScreen), findsOneWidget);
    }

    testWidgets('the history opens, switches to and deletes chats', (
      tester,
    ) async {
      final now = DateTime.now();
      store
        ..addChat('a', 'Shoes', now)
        ..addChat('b', 'Rent', now.subtract(const Duration(days: 40)));
      await pump(tester);
      expect(find.text('Answer to Shoes'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel(AppStrings.chatHistory));
      await tester.pumpAndSettle();
      expect(find.byType(ChatHistoryScreen), findsOneWidget);
      expect(find.text(AppStrings.today), findsOneWidget);
      expect(find.text(AppStrings.earlier), findsOneWidget);
      expect(find.text(AppStrings.yesterday), findsNothing);
      expect(find.textContaining(AppStrings.chatHistoryOpen), findsOneWidget);

      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();
      expect(find.byType(ChatHistoryScreen), findsNothing);
      expect(find.text('Answer to Rent'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel(AppStrings.chatHistory));
      await tester.pumpAndSettle();
      final bin = find.byTooltip('${AppStrings.chatHistoryDelete}: Shoes');
      await tester.tap(bin);
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.cancel));
      await tester.pumpAndSettle();
      expect(find.text('Shoes'), findsOneWidget);
      await tester.tap(bin);
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.delete));
      await tester.pumpAndSettle();
      expect(find.text('Shoes'), findsNothing);
      expect(store.rows[AthenaTable.chats]!.keys, ['b']);

      await tester.tap(find.text(AppStrings.chatHistoryDeleteAll));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.delete));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.chatHistoryEmpty), findsOneWidget);
      expect(store.rows[AthenaTable.chats], isEmpty);
      await tester.tap(find.text(AppStrings.chatHistoryStart));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.chatHelpQuestion), findsOneWidget);
    });

    testWidgets('after New chat, the last one is a tap away', (tester) async {
      store.addChat('a', 'Shoes', DateTime.now());
      await pump(tester);
      await tester.tap(find.text(AppStrings.chatNewChat));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.chatHelpQuestion), findsOneWidget);

      // The keyboard leaves no room for it; closing brings it back.
      tester.view.viewInsets = const FakeViewPadding(bottom: 336);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.chatContinue), findsNothing);
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.chatContinue));
      await tester.pumpAndSettle();
      expect(find.text('Answer to Shoes'), findsOneWidget);
    });

    testWidgets('a history that cannot load says so, and tries again', (
      tester,
    ) async {
      store.error = StateError('offline');
      await pump(tester);
      expect(find.text(AppStrings.chatHelpQuestion), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(AppStrings.chatHistory));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.chatHistoryFailed), findsOneWidget);
      store
        ..error = null
        ..addChat('a', 'Shoes', DateTime.now());
      await tester.tap(find.text(AppStrings.tryAgain));
      await tester.pumpAndSettle();
      expect(find.text('Shoes'), findsOneWidget);
    });

    testWidgets('What Athena knows: from the chat, then add, edit, delete', (
      tester,
    ) async {
      await pump(tester);
      await tester.enterText(
        find.byType(TextField),
        'Remember that my payday is the 15th',
      );
      await tester.pump();
      await tester.tap(find.bySemanticsLabel(AppStrings.chatSend));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.chatRemembered), findsOneWidget);
      await tester.tap(find.text(AppStrings.chatRemembersThis));
      await tester.pumpAndSettle();
      expect(find.byType(AthenaKnowsScreen), findsOneWidget);
      expect(find.text('My payday is the 15th'), findsOneWidget);
      expect(find.text(AppStrings.knowsPartner('andrea')), findsOneWidget);
      expect(find.text(AppStrings.knowsPartnerEmpty), findsOneWidget);

      await tester.tap(find.text(AppStrings.knowsAdd).last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, ' Loves  coffee ');
      await tester.pump();
      await tester.tap(find.text(AppStrings.knowsSave));
      await tester.pumpAndSettle();
      expect(find.text('Loves coffee'), findsOneWidget);
      expect(store.memoryTexts.last, 'partner: Loves coffee');

      await tester.tap(find.text('Loves coffee'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Loves tea');
      await tester.pump();
      await tester.tap(find.text(AppStrings.knowsSave));
      await tester.pumpAndSettle();
      expect(store.memoryTexts.last, 'partner: Loves tea');

      await tester.tap(
        find.byTooltip('${AppStrings.knowsForget}: My payday is the 15th'),
      );
      await tester.pumpAndSettle();
      expect(store.memoryTexts, ['partner: Loves tea']);
      expect(find.text(AppStrings.knowsYouEmpty), findsOneWidget);
    });
  });

  test('times read naturally', () {
    final now = DateTime(2026, 12, 25, 9);
    expect(chatTime(DateTime(2026, 12, 25, 0, 5), now: now), '12:05 AM');
    expect(chatTime(DateTime(2026, 12, 24, 15, 24), now: now), '3:24 PM');
    expect(chatTime(DateTime(2026, 12, 20, 12), now: now), 'Dec 20');
    expect(chatTime(DateTime(2025, 1, 2, 12), now: now), 'Jan 2, 2025');
    expect(daysAgo(DateTime(2026, 12, 24, 23, 59), now: now), 1);
  });
}
