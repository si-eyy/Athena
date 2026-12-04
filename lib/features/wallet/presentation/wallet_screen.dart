import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/home/domain/empty_engine_data.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/widgets.dart';
import 'package:flutter/material.dart';

/// Placeholder Wallet. TODO(Phase 6): To Pay list, goals, transactions with
/// the Sorted by Date control, and the Add sheets.
class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final summary = homeSummary(emptyEngineData(), Scope.mine);

    Widget empty(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        0,
      ),
      child: SectionCard(
        title: title,
        child: Text(
          AppStrings.nothingYet,
          style: AppTextStyles.caption.copyWith(color: t.textMuted),
        ),
      ),
    );

    return ListView(
      padding: EdgeInsets.only(
        bottom: AppSizes.navClearance + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        GradientHeader(
          title: AppStrings.balanceDetails,
          child: BalanceGlassCard(total: summary.totalBalance, currency: kPhp),
        ),
        empty(AppStrings.toPay),
        empty(AppStrings.savingsGoal),
        empty(AppStrings.recentTransactions),
      ],
    );
  }
}
