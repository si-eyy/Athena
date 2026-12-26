import 'dart:async';

import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/new_id.dart';
import 'package:athena/features/assistant/application/athena_archive.dart';
import 'package:athena/features/assistant/application/athena_memory.dart';
import 'package:athena/features/assistant/application/offline_model_controller.dart';
import 'package:athena/features/assistant/data/phone_chat_repository.dart';
import 'package:athena/features/assistant/domain/athena_store.dart';
import 'package:athena/features/assistant/domain/chat_context.dart';
import 'package:athena/features/assistant/domain/chat_message.dart';
import 'package:athena/features/assistant/domain/memory_finder.dart';
import 'package:athena/features/home/application/money_mood.dart';
import 'package:athena/features/home/domain/empty_engine_data.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/household/domain/household.dart';
import 'package:athena/features/profile/application/my_profile.dart';
import 'package:athena/features/transactions/application/money_controller.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The other person in the household, or null.
final partnerProvider = Provider<HouseholdMember?>((ref) {
  final me = ref.watch(currentUserIdProvider);
  final members = ref.watch(householdProvider).value?.members ?? const [];
  return members.where((m) => m.userId != me).firstOrNull;
});

/// What Athena is told with each question: this month's totals in the scope
/// Home shows, who the partner is and what each of you spent together, and
/// what the user has told her.
final chatBudgetContextProvider = Provider<String>((ref) {
  final data = ref.watch(engineDataProvider);
  final profile = ref.watch(myProfileProvider).value;
  final partner = ref.watch(partnerProvider);
  final name = profile?.displayName ?? '';
  final summary = homeSummary(data, ref.watch(effectiveScopeProvider));
  return chatBudgetContext(
    summary: summary,
    currency: currencyFor(profile?.currencyCode ?? kPhp.code),
    categoryNames: ref.watch(categoryNamesProvider),
    today: data.anchor,
    name: name,
    hasPartner: partner != null,
    partnerName: partner?.label ?? '',
    together: partner == null
        ? const []
        : [
            for (final m in periodStats(
              data,
              PeriodType.monthly,
              Scope.ours,
            ).members)
              (
                name: m.memberId == partner.userId
                    ? partner.label
                    : name.trim().isEmpty
                    ? 'The user'
                    : name.trim(),
                spent: m.spent,
              ),
          ],
    memories: ref.watch(memoryProvider).value ?? const [],
    lowBalance:
        MoneyMood.of(summary) != MoneyMood.fine &&
        summary.savings.money < kLowBalance,
  );
});

/// Where Athena's answers come from: the model on this phone. Tests
/// override it with a fake.
final athenaChatRepositoryProvider = Provider<AthenaChatRepository>(
  (ref) => PhoneChatRepository(
    model: ref.watch(offlineModelServiceProvider),
    context: () => ref.read(chatBudgetContextProvider),
  ),
);

/// The history, newest first. Loads afresh each time it is shown.
final chatListProvider = FutureProvider.autoDispose<List<ChatSummary>>(
  (ref) async => await ref.watch(athenaArchiveProvider)?.chats() ?? const [],
  // The page has its own "Try again".
  retry: (_, _) => null,
);

/// The conversation and whether Athena is typing.
class ChatState {
  const ChatState({
    this.chatId,
    this.messages = const [],
    this.typing = false,
    this.opening = false,
  });

  /// Null until the first message of a new chat.
  final String? chatId;
  final List<ChatMessage> messages;
  final bool typing;

  /// Looking for the chat the user had last.
  final bool opening;

  ChatState copyWith({List<ChatMessage>? messages, bool? typing}) => ChatState(
    chatId: chatId,
    messages: messages ?? this.messages,
    typing: typing ?? this.typing,
  );
}

class ChatController extends Notifier<ChatState> {
  /// Goes up whenever another conversation takes over the screen, so that
  /// nothing still loading for the one before lands in it.
  var _turn = 0;
  AthenaArchive? _archive;
  DateTime _last = DateTime.utc(0);

  /// Longest title, cut at a word.
  static const int titleLength = 60;

  @override
  ChatState build() {
    // Another account has its own conversations.
    final archive = _archive = ref.watch(athenaArchiveProvider);
    _turn++;
    if (archive == null) return const ChatState();
    ref.listen(memoryProvider, (_, _) {});
    unawaited(_reopen(archive, _turn));
    return const ChatState(opening: true);
  }

  AthenaChatRepository get _repo => ref.read(athenaChatRepositoryProvider);

  /// Carries on where the user left off.
  Future<void> _reopen(AthenaArchive archive, int turn) async {
    SavedChat? chat;
    try {
      chat = await archive.recentChat();
    } on Object {
      // No internet and nothing kept on the phone: start afresh.
    }
    if (!ref.mounted || turn != _turn) return;
    _show(chat);
  }

  void _show(SavedChat? chat) {
    _turn++;
    if (chat == null) {
      state = const ChatState();
      return;
    }
    state = ChatState(
      chatId: chat.id,
      messages: [
        ...chat.messages,
        // The app was closed before she answered: offer to ask again.
        if (chat.messages.isNotEmpty && !chat.messages.last.fromAthena)
          _message(AppStrings.chatUnanswered, fromAthena: true, failed: true),
      ],
    );
  }

  /// Each message is a little later than the one before, whatever the
  /// phone's clock does, so they always come back in order.
  ChatMessage _message(
    String text, {
    required bool fromAthena,
    bool failed = false,
    String? detail,
    bool remembered = false,
  }) {
    var now = DateTime.now().toUtc();
    final before = state.messages.lastOrNull?.createdAt;
    if (before != null && before.isAfter(_last)) _last = before;
    if (!now.isAfter(_last)) now = _last.add(const Duration(milliseconds: 1));
    _last = now;
    return ChatMessage(
      id: newId(),
      fromAthena: fromAthena,
      text: text,
      createdAt: now,
      failed: failed,
      detail: detail,
      remembered: remembered,
    );
  }

  /// Keeps the chat on the phone, and [changes] in the database.
  void _save(List<AthenaWrite> changes) {
    final archive = _archive;
    final id = state.chatId;
    if (archive == null || id == null) return;
    unawaited(archive.keepChat(SavedChat(id: id, messages: state.messages)));
    if (changes.isNotEmpty) unawaited(archive.save(changes));
  }

  AthenaWrite _write(ChatMessage m) => AthenaWrite.save(AthenaTable.messages, {
    ...m.toRow(),
    'chat_id': state.chatId,
  });

  /// Sends [text] and waits for Athena's answer.
  Future<void> send(String text) async {
    final message = text.trim();
    if (message.isEmpty || state.typing) return;
    _turn++;
    final turn = _turn;
    final found = findMemories(
      message,
      partnerName: ref.read(partnerProvider)?.displayName ?? '',
    );
    final question = _message(
      message,
      fromAthena: false,
      remembered: found.facts.isNotEmpty,
    );
    final isNew = state.chatId == null;
    final id = state.chatId ?? newId();
    state = ChatState(
      chatId: id,
      messages: [...state.messages, question],
      typing: true,
    );
    final started = question.createdAt!.toIso8601String();
    _save([
      if (isNew)
        AthenaWrite.save(AthenaTable.chats, {
          'id': id,
          'title': titleFor(message),
          'created_at': started,
          'updated_at': started,
        }),
      _write(question),
    ]);
    unawaited(_remember(found.facts));
    if (found.onlyThat) {
      _add(_message(AppStrings.chatRemembered, fromAthena: true));
      return;
    }
    await _answer(turn);
  }

  Future<void> _remember(List<({MemoryAbout about, String text})> facts) async {
    for (final f in facts) {
      if (!ref.mounted) return;
      await ref.read(memoryProvider.notifier).add(f.about, f.text);
    }
  }

  /// Asks again for the answer at [id], the last one.
  Future<void> retry(String id) async {
    if (state.typing || state.messages.lastOrNull?.id != id) return;
    final old = state.messages.last;
    state = ChatState(
      chatId: state.chatId,
      messages: state.messages.sublist(0, state.messages.length - 1),
      typing: true,
    );
    _save([if (!old.failed) AthenaWrite.delete(AthenaTable.messages, old.id)]);
    await _answer(++_turn);
  }

  void rate(String id, bool? helpful) {
    ChatMessage? rated;
    state = state.copyWith(
      messages: [
        for (final m in state.messages)
          m.id == id ? rated = m.withFeedback(helpful) : m,
      ],
    );
    if (rated != null) _save([if (!rated.failed) _write(rated)]);
  }

  /// Starts a new chat. This one stays in the history.
  void clear() {
    if (state.typing) return;
    _show(null);
    unawaited(_archive?.keepChat(null));
  }

  /// Opens a chat from the history. Throws when it could not be loaded.
  Future<void> open(String id) async {
    final archive = _archive;
    if (state.typing || archive == null || id == state.chatId) return;
    final turn = ++_turn;
    final chat = await archive.chat(id);
    if (!ref.mounted || turn != _turn) return;
    _show(chat);
    _save(const []);
  }

  /// Deletes chats for good, from the database and this phone.
  Future<void> delete(List<String> ids) async {
    if (ids.contains(state.chatId)) clear();
    await _archive?.save([
      for (final id in ids) AthenaWrite.delete(AthenaTable.chats, id),
    ]);
  }

  Future<void> _answer(int turn) async {
    try {
      // Usually there already: it starts loading with the chat.
      await ref.read(memoryProvider.future);
    } on Object {
      // She answers without it.
    }
    if (!ref.mounted || turn != _turn) return;
    ChatMessage answer;
    try {
      answer = _message(await _repo.reply(state.messages), fromAthena: true);
    } on ChatModelMissing {
      answer = _message(
        AppStrings.chatNotDownloaded,
        fromAthena: true,
        failed: true,
      );
    } on Object catch (e) {
      answer = _message(
        AppStrings.chatFailed,
        fromAthena: true,
        failed: true,
        detail: '$e',
      );
    }
    if (!ref.mounted || turn != _turn) return;
    _add(answer);
  }

  void _add(ChatMessage answer) {
    state = state.copyWith(
      typing: false,
      messages: [...state.messages, answer],
    );
    _save([if (!answer.failed) _write(answer)]);
  }

  /// The start of the first question, for the history.
  static String titleFor(String question) {
    final line = question.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (line.length <= titleLength) return line;
    final cut = line.substring(0, titleLength);
    final space = cut.lastIndexOf(' ');
    return '${space > titleLength ~/ 2 ? cut.substring(0, space) : cut}...';
  }
}

final chatProvider = NotifierProvider<ChatController, ChatState>(
  ChatController.new,
);
