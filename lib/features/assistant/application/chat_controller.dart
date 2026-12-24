import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/assistant/application/offline_model_controller.dart';
import 'package:athena/features/assistant/data/phone_chat_repository.dart';
import 'package:athena/features/assistant/domain/chat_context.dart';
import 'package:athena/features/assistant/domain/chat_message.dart';
import 'package:athena/features/home/domain/empty_engine_data.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/profile/application/my_profile.dart';
import 'package:athena/features/transactions/application/money_controller.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// This month's totals as Athena is told them, in the scope Home shows.
final chatBudgetContextProvider = Provider<String>((ref) {
  final data = ref.watch(engineDataProvider);
  final profile = ref.watch(myProfileProvider).value;
  return chatBudgetContext(
    summary: homeSummary(data, ref.watch(effectiveScopeProvider)),
    currency: currencyFor(profile?.currencyCode ?? kPhp.code),
    categoryNames: ref.watch(categoryNamesProvider),
    today: data.anchor,
    name: profile?.displayName ?? '',
    hasPartner: ref.watch(householdProvider).value?.hasPartner ?? false,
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

/// The conversation and whether Athena is typing.
class ChatState {
  const ChatState({this.messages = const [], this.typing = false});

  final List<ChatMessage> messages;
  final bool typing;

  ChatState copyWith({List<ChatMessage>? messages, bool? typing}) => ChatState(
    messages: messages ?? this.messages,
    typing: typing ?? this.typing,
  );
}

class ChatController extends Notifier<ChatState> {
  var _next = 0;

  @override
  ChatState build() {
    // A new account starts a new conversation.
    ref.watch(currentUserIdProvider);
    return const ChatState();
  }

  AthenaChatRepository get _repo => ref.read(athenaChatRepositoryProvider);

  String _id() => 'm${_next++}';

  /// Sends [text] and waits for Athena's answer.
  Future<void> send(String text) async {
    final message = text.trim();
    if (message.isEmpty || state.typing) return;
    state = state.copyWith(
      messages: [
        ...state.messages,
        ChatMessage(id: _id(), fromAthena: false, text: message),
      ],
    );
    await _answer(state.messages);
  }

  /// Asks again for the answer at [id].
  Future<void> retry(String id) async {
    if (state.typing) return;
    final i = state.messages.indexWhere((m) => m.id == id);
    if (i < 0) return;
    final history = state.messages.sublist(0, i);
    state = state.copyWith(messages: history);
    await _answer(history);
  }

  void rate(String id, bool? helpful) {
    state = state.copyWith(
      messages: [
        for (final m in state.messages)
          m.id == id ? m.withFeedback(helpful) : m,
      ],
    );
  }

  /// Starts over.
  void clear() {
    if (state.typing) return;
    state = state.copyWith(messages: const []);
  }

  Future<void> _answer(List<ChatMessage> history) async {
    state = state.copyWith(typing: true);
    String text;
    var failed = false;
    try {
      text = await _repo.reply(history);
    } on ChatModelMissing {
      text = AppStrings.chatNotDownloaded;
      failed = true;
    } on Object {
      text = AppStrings.chatFailed;
      failed = true;
    }
    if (!ref.mounted) return;
    state = state.copyWith(
      typing: false,
      messages: [
        ...state.messages,
        ChatMessage(id: _id(), fromAthena: true, text: text, failed: failed),
      ],
    );
  }
}

final chatProvider = NotifierProvider<ChatController, ChatState>(
  ChatController.new,
);
