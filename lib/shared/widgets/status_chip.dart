import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';

/// Status chip: tinted background, colored dot and text. The status comes
/// from the engine, the colors from the tokens.
class StatusChip extends StatelessWidget {
  const StatusChip({
    required this.status,
    super.key,
    this.label,
    this.expand = false,
  });

  final BudgetStatus status;

  /// Overrides the default text for the status.
  final String? label;

  /// Stretch to the full width (the member cards use this).
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final color = t.statusColor(status);
    return Container(
      width: expand ? double.infinity : null,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + AppSpacing.xs,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: t.statusTint(status),
        borderRadius: BorderRadius.circular(
          expand ? AppRadius.input : AppRadius.pill,
        ),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Container(
            width: AppSizes.dot,
            height: AppSizes.dot,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              label ?? AppStrings.status(status),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
