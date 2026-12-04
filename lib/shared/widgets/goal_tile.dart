import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/linear_progress_bar_thick.dart';
import 'package:flutter/material.dart';

/// A savings goal: name, target amount, "current of target", thin progress
/// bar. All figures come from the engine's `GoalProgress`.
class GoalTile extends StatelessWidget {
  const GoalTile({
    required this.progress,
    required this.currency,
    super.key,
    this.onTap,
  });

  final GoalProgress progress;
  final Currency currency;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final g = progress.goal;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    g.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyStrong.copyWith(color: t.onCard),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  g.target.format(currency),
                  maxLines: 1,
                  style: AppTextStyles.bodyStrong.copyWith(color: t.onCard),
                ),
              ],
            ),
            Text(
              AppStrings.progressOf(
                progress.current.format(currency),
                g.target.format(currency),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(color: t.textMuted),
            ),
            const SizedBox(height: AppSpacing.xs),
            LinearProgressBarThick(
              fillBps: progress.progressBps,
              height: AppSizes.progressThin,
              color: progress.completed ? t.success : t.primary,
            ),
          ],
        ),
      ),
    );
  }
}
