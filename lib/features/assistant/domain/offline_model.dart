import 'package:athena/features/assistant/domain/chat_message.dart';

/// Where Athena's model stands on this device.
enum OfflineModelStage {
  /// This platform cannot run the model (the web build).
  unsupported,

  /// Looking for a downloaded copy.
  checking,

  /// Not downloaded yet.
  notInstalled,

  /// Downloading; see [OfflineModelState.fraction].
  downloading,

  /// Downloaded and checked: Athena can chat, with or without internet.
  ready,

  /// The last download failed or was stopped.
  failed,
}

class OfflineModelState {
  const OfflineModelState(this.stage, {this.fraction});

  final OfflineModelStage stage;

  /// Download progress from 0 to 1, or null when unknown.
  final double? fraction;

  bool get ready => stage == OfflineModelStage.ready;
}

/// The small AI model Athena runs on, on the phone itself: free, private,
/// and working without internet.
abstract interface class OfflineModelService {
  /// Whether this platform can run it at all.
  bool get supported;

  /// Download size, for the "Athena on this phone" sheet.
  int get sizeBytes;

  /// Whether the model file is on the phone.
  Future<bool> installed();

  /// Downloads the model, reporting progress (0 to 1, or null when unknown).
  /// Completes when the file is downloaded and its checksum matches.
  Stream<double?> download();

  /// Stops a running download.
  void cancelDownload();

  /// Deletes the model file and frees its memory.
  Future<void> remove();

  /// Athena's answer to the last user message in [history], worked out on
  /// the phone. [context] is this month's totals.
  Future<String> reply(List<ChatMessage> history, String context);
}
