import 'dart:convert';

import 'package:athena/features/assistant/domain/athena_store.dart';

/// Something from the server that the phone also keeps, so the app opens
/// without internet: your profile and your household.
class PhoneCopy<T extends Object> {
  const PhoneCopy({
    required this.notes,
    required this.toJson,
    required this.fromJson,
  });

  final PhoneNotes notes;
  final Map<String, dynamic> Function(T value) toJson;
  final T Function(Map<String, dynamic> json) fromJson;

  /// How long to wait for the server when there is a copy to go on with.
  static const Duration patience = Duration(seconds: 3);

  /// What [fetch] gets from the server, kept as [name]. When that fails,
  /// the last one kept.
  Future<T?> latest(String name, Future<T?> Function() fetch) async {
    final kept = await read(name);
    if (kept == null) return _keep(name, await fetch());
    try {
      return await _keep(name, await fetch().timeout(patience));
    } on Object {
      return kept;
    }
  }

  Future<T?> _keep(String name, T? value) async {
    try {
      await (value == null
          ? notes.remove(name)
          : notes.write(name, jsonEncode(toJson(value))));
    } on Object {
      // A full phone: the server still has it.
    }
    return value;
  }

  /// Null when there is none, or it cannot be read.
  Future<T?> read(String name) async {
    try {
      final text = await notes.read(name);
      return text == null
          ? null
          : fromJson(jsonDecode(text) as Map<String, dynamic>);
    } on Object {
      return null;
    }
  }

  /// Changes the copy to match what was just saved on the server.
  Future<void> change(String name, T Function(T kept) edit) async {
    final kept = await read(name);
    if (kept != null) await _keep(name, edit(kept));
  }
}
