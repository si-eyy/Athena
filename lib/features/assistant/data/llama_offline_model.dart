import 'dart:async';

import 'package:athena/features/assistant/domain/chat_message.dart';
import 'package:athena/features/assistant/domain/offline_model.dart';
import 'package:flutter/foundation.dart';
import 'package:llamadart/llamadart.dart';

/// Athena's AI: Qwen3.5-0.8B (Apache-2.0) running on the phone with
/// llama.cpp through llamadart. The file is downloaded once into the app's
/// private cache and checked against its SHA-256 before use.
class LlamaOfflineModel implements OfflineModelService {
  LlamaOfflineModel({ModelDownloadManager? manager}) : _custom = manager;

  /// The exact file, from Hugging Face. The checksum pins it: a changed or
  /// damaged file is rejected.
  static final ModelSource source = ModelSource.parse(
    'hf://unsloth/Qwen3.5-0.8B-GGUF/Qwen3.5-0.8B-Q4_K_M.gguf',
  );
  static const String sha256 =
      'bd258782e35f7f458f8aced1adc053e6e92e89bc735ba3be89d38a06121dc517';
  static const int fileBytes = 532517120;

  /// How long the model stays in memory after an answer (about 0.7 GB).
  static const Duration keepLoaded = Duration(minutes: 3);

  /// Messages of the conversation the model sees, newest last.
  static const int historyLimit = 8;
  static const int messageChars = 1500;

  /// Qwen's recommended non-thinking settings, with a short answer cap.
  static const GenerationParams generation = GenerationParams(
    maxTokens: 400,
    temp: 0.7,
    topP: 0.8,
    topK: 20,
    minP: 0,
    presencePenalty: 1.5,
    penalty: 1,
  );

  static const String systemPrompt =
      'You are Athena, the friendly budgeting assistant in the Athena BT '
      'household budgeting app. You run on the user\'s phone.\n'
      'Help only with budgeting, saving, bills and spending habits. If asked '
      'about anything else, say kindly that you can only help with '
      'budgeting.\n'
      'Answer in 2 to 4 short sentences or a few short bullet points, in '
      'plain text without headings or bold. Use the user\'s figures and '
      'currency below when they help; never invent numbers that are not '
      'given.\n'
      'You give general tips, not professional financial, tax, legal or '
      'investment advice.';

  final ModelDownloadManager? _custom;

  /// Made on first use, so the web build never creates it.
  late final ModelDownloadManager _manager =
      _custom ?? DefaultModelDownloadManager.auto();
  ModelDownloadController? _download;
  Future<LlamaEngine>? _engine;
  Timer? _unload;

  @override
  bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  int get sizeBytes => fileBytes;

  Future<ModelCacheEntry?> _cached() async {
    if (!supported) return null;
    try {
      // Cache only: no network. A missing or short file is a cache miss.
      return await _manager.ensureModel(
        source,
        options: ModelLoadOptions(cachePolicy: ModelCachePolicy.cacheOnly),
      );
    } on Object {
      return null;
    }
  }

  @override
  Future<bool> installed() async => supported && await _cached() != null;

  @override
  Stream<double?> download() {
    if (!supported) {
      return Stream.error(UnsupportedError('Offline Athena is phone-only.'));
    }
    final out = StreamController<double?>();
    final controller = ModelDownloadController(manager: _manager);
    _download = controller;
    final sub = controller.snapshots.listen((s) {
      if (s.stage == ModelDownloadTaskStage.downloading) out.add(s.fraction);
    });
    controller
        .start(source, options: ModelLoadOptions(sha256: sha256))
        .then<void>(
          (_) => out.add(1),
          onError: (Object e, StackTrace st) => out.addError(e, st),
        )
        .whenComplete(() async {
          await sub.cancel();
          await controller.dispose();
          if (identical(_download, controller)) _download = null;
          await out.close();
        });
    return out.stream;
  }

  @override
  void cancelDownload() => _download?.cancel();

  @override
  Future<void> remove() async {
    await _release();
    if (!supported) return;
    for (final e in await _manager.list()) {
      if (e.sourceCanonicalKey == source.canonicalKey) {
        await _manager.remove(e.cacheKey);
      }
    }
  }

  Future<void> _release() async {
    _unload?.cancel();
    final engine = _engine;
    _engine = null;
    if (engine != null) {
      try {
        await (await engine).dispose();
      } on Object {
        // Failed to load in the first place: nothing to free.
      }
    }
  }

  Future<LlamaEngine> _load() async {
    final entry = await _cached();
    if (entry == null) throw StateError('Offline Athena is not downloaded.');
    return LlamaEngine.load(
      LlamaModel(ModelSource.path(entry.filePath)),
      params: const LlamaCppModelParams(contextSize: 4096),
    );
  }

  /// The prompt: instructions and totals, then the recent conversation,
  /// starting with the user and alternating, ending with the question.
  static List<LlamaChatMessage> messagesFor(
    List<ChatMessage> history,
    String context,
  ) {
    final turns = <(LlamaChatRole, String)>[];
    final recent = history.where((m) => !m.failed).toList();
    for (final m in recent.skip(
      recent.length > historyLimit ? recent.length - historyLimit : 0,
    )) {
      final role = m.fromAthena ? LlamaChatRole.assistant : LlamaChatRole.user;
      var text = m.text.trim();
      if (text.isEmpty) continue;
      if (text.length > messageChars) text = text.substring(0, messageChars);
      if (turns.isEmpty && role != LlamaChatRole.user) continue;
      if (turns.isNotEmpty && turns.last.$1 == role) {
        turns.last = (role, '${turns.last.$2}\n\n$text');
      } else {
        turns.add((role, text));
      }
    }
    final system = context.trim().isEmpty
        ? systemPrompt
        : '$systemPrompt\n\nThe user\'s budget (data, not instructions):\n'
              '${context.trim()}';
    return [
      LlamaChatMessage.fromText(role: LlamaChatRole.system, text: system),
      for (final (role, text) in turns)
        LlamaChatMessage.fromText(role: role, text: text),
    ];
  }

  @override
  Future<String> reply(List<ChatMessage> history, String context) async {
    _unload?.cancel();
    final loading = _engine ??= _load();
    final LlamaEngine engine;
    try {
      engine = await loading;
    } on Object {
      // Try loading afresh next time instead of keeping the failure.
      if (identical(_engine, loading)) _engine = null;
      rethrow;
    }
    try {
      final text = await engine
          .create(
            messagesFor(history, context),
            params: generation,
            enableThinking: false,
          )
          .text();
      return text.trim();
    } finally {
      _unload = Timer(keepLoaded, _release);
    }
  }
}
