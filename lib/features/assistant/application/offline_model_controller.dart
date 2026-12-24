import 'dart:async';

import 'package:athena/features/assistant/data/llama_offline_model.dart';
import 'package:athena/features/assistant/domain/offline_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The model that runs on the phone. Tests override it with a fake.
final offlineModelServiceProvider = Provider<OfflineModelService>(
  (ref) => LlamaOfflineModel(),
);

/// Whether Athena's model is downloaded, downloading or unavailable here.
class OfflineModelController extends Notifier<OfflineModelState> {
  StreamSubscription<double?>? _download;
  var _stopped = false;

  OfflineModelService get _model => ref.read(offlineModelServiceProvider);

  @override
  OfflineModelState build() {
    ref.onDispose(() => _download?.cancel());
    if (!_model.supported) {
      return const OfflineModelState(OfflineModelStage.unsupported);
    }
    unawaited(_check());
    return const OfflineModelState(OfflineModelStage.checking);
  }

  Future<void> _check() async {
    final installed = await _model.installed();
    if (!ref.mounted) return;
    state = OfflineModelState(
      installed ? OfflineModelStage.ready : OfflineModelStage.notInstalled,
    );
  }

  /// Starts the one-time download.
  void download() {
    if (!_model.supported || state.stage == OfflineModelStage.downloading) {
      return;
    }
    _stopped = false;
    state = const OfflineModelState(OfflineModelStage.downloading);
    _download = _model.download().listen(
      (f) {
        if (!ref.mounted) return;
        state = OfflineModelState(
          f == 1 ? OfflineModelStage.ready : OfflineModelStage.downloading,
          fraction: f,
        );
      },
      onError: (Object _) {
        if (ref.mounted) {
          state = OfflineModelState(
            _stopped
                ? OfflineModelStage.notInstalled
                : OfflineModelStage.failed,
          );
        }
      },
      onDone: () {
        _download = null;
        if (ref.mounted && state.stage == OfflineModelStage.downloading) {
          // Ended without reaching 100%: stopped.
          state = const OfflineModelState(OfflineModelStage.notInstalled);
        }
      },
    );
  }

  /// Stops the download; it can be started again later.
  void cancel() {
    _stopped = true;
    _model.cancelDownload();
  }

  /// Deletes the file to free about 0.5 GB.
  Future<void> remove() async {
    await _model.remove();
    if (ref.mounted) {
      state = const OfflineModelState(OfflineModelStage.notInstalled);
    }
  }
}

final offlineModelProvider =
    NotifierProvider<OfflineModelController, OfflineModelState>(
      OfflineModelController.new,
    );
