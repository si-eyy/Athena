import 'dart:async';

import 'package:athena/core/new_id.dart';
import 'package:athena/features/assistant/application/athena_archive.dart';
import 'package:athena/features/assistant/domain/athena_store.dart';
import 'package:athena/features/assistant/domain/memory_finder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What Athena knows about the user and their partner, oldest first. Kept in
/// the database, with a copy on the phone.
class MemoryController extends AsyncNotifier<List<AthenaMemory>> {
  AthenaArchive? _archive;
  var _edits = 0;

  @override
  Future<List<AthenaMemory>> build() async {
    final archive = _archive = ref.watch(athenaArchiveProvider);
    if (archive == null) return const [];
    final kept = await archive.keptMemories();
    if (kept == null) {
      final saved = await archive.memories();
      await archive.keepMemories(saved);
      return saved;
    }
    unawaited(_refresh(archive));
    return kept;
  }

  /// Picks up what was added on another phone.
  Future<void> _refresh(AthenaArchive archive) async {
    final edits = _edits;
    try {
      final saved = await archive.memories();
      if (!ref.mounted || _archive != archive) return;
      // Changed meanwhile, or not all sent yet: the phone knows better.
      if (edits != _edits || !archive.upToDate) return;
      state = AsyncData(saved);
      await archive.keepMemories(saved);
    } on Object {
      // No internet: the phone's copy will do.
    }
  }

  /// Adds a fact, in place of an older one about the same thing. False when
  /// she knew it already.
  Future<bool> add(MemoryAbout about, String text) async {
    final archive = _archive;
    final all = await _now();
    final same = text.toLowerCase();
    if (archive == null ||
        all.any((m) => m.about == about && m.text.toLowerCase() == same)) {
      return false;
    }
    final subject = memorySubject(text);
    final old = [
      if (subject != null)
        for (final m in all)
          if (m.about == about && memorySubject(m.text) == subject) m,
    ];
    final fact = AthenaMemory(
      id: newId(),
      about: about,
      text: text,
      createdAt: DateTime.now().toUtc(),
    );
    await _set(
      archive,
      [...all.where((m) => !old.contains(m)), fact],
      [
        for (final m in old) AthenaWrite.delete(AthenaTable.memories, m.id),
        AthenaWrite.save(AthenaTable.memories, fact.toRow()),
      ],
    );
    return true;
  }

  Future<void> edit(String id, String text) async {
    final archive = _archive;
    if (archive == null) return;
    final all = [
      for (final m in await _now())
        m.id == id
            ? AthenaMemory(
                id: id,
                about: m.about,
                text: text,
                createdAt: m.createdAt,
              )
            : m,
    ];
    await _set(archive, all, [
      for (final m in all)
        if (m.id == id) AthenaWrite.save(AthenaTable.memories, m.toRow()),
    ]);
  }

  Future<void> forget(String id) async {
    final archive = _archive;
    if (archive == null) return;
    await _set(
      archive,
      [
        for (final m in await _now())
          if (m.id != id) m,
      ],
      [AthenaWrite.delete(AthenaTable.memories, id)],
    );
  }

  /// The list once it has loaded; empty when it could not.
  Future<List<AthenaMemory>> _now() async {
    try {
      return await future;
    } on Object {
      return const [];
    }
  }

  Future<void> _set(
    AthenaArchive archive,
    List<AthenaMemory> all,
    List<AthenaWrite> changes,
  ) async {
    if (!ref.mounted) return;
    _edits++;
    state = AsyncData(all);
    await archive.keepMemories(all);
    unawaited(archive.save(changes));
  }
}

final memoryProvider =
    AsyncNotifierProvider<MemoryController, List<AthenaMemory>>(
      MemoryController.new,
      // The page has its own "Try again".
      retry: (_, _) => null,
    );
