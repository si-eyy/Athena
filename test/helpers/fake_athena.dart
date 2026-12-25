import 'package:athena/features/assistant/domain/athena_store.dart';
import 'package:athena/features/assistant/domain/chat_message.dart';

/// Athena's tables in memory. Mirrors the SQL: a new message moves its chat
/// up, and deleting a chat deletes its messages.
class FakeAthenaStore implements AthenaStore {
  final Map<AthenaTable, Map<String, Map<String, Object?>>> rows = {
    for (final t in AthenaTable.values) t: {},
  };

  /// Thrown by every call while set, like a phone without internet.
  Object? error;

  /// Every change that arrived, in order.
  final List<AthenaWrite> writes = [];

  void _check() {
    final e = error;
    if (e != null) throw e;
  }

  List<Map<String, Object?>> _sorted(AthenaTable table, String column) =>
      rows[table]!.values.toList()
        ..sort((a, b) => '${a[column]}'.compareTo('${b[column]}'));

  @override
  Future<List<ChatSummary>> chats() async {
    _check();
    return [
      for (final r in _sorted(AthenaTable.chats, 'updated_at').reversed)
        ChatSummary(
          id: r['id']! as String,
          title: r['title']! as String,
          updatedAt: DateTime.parse(r['updated_at']! as String),
        ),
    ];
  }

  @override
  Future<List<ChatMessage>> messages(String chatId) async {
    _check();
    return [
      for (final r in _sorted(AthenaTable.messages, 'created_at'))
        if (r['chat_id'] == chatId) ChatMessage.fromRow(r),
    ];
  }

  @override
  Future<List<AthenaMemory>> memories() async {
    _check();
    return [
      for (final r in _sorted(AthenaTable.memories, 'created_at'))
        AthenaMemory.fromRow(r),
    ];
  }

  @override
  Future<void> write(AthenaWrite change) async {
    _check();
    writes.add(change);
    final table = rows[change.table]!;
    if (change.delete) {
      table.remove(change.id);
      if (change.table == AthenaTable.chats) {
        rows[AthenaTable.messages]!.removeWhere(
          (_, r) => r['chat_id'] == change.id,
        );
      }
      return;
    }
    if (change.table == AthenaTable.messages) {
      final chat = rows[AthenaTable.chats]![change.row['chat_id']];
      if (chat == null) throw const AthenaWriteRefused('no such chat');
      chat['updated_at'] = change.row['created_at'];
    }
    table[change.id] = {...?table[change.id], ...change.row};
  }

  void addChat(String id, String title, DateTime time, {int messages = 2}) {
    rows[AthenaTable.chats]![id] = {
      'id': id,
      'title': title,
      'updated_at': time.toUtc().toIso8601String(),
    };
    for (var i = 0; i < messages; i++) {
      rows[AthenaTable.messages]!['$id-$i'] = {
        'id': '$id-$i',
        'chat_id': id,
        'from_athena': i.isOdd,
        'body': i.isOdd ? 'Answer to $title' : title,
        'created_at': time
            .toUtc()
            .subtract(Duration(minutes: messages - i))
            .toIso8601String(),
      };
    }
  }

  List<String> get memoryTexts => [
    for (final r in _sorted(AthenaTable.memories, 'created_at'))
      '${r['about']}: ${r['body']}',
  ];
}

/// This phone's notes. Hand the same one to a second app start to see what
/// survives closing the app.
class FakePhoneNotes implements PhoneNotes {
  final Map<String, String> notes = {};

  @override
  Future<String?> read(String name) async => notes[name];

  @override
  Future<void> write(String name, String text) async => notes[name] = text;

  @override
  Future<void> remove(String name) async => notes.remove(name);
}
