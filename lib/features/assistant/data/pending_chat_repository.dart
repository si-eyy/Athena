import 'package:athena/features/assistant/domain/chat_message.dart';
import 'package:athena/l10n/app_strings.dart';

/// Stands in until the AI server function exists: Athena says she is not
/// connected yet, so no answer is ever made up.
class PendingChatRepository implements AthenaChatRepository {
  const PendingChatRepository({this.delay = const Duration(milliseconds: 900)});

  final Duration delay;

  @override
  Future<String> reply(List<ChatMessage> history) async {
    await Future<void>.delayed(delay);
    return AppStrings.chatNotConnected;
  }
}
