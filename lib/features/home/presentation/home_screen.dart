import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/home/domain/empty_engine_data.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/transactions/domain/seed_categories.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Placeholder Home built from the engine with no rows, so a fresh install
/// shows zero everywhere. Once a partner has joined it shows the
/// "My spending" / "Our spending" toggle (Roadmap Phase 5).
/// TODO(Phase 6): live data, stat cards, savings card, Add sheet, Athena
/// tutorial.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    // TODO(Phase 6): currency comes from the profile.
    const currency = kPhp;
    final hasPartner = ref.watch(householdProvider).value?.hasPartner ?? false;
    final scope = ref.watch(effectiveScopeProvider);
    final greeting = ref.watch(partnerGreetingProvider)
        ? AppStrings.partnerJoined
        : AppStrings.helloThere;
    final summary = homeSummary(emptyEngineData(), scope);

    return ListView(
      padding: EdgeInsets.only(
        bottom: AppSizes.navClearance + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        GradientHeader(
          title: greeting,
          child: Column(
            children: [
              BalanceGlassCard(total: summary.totalBalance, currency: currency),
              if (hasPartner) ...[
                const SizedBox(height: AppSpacing.sm),
                SegmentedTabs(
                  labels: const [AppStrings.mySpending, AppStrings.ourSpending],
                  selectedIndex: scope == Scope.mine ? 0 : 1,
                  glass: true,
                  onChanged: (i) => ref
                      .read(scopeProvider.notifier)
                      .select(i == 0 ? Scope.mine : Scope.ours),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: SpendSummaryCard(
            title: AppStrings.monthlySpending,
            subtitle: AppStrings.distribution,
            badge: AppStrings.thisMonth,
            categories: summary.categories,
            categoryNames: kSeedCategoryNames,
            totalSpent: summary.monthSpent,
            currency: currency,
            centerCaption: AppStrings.totalSpentThisMonth,
            footer: Column(
              children: [
                LinearProgressBarThick(
                  fillBps: summary.progress.fillBps,
                  height: AppSizes.progressThin,
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      summary.progress.spent.format(
                        currency,
                        showFraction: false,
                      ),
                      style: AppTextStyles.caption.copyWith(color: t.textMuted),
                    ),
                    Text(
                      AppStrings.totalOf(
                        summary.progress.total.format(
                          currency,
                          showFraction: false,
                        ),
                      ),
                      style: AppTextStyles.caption.copyWith(color: t.textMuted),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: SectionCard(
            title: AppStrings.recentTransactions,
            child: Text(
              AppStrings.nothingYet,
              style: AppTextStyles.caption.copyWith(color: t.textMuted),
            ),
          ),
        ),
      ],
    );
  }
}
