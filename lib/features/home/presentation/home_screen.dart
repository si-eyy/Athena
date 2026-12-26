import 'dart:math' as math;

import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/features/home/application/money_mood.dart';
import 'package:athena/features/home/domain/empty_engine_data.dart';
import 'package:athena/features/home/presentation/day_strip.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/household/presentation/partner_sheet.dart';
import 'package:athena/features/profile/application/my_profile.dart';
import 'package:athena/features/statistics/application/stats_view.dart';
import 'package:athena/features/transactions/application/money_controller.dart';
import 'package:athena/features/transactions/application/page_status.dart';
import 'package:athena/features/transactions/presentation/sync_parts.dart';
import 'package:athena/features/wallet/presentation/money_sheets.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:athena/shared/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Home, built to the Figma frame "Home/Landing Page Private" (144:3110).
///
/// The page is laid out on Figma's 390 px wide frame and scaled evenly to
/// the screen width (up to 1.25x), so every card keeps its Figma size and
/// spacing on any phone. Figures come from the engine; with no rows yet a
/// fresh install shows zero everywhere.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  /// Figma frame width.
  static const double frameWidth = 390;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _expanded = false;

  /// The card shows one row like Figma; Expand shows up to this many.
  static const int _expandedRows = 10;

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(pageStatusProvider);
    final profile = ref.watch(myProfileProvider).value;
    final currency = currencyFor(profile?.currencyCode ?? kPhp.code);
    final hasPartner = ref.watch(householdProvider).value?.hasPartner ?? false;
    final scope = ref.watch(effectiveScopeProvider);
    final name = profile?.displayName.trim() ?? '';
    final greeting = ref.watch(partnerGreetingProvider)
        ? AppStrings.partnerJoined
        : name.isEmpty
        ? AppStrings.helloThere
        : AppStrings.helloName(name);
    final data = ref.watch(engineDataProvider);
    final summary = homeSummary(data, scope, recentLimit: _expandedRows);
    final hasBudget = summary.budgetStatus != BudgetStatus.noBudget;
    final names = ref.watch(categoryNamesProvider);
    final recent = _expanded ? summary.recent : summary.recent.take(1).toList();

    void openWallet() => context.go(AppRoutes.wallet);
    void openDay(CalendarDate day) {
      ref
          .read(statsViewProvider.notifier)
          .open(day == data.anchor ? null : day);
      context.go(AppRoutes.statistics);
    }

    return SkeletonScope(
      show: status != PageStatus.ready,
      animate: status == PageStatus.loading,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              HomeSpec.pageTop(context),
              HomeSpec.pageTop(context),
              HomeSpec.pageBottom(context),
            ],
            stops: [0, 0.88, 1],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            final scale = math.min(box.maxWidth / HomeScreen.frameWidth, 1.25);
            final insets = MediaQuery.paddingOf(context);
            // Figma's frame includes a 44 px status bar; the real one varies.
            // Figma's button would sit 4 px under it; 10 more gives the same
            // 14 px above the button as between it and the balance card.
            final top = insets.top / scale + 10;
            final mood = MoneyMood.of(summary);
            final message = mood.message(summary, currency);
            final savings = summary.savings;
            // Last month's savings; in the first month, what is on its way.
            final note = switch (savings.lastMonth) {
              final saved? => AppStrings.savedLastMonth(saved, currency),
              null when savings.joining.isPositive => AppStrings.joinsSavings(
                savings.joining,
                summary.period,
                currency,
              ),
              null => null,
            };
            final grow = _Header.growth(context, message, note);
            return TopBarTint(
              page: HomeSpec.pageTop(context),
              header: TopBarHeader(
                left:
                    (box.maxWidth - HomeScreen.frameWidth * scale) / 2 +
                    -4 * scale,
                width: 397 * scale,
                bottom: (288 - 44 + top + grow) * scale,
                colors: HomeSpec.header(context),
              ),
              child: SingleChildScrollView(
                child: Center(
                  child: SizedBox(
                    width: HomeScreen.frameWidth * scale,
                    child: FittedBox(
                      fit: BoxFit.fitWidth,
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                        width: HomeScreen.frameWidth,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Header(
                              top: top,
                              greeting: greeting,
                              total: savings.total,
                              note: note,
                              mood: mood,
                              message: message,
                              grow: grow,
                              currency: currency,
                              onPartner: () => showPartnerSheet(context),
                              onAdd: () => showAddEntrySheet(context),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(left: 20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SyncStrip(
                                    width: 349,
                                    padding: EdgeInsets.only(bottom: 8),
                                  ),
                                  _Stagger(
                                    index: 0,
                                    spot: TourSpot.figures,
                                    child: HomeStatCards(
                                      children: [
                                        HomeStatCard(
                                          label: AppStrings.incomeLabel,
                                          amount: summary.periodIncome,
                                          detail: AppStrings.periodEnds(
                                            summary.period,
                                          ),
                                          currency: currency,
                                          color: HomeSpec.green(context),
                                        ),
                                        HomeStatCard(
                                          label: AppStrings.expensesLabel,
                                          amount: summary.periodExpenses,
                                          detail: AppStrings.lastExpense(
                                            summary.lastExpense,
                                            data.anchor,
                                          ),
                                          currency: currency,
                                          color: HomeSpec.red(context),
                                        ),
                                        HomeStatCard(
                                          label: AppStrings.balanceLabel,
                                          amount: hasBudget
                                              ? summary.budgetLeft
                                              : null,
                                          empty: AppStrings.setBudget,
                                          detail: hasBudget
                                              ? AppStrings.ofBudget(
                                                  summary.budget.format(
                                                    currency,
                                                    showFraction: false,
                                                  ),
                                                  summary.period.type,
                                                )
                                              : AppStrings.noBudgetYet,
                                          currency: currency,
                                          color: HomeSpec.budget(
                                            context,
                                            summary.budgetStatus,
                                          ),
                                          hint: AppStrings.changeBudget,
                                          onTap: () => showBudgetSheet(
                                            context,
                                            hasBudget
                                                ? summary.period.type
                                                : null,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (hasPartner) ...[
                                    const SizedBox(height: 8),
                                    SizedBox(
                                      width: 349,
                                      child: SegmentedTabs(
                                        labels: const [
                                          AppStrings.mySpending,
                                          AppStrings.ourSpending,
                                        ],
                                        selectedIndex: scope == Scope.mine
                                            ? 0
                                            : 1,
                                        onChanged: (i) => ref
                                            .read(scopeProvider.notifier)
                                            .select(
                                              i == 0 ? Scope.mine : Scope.ours,
                                            ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  _Stagger(
                                    index: 1,
                                    spot: TourSpot.days,
                                    child: HomeDaysCard(
                                      today: data.anchor,
                                      totals: dayTotals(data, scope),
                                      currency: currency,
                                      onDay: openDay,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  _Stagger(
                                    index: 2,
                                    spot: TourSpot.shortcuts,
                                    child: HomeShortcuts(
                                      savings: HomeSavingsCard(
                                        onPressed: openWallet,
                                      ),
                                      paymentDue: HomePaymentDueCard(
                                        due: summary.paymentDue,
                                        currency: currency,
                                        // Opens the bill; with none due, Add
                                        // Bill opens To Pay.
                                        onPressed: () =>
                                            switch (summary.paymentDue) {
                                              null => showAddToPaySheet(
                                                context,
                                              ),
                                              final due => showBillSheet(
                                                context,
                                                due.item,
                                              ),
                                            },
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 9),
                                  _Stagger(
                                    index: 3,
                                    spot: TourSpot.spending,
                                    child: HomeSpendingCard(
                                      summary: summary,
                                      currency: currency,
                                      categoryNames: names,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  _Stagger(
                                    index: 4,
                                    spot: TourSpot.recent,
                                    child: HomeRecentCard(
                                      rows: recent,
                                      currency: currency,
                                      categoryNames: names,
                                      expanded: _expanded,
                                      canExpand: summary.recent.length > 1,
                                      me: data.currentUserId,
                                      onEntry: (row) =>
                                          showEditEntrySheet(context, row),
                                      onToggle: () => setState(
                                        () => _expanded = !_expanded,
                                      ),
                                    ),
                                  ),
                                  // Figma leaves 97 px under the last card for
                                  // the floating nav bar.
                                  SizedBox(height: 97 + insets.bottom / scale),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Cards rise in one after another when Home first opens.
class _Stagger extends StatelessWidget {
  const _Stagger({
    required this.index,
    required this.spot,
    required this.child,
  });

  final int index;

  /// What Athena's tour calls this card.
  final TourSpot spot;
  final Widget child;

  @override
  Widget build(BuildContext context) => EntranceMotion(
    delay: Duration(milliseconds: 260 + 90 * index),
    offsetY: 16,
    child: TourMark(spot, child: child),
  );
}

/// The blue header: greeting, partner button, balance card, Athena and +.
/// Figma y values are measured from below its 44 px status bar.
class _Header extends StatelessWidget {
  const _Header({
    required this.top,
    required this.greeting,
    required this.total,
    required this.note,
    required this.mood,
    required this.message,
    required this.grow,
    required this.currency,
    required this.onPartner,
    required this.onAdd,
  });

  final double top;
  final String greeting;
  final Money total;

  /// The line under the total about savings.
  final String? note;
  final MoneyMood mood;

  /// What Athena says about it.
  final String? message;

  /// How much taller larger text makes it; see [growth].
  final double grow;
  final Currency currency;
  final VoidCallback onPartner;
  final VoidCallback onAdd;

  /// Figma y (status bar included) to a y on this screen.
  double _y(double figmaY) => figmaY - 44 + top;

  /// The two lines around the balance, when text is larger, and [note].
  static double _lines(BuildContext c, String? note) =>
      TextRoom.extra(c, 14) +
      TextRoom.extra(c, 12) +
      HomeBalanceCard.noteHeight(c, note);

  /// The extra height for those lines and Athena's [message]. Without a
  /// message its 42 px are free for the lines.
  static double growth(BuildContext c, String? message, String? note) =>
      message == null
      ? math.max(0, _lines(c, note) - 42)
      : _lines(c, note) + HomeAthenaBubble.heightFor(c, message) - 42;

  @override
  Widget build(BuildContext context) {
    final fine = mood == MoneyMood.fine;
    final message = this.message;
    final lines = _lines(context, note);
    return SizedBox(
      // The stat cards start at Figma y 302.
      height: _y(302) + grow,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Header Area Gradient: x -4, w 397, ends at y 288, radius 39.
          Positioned(
            left: -4,
            width: 397,
            top: -60,
            height: _y(288) + 60 + grow,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: HomeSpec.header(context)),
                borderRadius: BorderRadius.all(Radius.circular(39)),
              ),
            ),
          ),
          Positioned(
            left: 31,
            top: _y(62),
            width: 280,
            // Large already: with larger text it fills this line and no
            // more, clear of the card under it.
            height: 40,
            child: EntranceMotion(
              offsetY: 8,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.topLeft,
                child: Bone(
                  width: 178,
                  radius: 8,
                  onHeader: true,
                  child: Text(
                    greeting,
                    maxLines: 1,
                    style: HomeSpec.text(
                      context,
                      26,
                      weight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 326 - HomePartnerButton.margin,
            top: _y(48) - HomePartnerButton.margin,
            child: EntranceMotion(
              delay: const Duration(milliseconds: 120),
              fromScale: 0.6,
              offsetY: 0,
              curve: Motion.spring,
              child: HomePartnerButton(onPressed: onPartner),
            ),
          ),
          Positioned(
            left: 20,
            top: _y(102),
            width: 349,
            height: 165 + grow,
            child: EntranceMotion(
              delay: const Duration(milliseconds: 80),
              fromScale: 0.96,
              child: TourMark(
                TourSpot.balance,
                radius: 24,
                child: HomeBalanceCard(
                  total: total,
                  currency: currency,
                  note: note,
                ),
              ),
            ),
          ),
          // Under the balance, beside Athena: what she says about it.
          if (message != null)
            Positioned(
              left: 34,
              top: _y(221) + lines,
              width: HomeAthenaBubble.width,
              height: 42 + grow - lines,
              child: EntranceMotion(
                key: ValueKey(mood),
                delay: const Duration(milliseconds: 420),
                fromScale: 0.8,
                offsetY: 0,
                curve: Motion.spring,
                child: HomeAthenaBubble(message),
              ),
            ),
          // Athena over the card's right side. She waves, then stands by;
          // with little or no money left she looks worried or sad.
          Positioned(
            left: 180,
            top: _y(88) + grow,
            width: 179,
            height: 179,
            child: IgnorePointer(
              child: EntranceMotion(
                delay: const Duration(milliseconds: 180),
                offsetY: 24,
                curve: Motion.spring,
                child: FloatMotion.float(
                  amplitude: 3,
                  period: const Duration(milliseconds: 3200),
                  child: AthenaSprite(
                    action: fine ? AthenaAction.wave : mood.rest,
                    then: fine ? AthenaAction.idle : null,
                    height: 179,
                    fallback: Image.asset(
                      'assets/home/bt_wave.png',
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 302,
            top: _y(204) + grow,
            child: EntranceMotion(
              delay: const Duration(milliseconds: 380),
              fromScale: 0.4,
              offsetY: 0,
              curve: Motion.spring,
              child: TourMark(
                TourSpot.add,
                radius: 28,
                child: HomeAddButton(onPressed: onAdd),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
