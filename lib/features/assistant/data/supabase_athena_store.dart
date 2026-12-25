import 'package:athena/core/supabase/fresh_session.dart';
import 'package:athena/features/assistant/domain/athena_store.dart';
import 'package:athena/features/assistant/domain/chat_message.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// [AthenaStore] on the athena_ tables. Row Level Security returns only the
/// signed-in user's rows, and user_id defaults to auth.uid().
class SupabaseAthenaStore implements AthenaStore {
  SupabaseAthenaStore(this._db);

  final SupabaseClient _db;

  static const int _chatLimit = 200;
  static const int _messageLimit = 200;
  static const int _memoryLimit = 200;

  @override
  Future<List<ChatSummary>> chats() async {
    final rows = await withFreshSession(
      _db,
      () => _db
          .from(AthenaTable.chats.sqlName)
          .select('id, title, updated_at')
          .order('updated_at', ascending: false)
          .limit(_chatLimit),
    );
    return [
      for (final r in rows)
        ChatSummary(
          id: r['id'] as String,
          title: r['title'] as String,
          updatedAt: DateTime.parse(r['updated_at'] as String),
        ),
    ];
  }

  @override
  Future<List<ChatMessage>> messages(String chatId) async {
    final rows = await withFreshSession(
      _db,
      () => _db
          .from(AthenaTable.messages.sqlName)
          .select('id, from_athena, body, feedback, created_at')
          .eq('chat_id', chatId)
          .order('created_at', ascending: false)
          .limit(_messageLimit),
    );
    return [for (final r in rows.reversed) ChatMessage.fromRow(r)];
  }

  @override
  Future<List<AthenaMemory>> memories() async {
    final rows = await withFreshSession(
      _db,
      () => _db
          .from(AthenaTable.memories.sqlName)
          .select('id, about, body, created_at')
          .order('created_at', ascending: false)
          .limit(_memoryLimit),
    );
    return [for (final r in rows.reversed) AthenaMemory.fromRow(r)];
  }

  @override
  Future<void> write(AthenaWrite change) async {
    try {
      await withFreshSession(_db, () async {
        final table = _db.from(change.table.sqlName);
        if (change.delete) {
          await table.delete().eq('id', change.id);
        } else {
          await table.upsert(change.row);
        }
      });
    } on PostgrestException catch (e) {
      if (_never(e)) throw AthenaWriteRefused(e);
      rethrow;
    }
  }

  /// Bad data, a chat that has since been deleted, or a row that is not
  /// this user's. A missing table or grant is not here: once the migration
  /// has run, the same change goes through.
  static bool _never(PostgrestException e) {
    final code = e.code ?? '';
    // PostgreSQL's classes 22 (data exception) and 23 (constraint).
    return RegExp(r'^2[23][0-9A-Z]{3}$').hasMatch(code) ||
        (code == '42501' && e.message.contains('row-level security'));
  }
}

/// [PhoneNotes] in the app's private settings, where the sign-in is also
/// kept.
class SettingsPhoneNotes implements PhoneNotes {
  final _storage = SharedPreferencesGotrueAsyncStorage();

  @override
  Future<String?> read(String name) => _storage.getItem(key: name);

  @override
  Future<void> write(String name, String text) =>
      _storage.setItem(key: name, value: text);

  @override
  Future<void> remove(String name) => _storage.removeItem(key: name);
}
