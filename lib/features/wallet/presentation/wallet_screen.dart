import 'dart:math' as math;

import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/home/domain/empty_engine_data.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/household/presentation/partner_sheet.dart';
import 'package:athena/features/profile/application/my_profile.dart';
import 'package:athena/features/transactions/application/money_controller.dart';
import 'package:athena/features/transactions/application/page_status.dart';
import 'package:athena/features/transactions/presentation/sync_parts.dart';
import 'package:athena/features/wallet/presentation/money_sheets.dart';
import 'package:athena/features/wallet/presentation/wallet_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:athena/shared/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Wallet, built to the Figma frame "Wallet/Landing Page Private"
/// (144:3297): the balance, bills To Pay, Savings Goals and every
/// transaction. Laid out on the 390 px frame and scaled like Home.
class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  static const double frameWidth = 390;

  /// The newest transactions shown; older ones stay in Statistics.
  static const int maxTransactions = 50;

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  bool _newestFirst = true;

  /// Shared view only: whose transactions to list; null shows everyone's.
  String? _member;
  final Set<String> _paying = {};

  void _snack(Object error) => showAthenaSnack(
    context,
    aboveNav: true,
    notice: moneyErrorNotice(error),
    text: moneyErrorText(error),
  );

  Future<void> _setPaid(ToPayItem item, bool paid) async {
    setState(() => _paying.add(item.id));
    try {
      await ref.read(moneyProvider.notifier).setPaid(item, paid: paid);
    } on Object catch (e) {
      if (mounted) _snack(e);
    } finally {
      if (mounted) setState(() => _paying.remove(item.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = ref.watch(myCurrencyProvider);
    final hasPartner = ref.watch(householdProvider).value?.hasPartner ?? false;
    final scope = ref.watch(effectiveScopeProvider);
    final data = ref.watch(engineDataProvider);
    final names = ref.watch(categoryNamesProvider);
    final status = ref.watch(pageStatusProvider);
    final loading = status != PageStatus.ready;
    final tag = scope == Scope.mine
        ? AppStrings.personalTag
        : AppStrings.sharedTag;

    final summary = homeSummary(data, scope, recentLimit: 0);
    final savings = summary.savings;
    final bills = _billsToShow(data, scope);
    final goals = goalProgress(data, scope)
      ..sort((a, b) => a.goal.name.compareTo(b.goal.name));
    // Who is in the shared list: you first, then your partner.
    final profileName =
        ref.watch(myProfileProvider).value?.displayName.trim() ?? '';
    final people = <(String, String)>[
      (data.currentUserId, profileName.isEmpty ? AppStrings.you : profileName),
      for (final m in ref.watch(householdProvider).value?.members ?? const [])
        if (m.userId != data.currentUserId) (m.userId, m.label),
    ];
    final shared = scope == Scope.ours && people.length > 1;
    final member = shared && people.any((p) => p.$1 == _member)
        ? _member
        : null;
    String? whoOf(String ownerId) {
      if (!shared) return null;
      for (final p in people) {
        if (p.$1 == ownerId) return p.$2;
      }
      return AppStrings.yourPartner;
    }

    var rows = recentTransactions(data, scope, memberFilter: member);
    if (!_newestFirst) rows = rows.reversed.toList();
    rows = rows.take(WalletScreen.maxTransactions).toList();

    return SkeletonScope(
      show: loading,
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
            final scale = math.min(
              box.maxWidth / WalletScreen.frameWidth,
              1.25,
            );
            final insets = MediaQuery.paddingOf(context);
            return TopBarTint(
              page: HomeSpec.pageTop(context),
              child: RefreshIndicator(
                // Keep the spinner clear of the strip behind the clock.
                edgeOffset: insets.top,
                onRefresh: () => ref.read(moneyProvider.notifier).reload(),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Center(
                    child: SizedBox(
                      width: WalletScreen.frameWidth * scale,
                      child: FittedBox(
                        fit: BoxFit.fitWidth,
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          width: WalletScreen.frameWidth,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Figma has 6 px here; 19 matches the gap below
                              // the card.
                              SizedBox(height: 19 + insets.top / scale),
                              Padding(
                                padding: const EdgeInsets.only(left: 15),
                                child: EntranceMotion(
                                  fromScale: 0.97,
                                  child: WalletHeaderCard(
                                    total: savings.total,
                                    notes: [
                                      if (savings.lastMonth case final saved?)
                                        AppStrings.savedLastMonth(
                                          saved,
                                          currency,
                                        ),
                                      if (savings.joining.isPositive)
                                        AppStrings.joinsSavings(
                                          savings.joining,
                                          summary.period,
                                          currency,
                                        ),
                                    ],
                                    currency: currency,
                                    onPartner: () => showPartnerSheet(context),
                                    onAdd: () => showAddEntrySheet(context),
                                  ),
                                ),
                              ),
                              const SyncStrip(
                                width: 350,
                                padding: EdgeInsets.fromLTRB(18, 12, 0, 0),
                              ),
                              if (hasPartner) ...[
                                const SizedBox(height: 12),
                                Padding(
                                  padding: const EdgeInsets.only(left: 20),
                                  child: SizedBox(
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
                                ),
                              ],
                              const SizedBox(height: 19),
                              _Section(
                                index: 0,
                                left: WalletSpec.headerLeft,
                                spot: TourSpot.toPay,
                                header: WalletSectionHeader(
                                  title: AppStrings.toPay,
                                  tag: tag,
                                  hint: AppStrings.toPayNote,
                                  link: AppStrings.addToPay,
                                  onLink: () => showAddToPaySheet(context),
                                ),
                              ),
                              const SizedBox(height: 4),
                              _Rows(
                                left: WalletSpec.rowLeft,
                                spot: TourSpot.toPay,
                                empty: AppStrings.nothingToPay,
                                children: [
                                  if (loading) const WalletRowBone(),
                                  for (final b in bills)
                                    WalletToPayRow(
                                      key: ValueKey(b.id),
                                      item: b,
                                      currency: currency,
                                      busy: _paying.contains(b.id),
                                      onPaid: (v) => _setPaid(b, v),
                                      onTap: () => showBillSheet(context, b),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 22),
                              _Section(
                                index: 1,
                                left: WalletSpec.headerLeft,
                                spot: TourSpot.goals,
                                header: WalletSectionHeader(
                                  title: AppStrings.savingsGoal,
                                  tag: tag,
                                  hint: AppStrings.goalNote,
                                  link: AppStrings.addNewGoal,
                                  onLink: () => showAddGoalSheet(context),
                                ),
                              ),
                              const SizedBox(height: 4),
                              _Rows(
                                left: WalletSpec.rowLeft,
                                spot: TourSpot.goals,
                                empty: AppStrings.noGoals,
                                children: [
                                  if (loading) const WalletRowBone(),
                                  for (final g in goals)
                                    WalletGoalRow(
                                      key: ValueKey(g.goal.id),
                                      goal: g,
                                      latest: _latestSaving(data, g.goal.id),
                                      currency: currency,
                                      onTap: () =>
                                          showGoalSheet(context, g.goal),
                                    ),
                                ],
                              ),
                              // With the header's tap area, as far apart as
                              // the sections above.
                              const SizedBox(height: 22),
                              _Section(
                                index: 2,
                                left: WalletSpec.headerLeft,
                                header: WalletRecentHeader(
                                  newestFirst: _newestFirst,
                                  onToggle: () => setState(
                                    () => _newestFirst = !_newestFirst,
                                  ),
                                ),
                              ),
                              if (shared)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    left: WalletSpec.rowLeft,
                                  ),
                                  child: WalletMemberFilter(
                                    people: people,
                                    selected: member,
                                    onSelect: (id) =>
                                        setState(() => _member = id),
                                  ),
                                ),
                              SizedBox(height: shared ? 2 : 0),
                              Padding(
                                padding: const EdgeInsets.only(
                                  left: WalletSpec.rowLeft,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (loading)
                                      for (var i = 0; i < 3; i++) ...[
                                        if (i > 0) const SizedBox(height: 10),
                                        const WalletRowBone(),
                                      ]
                                    else if (rows.isEmpty)
                                      const WalletEmptyLine(
                                        AppStrings.nothingYet,
                                      ),
                                    for (var i = 0; i < rows.length; i++) ...[
                                      if (i > 0) const SizedBox(height: 10),
                                      EntranceMotion(
                                        key: ValueKey(
                                          '${rows[i].isExpense}${rows[i].entry.id}',
                                        ),
                                        delay: Duration(
                                          milliseconds:
                                              360 + 30 * math.min(i, 8),
                                        ),
                                        offsetY: 8,
                                        child: WalletTransactionRow(
                                          row: rows[i],
                                          name:
                                              names[rows[i].entry.categoryId] ??
                                              rows[i].entry.categoryId,
                                          currency: currency,
                                          who: whoOf(rows[i].entry.ownerId),
                                          onTap:
                                              rows[i].entry.ownerId ==
                                                  data.currentUserId
                                              ? () => showEditEntrySheet(
                                                  context,
                                                  rows[i],
                                                )
                                              : null,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              // Figma leaves 26 px, then the floating nav bar.
                              SizedBox(height: 97 + insets.bottom / scale),
                            ],
                          ),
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

  /// Unpaid bills by due date, then bills paid this month.
  static List<ToPayItem> _billsToShow(EngineData data, Scope scope) {
    final now = DateTime.now();
    bool visible(ToPayItem t) => inScope(
      ownerId: t.ownerId,
      visibility: t.visibility,
      scope: scope,
      me: data.currentUserId,
    );
    int byDue(ToPayItem a, ToPayItem b) {
      final d = a.dueDate.compareTo(b.dueDate);
      return d != 0 ? d : a.name.compareTo(b.name);
    }

    final open = data.toPayItems.where((t) => visible(t) && !t.isPaid).toList()
      ..sort(byDue);
    final paid = data.toPayItems.where((t) {
      final at = t.paidAt?.toLocal();
      return visible(t) &&
          at != null &&
          at.year == now.year &&
          at.month == now.month;
    }).toList()..sort(byDue);
    return [...open, ...paid];
  }

  /// The most recent saving put toward a goal, or zero.
  static Money _latestSaving(EngineData data, String goalId) {
    GoalContribution? last;
    for (final c in data.contributions) {
      if (c.goalId != goalId) continue;
      if (last == null || c.date.compareTo(last.date) >= 0) last = c;
    }
    return last?.amount ?? Money.zero;
  }
}

Widget _marked(TourSpot? spot, Widget child) =>
    spot == null ? child : TourMark(spot, child: child);

class _Section extends StatelessWidget {
  const _Section({
    required this.index,
    required this.left,
    required this.header,
    this.spot,
  });

  final int index;
  final double left;
  final Widget header;

  /// What Athena's tour calls it, together with the rows under it.
  final TourSpot? spot;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(left: left),
    child: SizedBox(
      width: 344,
      child: EntranceMotion(
        delay: Duration(milliseconds: 160 + 80 * index),
        offsetY: 10,
        child: _marked(spot, header),
      ),
    ),
  );
}

/// Cards with their notes, 14 px apart, or one grey line.
class _Rows extends StatelessWidget {
  const _Rows({
    required this.left,
    required this.empty,
    required this.children,
    required this.spot,
  });

  final double left;
  final String empty;
  final List<Widget> children;
  final TourSpot spot;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: left),
      child: TourMark(
        spot,
        child: GrowMotion(
          duration: const Duration(milliseconds: 260),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (children.isEmpty) WalletEmptyLine(empty),
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const SizedBox(height: 14),
                EntranceMotion(
                  delay: Duration(milliseconds: 220 + 50 * math.min(i, 6)),
                  offsetY: 10,
                  child: children[i],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
