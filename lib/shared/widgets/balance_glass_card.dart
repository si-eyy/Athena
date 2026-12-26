import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/glass_card.dart';
import 'package:flutter/material.dart';

/// TOTAL BALANCE card on the blue header. A negative balance shows in red
/// and is never blocked. The amount comes from the engine's `Savings.total`.
class BalanceGlassCard extends StatelessWidget {
  const BalanceGlassCard({
    required this.total,
    required this.currency,
    super.key,
    this.trailing,
  });

  final Money total;
  final Currency currency;

  /// For example the round + button at the bottom right.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return GlassCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.totalBalance,
                  style: AppTextStyles.label.copyWith(color: t.onGradient),
                ),
                const SizedBox(height: AppSpacing.xs),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    total.format(currency),
                    maxLines: 1,
                    style: AppTextStyles.bigAmount.copyWith(
                      color: total.isNegative ? t.danger : t.onGradient,
                    ),
                  ),
                ),
                Text(
                  currency.name,
                  style: AppTextStyles.label.copyWith(color: t.onGradient),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.sm),
            trailing!,
          ],
        ],
      ),
    );
  }
}
