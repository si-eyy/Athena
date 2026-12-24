import 'dart:async';

import 'package:athena/app.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/assistant/application/offline_model_controller.dart';
import 'package:athena/features/assistant/data/llama_offline_model.dart';
import 'package:athena/features/assistant/data/phone_chat_repository.dart';
import 'package:athena/features/assistant/domain/chat_message.dart';
import 'package:athena/features/assistant/domain/offline_model.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_ai_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:llamadart/llamadart.dart';

import '../helpers/fake_backend.dart';

const me = AuthUser(id: 'u1', email: 'c@test.ph');

ChatMessage _user(String text, {String id = 'u'}) =>
    ChatMessage(id: id, fromAthena: false, text: text);

ChatMessage _athena(String text, {bool failed = false}) =>
    ChatMessage(id: 'a', fromAthena: true, text: text, failed: failed);

void main() {
  group('offline prompt', () {
    test('instructions and totals first, then the conversation', () {
      final messages = LlamaOfflineModel.messagesFor([
        _athena('Hello!'), // Athena first: skipped, the model needs the user
        _user('Hi'),
        _athena("I couldn't answer just now.", failed: true),
        _user('How much is left?'),
      ], 'This month: spent 500');
      expect(messages.first.role, LlamaChatRole.system);
      expect(messages.first.content, contains('Athena'));
      expect(messages.first.content, contains('This month: spent 500'));
      // The failure line is dropped, so the two questions merge.
      expect(messages, hasLength(2));
      expect(messages.last.role, LlamaChatRole.user);
      expect(messages.last.content, 'Hi\n\nHow much is left?');
    });

    test('only the recent messages, each capped', () {
      final long = 'x' * 4000;
      final history = [
        for (var i = 0; i < 20; i++)
          i.isEven ? _user('q$i $long') : _athena('a$i'),
      ];
      final messages = LlamaOfflineModel.messagesFor(history, '');
      expect(messages.first.content, LlamaOfflineModel.systemPrompt);
      expect(messages.length - 1, LlamaOfflineModel.historyLimit);
      for (final m in messages.skip(1)) {
        expect(m.content.length, lessThanOrEqualTo(1500));
      }
    });
  });

  group('answers come from the phone', () {
    PhoneChatRepository repo(FakeOfflineModel model) =>
        PhoneChatRepository(model: model, context: () => 'totals');

    test('the model answers, with this month\'s totals', () async {
      final model = FakeOfflineModel(isInstalled: true);
      expect(await repo(model).reply([_user('Hi')]), 'Offline tip');
      expect(model.contexts, ['totals']);
    });

    test('not downloaded: says so, without running the model', () async {
      final model = FakeOfflineModel();
      await expectLater(
        repo(model).reply([_user('Hi')]),
        throwsA(isA<ChatModelMissing>()),
      );
      expect(model.contexts, isEmpty);
    });

    test('an empty answer is a failure, not a blank bubble', () async {
      final model = FakeOfflineModel(isInstalled: true)..answer = '';
      await expectLater(repo(model).reply([_user('Hi')]), throwsStateError);
    });
  });

  group('OfflineModelController', () {
    ProviderContainer container(OfflineModelService model) {
      final c = ProviderContainer(
        overrides: [offlineModelServiceProvider.overrideWithValue(model)],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('checks the phone, downloads with progress, removes', () async {
      final model = FakeOfflineModel();
      final c = container(model);
      final sub = c.listen(offlineModelProvider, (_, _) {});
      addTearDown(sub.close);
      expect(c.read(offlineModelProvider).stage, OfflineModelStage.checking);
      await Future<void>.delayed(Duration.zero);
      expect(
        c.read(offlineModelProvider).stage,
        OfflineModelStage.notInstalled,
      );

      c.read(offlineModelProvider.notifier).download();
      expect(c.read(offlineModelProvider).stage, OfflineModelStage.downloading);
      model.progress!.add(0.25);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(offlineModelProvider).fraction, 0.25);
      model.progress!.add(1);
      await model.progress!.close();
      await Future<void>.delayed(Duration.zero);
      expect(c.read(offlineModelProvider).ready, isTrue);

      model.isInstalled = true;
      await c.read(offlineModelProvider.notifier).remove();
      expect(model.isInstalled, isFalse);
      expect(
        c.read(offlineModelProvider).stage,
        OfflineModelStage.notInstalled,
      );
    });

    test('a stopped download can start again; a broken one fails', () async {
      final model = FakeOfflineModel();
      final c = container(model);
      final sub = c.listen(offlineModelProvider, (_, _) {});
      addTearDown(sub.close);
      await Future<void>.delayed(Duration.zero);
      final notifier = c.read(offlineModelProvider.notifier)..download();
      notifier.cancel();
      await Future<void>.delayed(Duration.zero);
      expect(model.cancelled, isTrue);
      expect(
        c.read(offlineModelProvider).stage,
        OfflineModelStage.notInstalled,
      );

      notifier.download();
      model.progress!.addError(Exception('checksum mismatch'));
      await model.progress!.close();
      await Future<void>.delayed(Duration.zero);
      expect(c.read(offlineModelProvider).stage, OfflineModelStage.failed);
    });

    test('the web build has no offline Athena', () {
      final c = container(FakeOfflineModel(supported: false));
      expect(c.read(offlineModelProvider).stage, OfflineModelStage.unsupported);
    });
  });

  group('chat screen', () {
    Future<FakeOfflineModel> pump(
      WidgetTester tester, {
      bool installed = false,
    }) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final profiles = FakeProfileRepository()
        ..onboarded.add('u1')
        ..names['u1'] = 'Charles';
      final model = FakeOfflineModel(isInstalled: installed);
      await tester.pumpWidget(
        ProviderScope(
          overrides: fakeBackend(
            auth: FakeAuthRepository(signedIn: me),
            profiles: profiles,
            initial: AppSession.ready,
            offline: model,
          ),
          child: const AthenaApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(AthenaAiButton));
      await tester.pumpAndSettle();
      return model;
    }

    testWidgets('not downloaded: sending asks for the download first', (
      tester,
    ) async {
      final model = await pump(tester);
      expect(find.text(AppStrings.chatGetAthena(533)), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Hi');
      await tester.pump();
      await tester.tap(find.bySemanticsLabel(AppStrings.chatSend));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.offlineIntro(533)), findsOneWidget);
      // The question waits in the box.
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Hi',
      );

      await tester.tap(find.text(AppStrings.offlineDownload(533)));
      await tester.pump();
      model.progress!.add(0.4);
      await tester.pump();
      expect(find.text('40%'), findsOneWidget);
      expect(find.text(AppStrings.offlineStop), findsOneWidget);

      model
        ..isInstalled = true
        ..progress!.add(1);
      unawaited(model.progress!.close());
      await tester.pump();
      expect(find.text(AppStrings.offlineReady), findsOneWidget);
      expect(find.text(AppStrings.offlineRemove(533)), findsOneWidget);
    });

    testWidgets('downloaded: Athena answers from the phone', (tester) async {
      await pump(tester, installed: true);
      expect(find.text(AppStrings.chatOnPhone), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Hi');
      await tester.pump();
      await tester.tap(find.bySemanticsLabel(AppStrings.chatSend));
      await tester.pumpAndSettle();
      expect(find.text('Offline tip'), findsOneWidget);
    });
  });
}
