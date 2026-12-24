/// One line of the Athena chat.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.fromAthena,
    required this.text,
    this.feedback,
    this.failed = false,
  });

  final String id;
  final bool fromAthena;
  final String text;

  /// The user's rating of one of Athena's answers: true helpful, false not,
  /// null unrated.
  final bool? feedback;

  /// The app's own "I couldn't answer" line in Athena's place, not an AI
  /// answer. It is not sent back to the AI.
  final bool failed;

  ChatMessage withFeedback(bool? value) => ChatMessage(
    id: id,
    fromAthena: fromAthena,
    text: text,
    feedback: value,
    failed: failed,
  );
}

/// Athena is not downloaded to this phone yet (or cannot run here).
class ChatModelMissing implements Exception {
  const ChatModelMissing();
}

/// Where Athena's answers come from.
abstract interface class AthenaChatRepository {
  /// Athena's answer to the last user message in [history]. Throws
  /// [ChatModelMissing] when she is not on this phone.
  Future<String> reply(List<ChatMessage> history);
}
