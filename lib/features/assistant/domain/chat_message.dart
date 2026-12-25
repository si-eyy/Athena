/// One line of the Athena chat.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.fromAthena,
    required this.text,
    this.createdAt,
    this.feedback,
    this.failed = false,
    this.detail,
    this.remembered = false,
  });

  /// From a row of athena_messages, or from [toJson].
  factory ChatMessage.fromRow(Map<String, dynamic> row) => ChatMessage(
    id: row['id'] as String,
    fromAthena: row['from_athena'] as bool,
    text: row['body'] as String,
    createdAt: DateTime.tryParse('${row['created_at']}'),
    feedback: row['feedback'] as bool?,
    failed: row['failed'] == true,
    detail: row['detail'] as String?,
    remembered: row['remembered'] == true,
  );

  /// The longest text athena_messages takes.
  static const int maxLength = 8000;

  final String id;
  final bool fromAthena;
  final String text;
  final DateTime? createdAt;

  /// The user's rating of one of Athena's answers: true helpful, false not,
  /// null unrated.
  final bool? feedback;

  /// The app's own "I couldn't answer" line in Athena's place, not an AI
  /// answer. It is not sent back to the AI, nor saved in the database.
  final bool failed;

  /// Why it failed, in the phone's own words; only shown when asked for.
  final String? detail;

  /// Athena added something from this message to what she knows.
  final bool remembered;

  ChatMessage withFeedback(bool? value) => ChatMessage(
    id: id,
    fromAthena: fromAthena,
    text: text,
    createdAt: createdAt,
    feedback: value,
    failed: failed,
    detail: detail,
    remembered: remembered,
  );

  /// The columns athena_messages has, apart from the chat's id.
  Map<String, Object?> toRow() => {
    'id': id,
    'from_athena': fromAthena,
    'body': text.length > maxLength ? text.substring(0, maxLength) : text,
    'feedback': feedback,
    if (createdAt != null) 'created_at': createdAt!.toUtc().toIso8601String(),
  };

  /// Everything, for the copy kept on the phone.
  Map<String, Object?> toJson() => {
    ...toRow(),
    if (failed) 'failed': true,
    if (detail != null) 'detail': detail,
    if (remembered) 'remembered': true,
  };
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
