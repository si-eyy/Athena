import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:flutter/material.dart';

/// Title and subtitle on the left, an amount on the right, plus an optional
/// trailing widget (a checkbox, a chevron). The row layout shared by list
/// items such as transactions, bills and members.
///
/// Note: this file was exported by `widgets.dart` but missing from the
/// delivered zips. Rebuilt to match the existing tiles.
class TrailingAmountRow extends StatelessWidget {
  const TrailingAmountRow({
    required this.title,
    required this.amount,
    super.key,
    this.subtitle,
    this.subtitleColor,
    this.amountColor,
    this.trailing,
  });

  final String title;
  final String? subtitle;

  /// Already formatted, for example `₱680.00` or `-₱680.00`.
  final String amount;

  /// Defaults to the muted text color.
  final Color? subtitleColor;

  /// Defaults to the card text color.
  final Color? amountColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyStrong.copyWith(color: t.onCard),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    color: subtitleColor ?? t.textMuted,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          amount,
          maxLines: 1,
          style: AppTextStyles.bodyStrong.copyWith(
            color: amountColor ?? t.onCard,
          ),
        ),
        ?trailing,
      ],
    );
  }
}
