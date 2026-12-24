import 'package:athena/features/assistant/domain/chat_message.dart';
import 'package:athena/features/assistant/domain/offline_model.dart';

/// Athena's answers, worked out on the phone by the downloaded model. Free
/// and private: nothing typed leaves the phone, and no internet is needed.
class PhoneChatRepository implements AthenaChatRepository {
  PhoneChatRepository({required this.model, required this.context});

  final OfflineModelService model;

  /// This month's totals.
  final String Function() context;

  @override
  Future<String> reply(List<ChatMessage> history) async {
    if (!await model.installed()) throw const ChatModelMissing();
    final text = await model.reply(history, context());
    if (text.isEmpty) throw StateError('Athena gave an empty answer.');
    return text;
  }
}
