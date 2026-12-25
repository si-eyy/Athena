import 'dart:async';
import 'dart:convert';

import 'package:athena/core/supabase/backend_providers.dart';
import 'package:athena/features/assistant/domain/athena_store.dart';
import 'package:athena/features/assistant/domain/chat_message.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A conversation with its messages.
class SavedChat {
  const SavedChat({required this.id, required this.messages});

  final String id;
  final List<ChatMessage> messages;
}

/// Everything Athena keeps for one user. The database is the lasting copy;
/// the phone keeps the open chat, what she knows, and any changes that
/// could not be sent yet, so she also works without internet.
class AthenaArchive {
  AthenaArchive({
    required this.userId,
    required AthenaStore store,
    required PhoneNotes notes,
  }) : _store = store,
       _notes = notes;

  final String userId;
  final AthenaStore _store;
  final PhoneNotes _notes;

  static const Duration timeout = Duration(seconds: 10);

  /// Messages of the open chat kept on the phone.
  static const int keptMessages = 200;

  String get _chatNote => 'athena.chat.$userId';
  String get _memoryNote => 'athena.memories.$userId';
  String get _waitingNote => 'athena.waiting.$userId';

  final List<AthenaWrite> _waiting = [];
  Future<void>? _reading;
  Future<void>? _sending;
  var _closed = false;

  /// The user signed out: what is waiting stays on the phone.
  void close() => _closed = true;

  // --- Changes on their way to the database ---

  /// Saves [changes] in the database, now or once there is internet.
  Future<void> save(List<AthenaWrite> changes) async {
    await (_reading ??= _readWaiting());
    _waiting.addAll([
      for (final c in changes)
        // Says whose row it is, so that it can never end up in the account
        // of someone who signs in on this phone meanwhile.
        c.delete ? c : AthenaWrite.save(c.table, {...c.row, 'user_id': userId}),
    ]);
    await _keepWaiting();
    await send();
  }

  /// Sends what is waiting, in order. Stops at the first change that cannot
  /// go through now; the rest stays on the phone for next time.
  Future<void> send() => _sending ??= _send();

  Future<void> _send() async {
    try {
      await (_reading ??= _readWaiting());
      while (_waiting.isNotEmpty && !_closed) {
        final change = _waiting.first;
        try {
          await _store.write(change).timeout(timeout);
        } on AthenaWriteRefused {
          // It never will: drop it, or it would hold up all the others.
        } on Object {
          return;
        }
        _waiting.remove(change);
        await _keepWaiting();
      }
    } finally {
      _sending = null;
    }
  }

  /// Nothing is waiting, so the database is up to date.
  bool get upToDate => _waiting.isEmpty;

  Future<void> _readWaiting() async {
    final kept = await _read(
      _waitingNote,
      (json) => [
        for (final j in json as List)
          AthenaWrite.fromJson(j as Map<String, dynamic>),
      ],
    );
    _waiting.insertAll(0, kept ?? const []);
  }

  Future<void> _keepWaiting() => _waiting.isEmpty
      ? _notes.remove(_waitingNote)
      : _write(_waitingNote, [for (final w in _waiting) w.toJson()]);

  // --- Chats ---

  Future<List<ChatSummary>> chats() async {
    await send();
    return _store.chats().timeout(timeout);
  }

  Future<SavedChat> chat(String id) async =>
      SavedChat(id: id, messages: await _store.messages(id).timeout(timeout));

  /// The chat to open with: the one left open on this phone, else (on a new
  /// phone, or after "New chat") the newest in the database.
  Future<SavedChat?> recentChat() async {
    final kept = await _read(
      _chatNote,
      (json) => SavedChat(
        id: (json as Map)['id'] as String,
        messages: [
          for (final m in json['messages'] as List)
            ChatMessage.fromRow(m as Map<String, dynamic>),
        ],
      ),
    );
    if (kept != null) return kept;
    final newest = (await chats()).firstOrNull;
    return newest == null ? null : chat(newest.id);
  }

  /// Keeps the open chat on the phone, or forgets it (null).
  Future<void> keepChat(SavedChat? chat) {
    if (chat == null) return _notes.remove(_chatNote);
    final all = chat.messages;
    final from = all.length > keptMessages ? all.length - keptMessages : 0;
    return _write(_chatNote, {
      'id': chat.id,
      'messages': [for (final m in all.skip(from)) m.toJson()],
    });
  }

  // --- What Athena knows ---

  /// The copy on this phone, or null when there is none yet.
  Future<List<AthenaMemory>?> keptMemories() => _read(
    _memoryNote,
    (json) => [
      for (final m in json as List)
        AthenaMemory.fromRow(m as Map<String, dynamic>),
    ],
  );

  Future<void> keepMemories(List<AthenaMemory> all) =>
      _write(_memoryNote, [for (final m in all) m.toRow()]);

  Future<List<AthenaMemory>> memories() async {
    await send();
    return _store.memories().timeout(timeout);
  }

  // --- Notes on the phone ---

  /// Null when there is no such note, or it cannot be read.
  Future<T?> _read<T>(String name, T Function(Object? json) parse) async {
    try {
      final text = await _notes.read(name);
      return text == null ? null : parse(jsonDecode(text));
    } on Object {
      return null;
    }
  }

  Future<void> _write(String name, Object json) async {
    try {
      await _notes.write(name, jsonEncode(json));
    } on Object {
      // A full phone: the database still has it.
    }
  }
}

/// The signed-in user's archive, or null when signed out.
final athenaArchiveProvider = Provider<AthenaArchive?>((ref) {
  final me = ref.watch(currentUserIdProvider);
  if (me == null) return null;
  final archive = AthenaArchive(
    userId: me,
    store: ref.watch(athenaStoreProvider),
    notes: ref.watch(phoneNotesProvider),
  );
  ref.onDispose(archive.close);
  // Whatever was left from last time.
  unawaited(archive.send());
  return archive;
});
