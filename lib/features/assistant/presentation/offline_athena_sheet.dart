import 'package:athena/core/theme/app_colors.dart';
import 'package:athena/features/assistant/application/offline_model_controller.dart';
import 'package:athena/features/assistant/domain/offline_model.dart';
import 'package:athena/features/assistant/presentation/chat_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens the "Athena on this phone" sheet: download, progress, remove.
Future<void> showOfflineAthenaSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      barrierColor: const Color(0x591A1D20),
      builder: (context) => const OfflineAthenaSheet(),
    );

class OfflineAthenaSheet extends ConsumerWidget {
  const OfflineAthenaSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(offlineModelProvider);
    final model = ref.read(offlineModelProvider.notifier);
    final megabytes = (ref.read(offlineModelServiceProvider).sizeBytes / 1e6)
        .round();

    final (String body, Widget action) = switch (state.stage) {
      OfflineModelStage.unsupported => (
        AppStrings.offlineUnsupported,
        _Button(AppStrings.chatOk, () => Navigator.pop(context)),
      ),
      OfflineModelStage.checking => (
        AppStrings.offlineChecking,
        const _Button(AppStrings.chatOk, null),
      ),
      OfflineModelStage.notInstalled || OfflineModelStage.failed => (
        state.stage == OfflineModelStage.failed
            ? AppStrings.offlineFailed
            : AppStrings.offlineIntro(megabytes),
        _Button(AppStrings.offlineDownload(megabytes), model.download),
      ),
      OfflineModelStage.downloading => (
        AppStrings.offlineDownloading,
        _Button(AppStrings.offlineStop, model.cancel, outlined: true),
      ),
      OfflineModelStage.ready => (
        AppStrings.offlineReady,
        _Button(
          AppStrings.offlineRemove(megabytes),
          model.remove,
          outlined: true,
        ),
      ),
    };

    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: ChatSpec.lift(0.12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.phone_android_rounded,
                color: ChatSpec.blue,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppStrings.offlineTitle,
                  style: ChatSpec.text(17, weight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            body,
            style: ChatSpec.text(13, color: ChatSpec.body, height: 19 / 13),
          ),
          if (state.stage == OfflineModelStage.downloading) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: state.fraction,
                minHeight: 8,
                color: ChatSpec.blue,
                backgroundColor: AppColors.neutralTint,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              state.fraction == null
                  ? AppStrings.offlineStarting
                  : '${(state.fraction! * 100).floor()}%',
              style: ChatSpec.text(12, color: ChatSpec.muted),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: action),
        ],
      ),
    );
  }
}

class _Button extends StatelessWidget {
  const _Button(this.label, this.onPressed, {this.outlined = false});

  final String label;
  final VoidCallback? onPressed;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    const padding = EdgeInsets.symmetric(vertical: 14);
    final text = Text(
      label,
      style: ChatSpec.text(
        14,
        weight: FontWeight.w600,
        color: outlined ? ChatSpec.blue : Colors.white,
      ),
    );
    return outlined
        ? OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: ChatSpec.blue,
              side: const BorderSide(color: ChatSpec.blue),
              shape: shape,
              padding: padding,
            ),
            child: text,
          )
        : FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: ChatSpec.blue,
              foregroundColor: Colors.white,
              shape: shape,
              padding: padding,
            ),
            child: text,
          );
  }
}
