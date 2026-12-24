import 'package:athena/core/theme/app_colors.dart';
import 'package:athena/core/theme/app_shadows.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/transactions/application/money_controller.dart';
import 'package:athena/features/transactions/application/page_status.dart';
import 'package:athena/features/wallet/presentation/money_sheets.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_avatar.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Sits above the bottom bar when the figures could not be loaded: what
/// went wrong and "Try again". Takes no room the rest of the time.
class LoadFailedCard extends ConsumerStatefulWidget {
  const LoadFailedCard({super.key, this.enabled = true});

  /// False on tabs that do not show the figures.
  final bool enabled;

  @override
  ConsumerState<LoadFailedCard> createState() => _LoadFailedCardState();
}

class _LoadFailedCardState extends ConsumerState<LoadFailedCard> {
  bool _trying = false;

  Future<void> _retry() async {
    setState(() => _trying = true);
    await retryPage(ref);
    if (mounted) setState(() => _trying = false);
  }

  @override
  Widget build(BuildContext context) {
    final failed =
        widget.enabled && ref.watch(pageStatusProvider) == PageStatus.failed;
    if (!failed) return const SizedBox.shrink();
    final error = ref.watch(moneyProvider).error ?? Object();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: EntranceMotion(
        child: Semantics(
          container: true,
          liveRegion: true,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 358),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: HomeSpec.card(context),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: HomeSpec.cardBorder(context)),
              boxShadow: AppShadows.raised,
            ),
            child: Row(
              children: [
                AthenaAvatar(notice: moneyErrorNotice(error), size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        AppStrings.loadFailedTitle,
                        style: HomeSpec.text(
                          context,
                          14,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        moneyErrorText(error),
                        style: HomeSpec.text(
                          context,
                          12,
                          color: context.fade(0xA6),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _RetryButton(busy: _trying, onPressed: _retry),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RetryButton extends StatelessWidget {
  const _RetryButton({required this.busy, required this.onPressed});

  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: !busy,
      label: busy ? AppStrings.loading : AppStrings.retry,
      excludeSemantics: true,
      onTap: busy ? null : onPressed,
      child: PressMotion(
        child: GestureDetector(
          onTap: busy ? null : onPressed,
          child: Container(
            height: 44,
            constraints: const BoxConstraints(minWidth: 88),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: context.pick(AppColors.navy, AppColors.darkHeaderEnd),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Center(
              widthFactor: 1,
              child: busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      AppStrings.retry,
                      style: HomeSpec.text(
                        context,
                        13,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
