import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/assistant/data/pending_chat_repository.dart';
import 'package:athena/features/assistant/domain/chat_message.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where Athena's answers come from. Swapped for the AI server function in
/// the next step.
final athenaChatRepositoryProvider = Provider<AthenaChatRepository>(
  (ref) => const PendingChatRepository(),
);

/// The conversation, whether Athena is typing, and today's messages left.
class ChatState {
  const ChatState({
    this.messages = const [],
    this.typing = false,
    this.sentToday = 0,
  });

  final List<ChatMessage> messages;
  final bool typing;
  final int sentToday;

  int get left => (ChatController.dailyLimit - sentToday).clamp(0, 999);

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? typing,
    int? sentToday,
  }) => ChatState(
    messages: messages ?? this.messages,
    typing: typing ?? this.typing,
    sentToday: sentToday ?? this.sentToday,
  );
}

class ChatController extends Notifier<ChatState> {
  /// Messages a user may send a day. The server will enforce its own limit.
  static const int dailyLimit = 20;

  var _next = 0;
  DateTime _day = DateTime.now();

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
    final now = DateTime.now();
    if (now.day != _day.day || now.month != _day.month) {
      _day = now;
      state = state.copyWith(sentToday: 0);
    }
    if (state.left == 0) return;
    state = state.copyWith(
      messages: [
        ...state.messages,
        ChatMessage(id: _id(), fromAthena: false, text: message),
      ],
      sentToday: state.sentToday + 1,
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

  /// Starts over; today's count stays.
  void clear() {
    if (state.typing) return;
    state = state.copyWith(messages: const []);
  }

  Future<void> _answer(List<ChatMessage> history) async {
    state = state.copyWith(typing: true);
    String text;
    try {
      text = await _repo.reply(history);
    } on Object {
      text = AppStrings.chatFailed;
    }
    if (!ref.mounted) return;
    state = state.copyWith(
      typing: false,
      messages: [
        ...state.messages,
        ChatMessage(id: _id(), fromAthena: true, text: text),
      ],
    );
  }
}

final chatProvider = NotifierProvider<ChatController, ChatState>(
  ChatController.new,
);
