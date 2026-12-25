import 'package:athena/features/assistant/domain/chat_message.dart';

/// One conversation in the history.
class ChatSummary {
  const ChatSummary({
    required this.id,
    required this.title,
    required this.updatedAt,
  });

  final String id;

  /// Its first question, shortened.
  final String title;
  final DateTime updatedAt;
}

/// Who a remembered fact is about.
enum MemoryAbout { me, partner }

/// Something the user told Athena, in their own words.
class AthenaMemory {
  const AthenaMemory({
    required this.id,
    required this.about,
    required this.text,
    required this.createdAt,
  });

  factory AthenaMemory.fromRow(Map<String, dynamic> row) => AthenaMemory(
    id: row['id'] as String,
    about: row['about'] == 'partner' ? MemoryAbout.partner : MemoryAbout.me,
    text: row['body'] as String,
    createdAt: DateTime.parse(row['created_at'] as String),
  );

  /// The database allows 300; this keeps her notes short.
  static const int maxLength = 200;

  final String id;
  final MemoryAbout about;
  final String text;
  final DateTime createdAt;

  Map<String, Object?> toRow() => {
    'id': id,
    'about': about.name,
    'body': text,
    'created_at': createdAt.toUtc().toIso8601String(),
  };
}

enum AthenaTable {
  chats('athena_chats'),
  messages('athena_messages'),
  memories('athena_memories');

  const AthenaTable(this.sqlName);

  final String sqlName;
}

/// One change to Athena's database: a row to save, or one to delete. Plain
/// data, so it can wait on the phone until there is internet.
class AthenaWrite {
  const AthenaWrite.save(this.table, this.row) : delete = false;

  AthenaWrite.delete(this.table, String id) : row = {'id': id}, delete = true;

  const AthenaWrite._(this.table, this.row, {required this.delete});

  factory AthenaWrite.fromJson(Map<String, dynamic> json) => AthenaWrite._(
    AthenaTable.values.byName(json['table'] as String),
    (json['row'] as Map).cast<String, Object?>(),
    delete: json['delete'] == true,
  );

  final AthenaTable table;
  final Map<String, Object?> row;
  final bool delete;

  String get id => row['id']! as String;

  Map<String, Object?> toJson() => {
    'table': table.name,
    'row': row,
    'delete': delete,
  };
}

/// The database will never accept this change, so there is no use in
/// trying it again.
class AthenaWriteRefused implements Exception {
  const AthenaWriteRefused(this.reason);

  final Object reason;

  @override
  String toString() => 'AthenaWriteRefused($reason)';
}

/// Athena's tables. Everything in them belongs to the signed-in user alone.
abstract interface class AthenaStore {
  /// Every conversation, newest first.
  Future<List<ChatSummary>> chats();

  /// The newest messages of a conversation, oldest first.
  Future<List<ChatMessage>> messages(String chatId);

  /// What she knows, oldest first.
  Future<List<AthenaMemory>> memories();

  /// Throws [AthenaWriteRefused] when it can never work.
  Future<void> write(AthenaWrite change);
}

/// A few short texts kept on this phone, by name.
abstract interface class PhoneNotes {
  Future<String?> read(String name);
  Future<void> write(String name, String text);
  Future<void> remove(String name);
}
