import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/core/theme/app_colors.dart';
import 'dart:ui' as ui;

import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/wallet/presentation/money_sheets.dart'
    show CheckPainter;
import 'package:athena/features/transactions/presentation/sync_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:athena/shared/widgets/skeleton.dart';
import 'package:flutter/material.dart';

/// Values from the Figma frame "Wallet/Landing Page Private" (144:3297).
abstract final class WalletSpec {
  /// Every section starts here, and its rows a little further out.
  static const double headerLeft = 24;
  static const double rowLeft = 18;

  static Color note(BuildContext c) =>
      c.pick(const Color(0xB31A1D20), AppColors.darkMuted);
  static Color rowName(BuildContext c) => c.fade(0xB3);
  static Color rowSub(BuildContext c) => c.fade(0x99);
  static Color rowAmount(BuildContext c) => c.fade(0xC9);
  static Color expenseBg(BuildContext c) =>
      c.pick(const Color(0xFFF7CFCD), AppColors.darkDangerTint);
  static Color expenseText(BuildContext c) =>
      c.pick(const Color(0xFFB42318), AppColors.darkDanger);
  static Color incomeBg(BuildContext c) =>
      c.pick(const Color(0xFFD1F2DE), AppColors.darkSuccessTint);
  static Color incomeText(BuildContext c) =>
      c.pick(const Color(0xFF146C43), AppColors.darkSuccess);
  static Color txDate(BuildContext c) => c.fade(0xC9); // black 79%

  /// The white row cards: To Pay and Savings Goal.
  static BoxDecoration rowCard(BuildContext context) => BoxDecoration(
    color: HomeSpec.card(context),
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: HomeSpec.cardBorder(context)),
    boxShadow: [cssShadow(0, 1, 1.5, const Color(0x40000000))],
  );

  /// "₱ 650.00": Figma puts a space after the symbol in rows.
  static String spaced(Money m, Currency c) =>
      '${c.symbol} ${m.format(c, showSymbol: false)}';
}

/// The blue "Balance Details" card (360 x 209) with the frosted total. It
/// grows with the text size.
class WalletHeaderCard extends StatelessWidget {
  const WalletHeaderCard({
    required this.total,
    required this.currency,
    required this.onPartner,
    required this.onAdd,
    super.key,
    this.notes = const [],
  });

  final Money total;
  final Currency currency;

  /// What was saved last month, and what joins the total next.
  final List<String> notes;
  final VoidCallback onPartner;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 360,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                gradient: LinearGradient(colors: HomeSpec.header(context)),
                border: Border.all(color: const Color(0x0A000000)),
                boxShadow: [cssShadow(0, 4, 4, const Color(0x40000000))],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 34, 18, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: const BoxConstraints(minHeight: 42),
                  // Clear of the partner button; a longer title shrinks.
                  padding: const EdgeInsets.only(left: 8, right: 56),
                  alignment: Alignment.topLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topLeft,
                    child: Text(
                      AppStrings.balanceDetails,
                      style: HomeSpec.text(
                        context,
                        26,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                Stack(
                  children: [
                    EntranceMotion(
                      delay: const Duration(milliseconds: 80),
                      fromScale: 0.96,
                      child: _Glass(
                        total: total,
                        currency: currency,
                        notes: notes,
                      ),
                    ),
                    Positioned(
                      right: 25,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: EntranceMotion(
                          delay: const Duration(milliseconds: 300),
                          fromScale: 0.4,
                          offsetY: 0,
                          curve: Motion.spring,
                          child: HomeAddButton(onPressed: onAdd),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            left: 294 - HomePartnerButton.margin,
            top: 19 - HomePartnerButton.margin,
            child: EntranceMotion(
              delay: const Duration(milliseconds: 120),
              fromScale: 0.6,
              offsetY: 0,
              curve: Motion.spring,
              child: HomePartnerButton(
                onPressed: onPartner,
                fillOpacity: 0.82,
                shadowY: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Glass extends StatelessWidget {
  const _Glass({
    required this.total,
    required this.currency,
    required this.notes,
  });

  final Money total;
  final Currency currency;
  final List<String> notes;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
        child: Container(
          width: 324,
          constraints: const BoxConstraints(minHeight: 111),
          decoration: BoxDecoration(
            color: const Color(0x26FFFFFF),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0x40FFFFFF)),
          ),
          // The right side is clear of the + button.
          padding: const EdgeInsets.fromLTRB(16, 17, 86, 17),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.totalBalance,
                style: HomeSpec.text(
                  context,
                  14,
                  weight: FontWeight.w700,
                  color: HomeSpec.balanceLabel,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Bone(
                  width: 168,
                  radius: 8,
                  onHeader: true,
                  child: CountUpMoney(
                    value: total,
                    currency: currency,
                    style: HomeSpec.text(
                      context,
                      32,
                      weight: FontWeight.w800,
                      color: total.isNegative
                          ? const Color(0xFFFFD2CF)
                          : Colors.white,
                    ),
                  ),
                ),
              ),
              Bone(
                onHeader: true,
                child: Text(
                  currency.name,
                  style: HomeSpec.text(
                    context,
                    12,
                    weight: FontWeight.w700,
                    color: HomeSpec.balanceLabel,
                  ),
                ),
              ),
              if (notes.isNotEmpty) const SizedBox(height: 6),
              for (final note in notes)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Bone(
                      width: 128,
                      onHeader: true,
                      child: SavingsNote(note),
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

/// "To Pay (Personal)" with its hint and the blue link on the right.
class WalletSectionHeader extends StatelessWidget {
  const WalletSectionHeader({
    required this.title,
    required this.tag,
    required this.hint,
    required this.link,
    required this.onLink,
    super.key,
  });

  final String title;
  final String tag;
  final String hint;
  final String link;
  final VoidCallback onLink;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$title ',
                          style: HomeSpec.text(
                            context,
                            16,
                            weight: FontWeight.w700,
                          ),
                        ),
                        TextSpan(
                          text: tag,
                          style: HomeSpec.text(
                            context,
                            12,
                            style: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    hint,
                    style: HomeSpec.text(
                      context,
                      11,
                      weight: FontWeight.w500,
                      style: FontStyle.italic,
                      color: WalletSpec.note(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Semantics(
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onLink,
              child: Padding(
                // A tap area of 44 around the 13 px link.
                padding: const EdgeInsets.fromLTRB(12, 7, 0, 20.5),
                child: Text(
                  link,
                  style: HomeSpec.text(
                    context,
                    13,
                    weight: FontWeight.w600,
                    color: HomeSpec.link(context),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The white card of a To Pay bill or a goal: 350 wide, at least 54 high
/// and as tall as its text needs, with a note under it.
class _RowCard extends StatelessWidget {
  const _RowCard({
    required this.title,
    required this.detail,
    required this.trailing,
    required this.id,
    this.done = false,
  });

  /// Whose "Waiting to sync" to show.
  final String id;

  final String title;
  final InlineSpan detail;

  /// Brings its own padding, so the Paid check can use it to be tapped.
  final Widget trailing;

  /// Paid: the name is crossed out and the text steps back.
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 350,
      constraints: const BoxConstraints(minHeight: 54),
      decoration: WalletSpec.rowCard(context),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 0, 8),
              child: _Dimmed(
                done,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:
                          HomeSpec.text(
                            context,
                            13,
                            weight: FontWeight.w800,
                            color: WalletSpec.rowName(context),
                          ).copyWith(
                            decoration: done
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                          ),
                    ),
                    const SizedBox(height: 1),
                    Text.rich(detail),
                    WaitingTag(id, color: WalletSpec.rowSub(context)),
                  ],
                ),
              ),
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}

class _Dimmed extends StatelessWidget {
  const _Dimmed(this.on, {required this.child});

  final bool on;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    opacity: on ? 0.75 : 1,
    duration: const Duration(milliseconds: 200),
    child: child,
  );
}

/// A To Pay bill: name, due date, amount, and the Paid check. Tapping it
/// opens it.
class WalletToPayRow extends StatelessWidget {
  const WalletToPayRow({
    required this.item,
    required this.currency,
    required this.busy,
    required this.onPaid,
    required this.onTap,
    super.key,
  });

  final ToPayItem item;
  final Currency currency;
  final bool busy;
  final ValueChanged<bool> onPaid;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final paid = item.isPaid;
    TextStyle due(FontWeight weight) => HomeSpec.text(
      context,
      11,
      weight: weight,
      color: WalletSpec.rowSub(context),
    );
    return Semantics(
      container: true,
      button: true,
      hint: AppStrings.openBillHint,
      child: PressMotion(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: _RowCard(
            id: item.id,
            title: item.name,
            done: paid,
            detail: TextSpan(
              children: [
                TextSpan(
                  text: '${AppStrings.dueLabel} ',
                  style: due(FontWeight.w800),
                ),
                TextSpan(
                  text: AppStrings.longDate(item.dueDate),
                  style: due(FontWeight.w400),
                ),
              ],
            ),
            trailing: PaidCheck(
              checked: paid,
              enabled: !busy,
              label: '${AppStrings.paid}: ${item.name}',
              onChanged: onPaid,
              amount: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 20, 8),
                child: _Dimmed(
                  paid,
                  child: Text(
                    WalletSpec.spaced(item.amount, currency),
                    style: HomeSpec.text(
                      context,
                      13,
                      weight: FontWeight.w800,
                      color: WalletSpec.rowAmount(context),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Paid" and its box: empty until the bill is paid, then blue with a tick.
class _PaidMark extends StatelessWidget {
  const _PaidMark({required this.checked});

  final bool checked;

  static const double box = 18;

  @override
  Widget build(BuildContext context) {
    final still = Motion.reduced(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          AppStrings.paid,
          style: HomeSpec.text(
            context,
            11,
            weight: FontWeight.w600,
            color: WalletSpec.rowSub(context),
          ),
        ),
        const SizedBox(width: 6),
        AnimatedContainer(
          duration: Duration(milliseconds: still ? 0 : 180),
          width: box,
          height: box,
          decoration: BoxDecoration(
            color: checked
                ? context.pick(HomeSpec.blue, AppColors.darkAccent)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(
              width: 1.5,
              color: checked
                  ? context.pick(HomeSpec.blue, AppColors.darkAccent)
                  : context.fade(0x99),
            ),
          ),
          child: AnimatedScale(
            scale: checked ? 1 : 0,
            duration: Duration(milliseconds: still ? 0 : 220),
            curve: Motion.spring,
            child: checked
                ? CustomPaint(
                    painter: CheckPainter(
                      context.pick(Colors.white, AppColors.navy),
                    ),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

/// The "Paid" check of a bill, over its [amount]. The check alone is too
/// small for a finger, so the whole end of the row takes the tap.
class PaidCheck extends StatelessWidget {
  const PaidCheck({
    required this.checked,
    required this.onChanged,
    required this.label,
    required this.amount,
    super.key,
    this.enabled = true,
  });

  final bool checked;
  final bool enabled;
  final String label;
  final ValueChanged<bool> onChanged;
  final Widget amount;

  @override
  Widget build(BuildContext context) {
    final onTap = enabled ? () => onChanged(!checked) : null;
    return GestureDetector(
      excludeFromSemantics: true,
      behavior: HitTestBehavior.opaque,
      // Taken but ignored while it saves, so it does not open the bill.
      onTap: onTap ?? () {},
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Semantics(
            // Its own item for VoiceOver, apart from the bill's words.
            container: true,
            checked: checked,
            enabled: enabled,
            label: label,
            excludeSemantics: true,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 20, 2),
              child: _PaidMark(checked: checked),
            ),
          ),
          amount,
        ],
      ),
    );
  }
}

/// A savings goal: name, progress against the target, and the latest
/// saving.
class WalletGoalRow extends StatelessWidget {
  const WalletGoalRow({
    required this.goal,
    required this.latest,
    required this.currency,
    required this.onTap,
    super.key,
  });

  final GoalProgress goal;
  final Money latest;
  final Currency currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = currency;
    return Semantics(
      container: true,
      button: true,
      hint: AppStrings.openGoalHint,
      child: PressMotion(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: _RowCard(
            id: goal.goal.id,
            title: goal.goal.name,
            detail: TextSpan(
              text:
                  '${AppStrings.goalLabel} '
                  '${goal.current.format(c)}/'
                  '${goal.goal.target.format(c)}',
              style: HomeSpec.text(
                context,
                11,
                color: WalletSpec.rowSub(context),
              ),
            ),
            trailing: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 20, 8),
              child: Text(
                WalletSpec.spaced(latest, c),
                style: HomeSpec.text(
                  context,
                  13,
                  weight: FontWeight.w800,
                  color: goal.completed
                      ? HomeSpec.green(context)
                      : WalletSpec.rowAmount(context),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Recent Transactions" with the "Sorted by Date" toggle and its arrow.
class WalletRecentHeader extends StatelessWidget {
  const WalletRecentHeader({
    required this.newestFirst,
    required this.onToggle,
    super.key,
  });

  final bool newestFirst;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 344,
      // Beside the title; under it when larger text needs the room.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            AppStrings.recentTransactions,
            style: HomeSpec.text(context, 16, weight: FontWeight.w700),
          ),
          Semantics(
            button: true,
            label: newestFirst
                ? AppStrings.sortedByDate
                : AppStrings.sortedOldest,
            excludeSemantics: true,
            onTap: onToggle,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 14, 6, 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        AppStrings.sortedByDate,
                        style: HomeSpec.text(context, 12),
                      ),
                    ),
                    const SizedBox(width: 6),
                    AnimatedRotation(
                      turns: newestFirst ? 0 : 0.5,
                      duration: const Duration(milliseconds: 220),
                      child: CustomPaint(
                        size: const Size(7, 7),
                        painter: _DownArrowPainter(HomeSpec.ink(context)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Figma's "Arrow 1": a 6 px line pointing down with an open head.
class _DownArrowPainter extends CustomPainter {
  const _DownArrowPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final x = size.width / 2;
    canvas
      ..drawLine(Offset(x, 0.5), Offset(x, size.height - 0.5), p)
      ..drawPath(
        Path()
          ..moveTo(x - 2.6, size.height - 3)
          ..lineTo(x, size.height - 0.5)
          ..lineTo(x + 2.6, size.height - 3),
        p,
      );
  }

  @override
  bool shouldRepaint(_DownArrowPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// A transaction: red for expenses, green for income. 350 wide, at least
/// 54 high. Yours open to be changed.
class WalletTransactionRow extends StatelessWidget {
  const WalletTransactionRow({
    required this.row,
    required this.name,
    required this.currency,
    super.key,
    this.who,
    this.onTap,
  });

  final TransactionRow row;
  final String name;
  final Currency currency;

  /// Whose row it is, in the shared view; null in "My spending".
  final String? who;

  /// Opens it to edit; null for your partner's.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final e = row.entry;
    final out = row.isExpense;
    return EntryTap(
      onTap: onTap,
      child: Container(
        width: 350,
        constraints: const BoxConstraints(minHeight: 54),
        decoration: BoxDecoration(
          color: out
              ? WalletSpec.expenseBg(context)
              : WalletSpec.incomeBg(context),
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: HomeSpec.text(
                      context,
                      13,
                      weight: FontWeight.w800,
                      color: context.fade(0xFF),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    [
                      AppStrings.transactionWhen(
                        e.date,
                        e.createdAt?.toLocal(),
                      ),
                      ?who,
                    ].join(' · '),
                    style: HomeSpec.text(
                      context,
                      11,
                      color: WalletSpec.txDate(context),
                    ),
                  ),
                  WaitingTag(e.id, color: WalletSpec.txDate(context)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${out ? '-' : '+'} ${e.amount.format(currency)}',
              style: HomeSpec.text(
                context,
                13,
                weight: FontWeight.w800,
                color: out
                    ? WalletSpec.expenseText(context)
                    : WalletSpec.incomeText(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared view: "All", you, your partner. Picks whose transactions the
/// list shows.
class WalletMemberFilter extends StatelessWidget {
  const WalletMemberFilter({
    required this.people,
    required this.selected,
    required this.onSelect,
    super.key,
  });

  /// (user id, name), you first.
  final List<(String, String)> people;

  /// Null: everyone.
  final String? selected;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    Widget chip(String? id, String label, String semantics) {
      final on = selected == id;
      return Semantics(
        button: true,
        selected: on,
        label: semantics,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onSelect(id),
          // The 26 px chip in a tap area of 44.
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              constraints: const BoxConstraints(
                minHeight: 26,
                minWidth: 44,
                maxWidth: 220,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                gradient: on
                    ? LinearGradient(colors: HomeSpec.header(context))
                    : null,
                color: on ? null : HomeSpec.card(context),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: on ? Colors.transparent : HomeSpec.cardBorder(context),
                ),
              ),
              child: Text(
                label,
                maxLines: 1,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: HomeSpec.text(
                  context,
                  12,
                  weight: FontWeight.w700,
                  color: on ? Colors.white : HomeSpec.ink(context),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: 350,
      child: Wrap(
        spacing: 8,
        children: [
          chip(null, AppStrings.everyone, AppStrings.everyone),
          for (final (id, name) in people)
            chip(id, name, AppStrings.showOnly(name)),
        ],
      ),
    );
  }
}

/// A row that has not loaded, on the same 350 x 54 card.
class WalletRowBone extends StatelessWidget {
  const WalletRowBone({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: 350,
    height: 54,
    padding: const EdgeInsets.symmetric(horizontal: 20),
    decoration: WalletSpec.rowCard(context),
    child: const Row(
      children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Bone(solid: true, child: SizedBox(width: 104, height: 10)),
              SizedBox(height: 8),
              Bone(solid: true, child: SizedBox(width: 142, height: 7)),
            ],
          ),
        ),
        Bone(solid: true, child: SizedBox(width: 58, height: 10)),
      ],
    ),
  );
}

/// The grey line shown when a section has no rows yet.
class WalletEmptyLine extends StatelessWidget {
  const WalletEmptyLine(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 350,
      constraints: const BoxConstraints(minHeight: 54),
      decoration: BoxDecoration(
        color: HomeSpec.card(context).withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HomeSpec.cardBorder(context)),
      ),
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Text(
        text,
        style: HomeSpec.text(context, 13, color: HomeSpec.muted(context)),
      ),
    );
  }
}
