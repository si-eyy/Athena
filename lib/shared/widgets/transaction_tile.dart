import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:flutter/material.dart';

/// One transaction row. With [tinted] the row gets a light red (expense) or
/// green (income) background, as in the Wallet list. With [showSign] the
/// amount shows a minus or plus sign.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    required this.row,
    required this.title,
    required this.subtitle,
    required this.currency,
    super.key,
    this.tinted = false,
    this.showSign = false,
    this.onTap,
  });

  final TransactionRow row;
  final String title;
  final String subtitle;
  final Currency currency;
  final bool tinted;
  final bool showSign;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isExpense = row.isExpense;
    final accent = isExpense ? t.danger : t.success;

    final String amount;
    if (showSign) {
      amount = isExpense
          ? row.signed.format(currency)
          : '+${row.signed.format(currency)}';
    } else {
      amount = row.entry.amount.format(currency);
    }

    final radius = BorderRadius.circular(AppRadius.input);
    return Material(
      color: tinted
          ? (isExpense ? t.dangerTint : t.successTint)
          : Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm + AppSpacing.xs,
            vertical: AppSpacing.sm,
          ),
          child: Row(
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
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(color: t.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              // Very large amounts shrink rather than overflow on narrow
              // screens: the amount never takes more than 60% of the screen.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.6,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    amount,
                    maxLines: 1,
                    style: AppTextStyles.bodyStrong.copyWith(
                      color: tinted ? accent : t.onCard,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
