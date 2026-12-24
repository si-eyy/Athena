import 'dart:ui' as ui;

import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/wallet/presentation/money_sheets.dart'
    show CheckPainter;
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:flutter/material.dart';

/// Values from the Figma frame "Wallet/Landing Page Private" (144:3297).
abstract final class WalletSpec {
  static const Color note = Color(0x691A1D20); // rgba(26,29,32,.41)
  static const Color rowName = Color(0x80000000);
  static const Color rowSub = Color(0x63000000);
  static const Color rowAmount = Color(0xA6000000);
  static const Color expenseBg = Color(0xFFF7CFCD);
  static const Color expenseText = Color(0xFFF04444);
  static const Color incomeBg = Color(0xFFD1F2DE);
  static const Color incomeText = Color(0xFF22A86A);
  static const Color txDate = Color(0xC9000000); // black 79%

  /// The white row cards: To Pay and Savings Goal.
  static BoxDecoration rowCard = BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: HomeSpec.cardBorder),
    boxShadow: [cssShadow(0, 1, 1.5, const Color(0x40000000))],
  );

  /// "₱ 650.00": Figma puts a space after the symbol in rows.
  static String spaced(Money m, Currency c) =>
      '${c.symbol} ${m.format(c, showSymbol: false)}';
}

/// The blue "Balance Details" card (360 x 209) with the frosted total.
class WalletHeaderCard extends StatelessWidget {
  const WalletHeaderCard({
    required this.total,
    required this.currency,
    required this.onPartner,
    required this.onAdd,
    super.key,
  });

  final Money total;
  final Currency currency;
  final VoidCallback onPartner;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 360,
      height: 209,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                gradient: const LinearGradient(
                  colors: [HomeSpec.blue, HomeSpec.headerEnd],
                ),
                border: Border.all(color: const Color(0x0A000000)),
                boxShadow: [cssShadow(0, 4, 4, const Color(0x40000000))],
              ),
            ),
          ),
          Positioned(
            left: 26,
            top: 34,
            child: Text(
              AppStrings.balanceDetails,
              style: HomeSpec.text(
                26,
                weight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          Positioned(
            left: 18,
            top: 76,
            width: 324,
            height: 111,
            child: EntranceMotion(
              delay: const Duration(milliseconds: 80),
              fromScale: 0.96,
              child: _Glass(total: total, currency: currency),
            ),
          ),
          Positioned(
            left: 294,
            top: 19,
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
          Positioned(
            left: 261,
            top: 103,
            child: EntranceMotion(
              delay: const Duration(milliseconds: 300),
              fromScale: 0.4,
              offsetY: 0,
              curve: Motion.spring,
              child: HomeAddButton(onPressed: onAdd),
            ),
          ),
        ],
      ),
    );
  }
}

class _Glass extends StatelessWidget {
  const _Glass({required this.total, required this.currency});

  final Money total;
  final Currency currency;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0x26FFFFFF),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0x40FFFFFF)),
          ),
          // Figma: text at x 35 and y 95 / 112 / 153 on the header; the
          // card sits at 18 / 76 with a 1 px border.
          child: Stack(
            children: [
              Positioned(
                left: 16,
                top: 18,
                child: Text(
                  AppStrings.totalBalance,
                  style: HomeSpec.text(
                    14,
                    weight: FontWeight.w500,
                    color: HomeSpec.balanceLabel,
                  ),
                ),
              ),
              Positioned(
                left: 16,
                top: 35,
                width: 220, // clear of the + button
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: CountUpMoney(
                    value: total,
                    currency: currency,
                    style: HomeSpec.text(
                      32,
                      weight: FontWeight.w800,
                      color: total.isNegative
                          ? const Color(0xFFFFD2CF)
                          : Colors.white,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 16,
                top: 76,
                child: Text(
                  currency.name,
                  style: HomeSpec.text(
                    12,
                    weight: FontWeight.w600,
                    color: HomeSpec.balanceLabel,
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
    this.titleX = 0,
    this.hintX = 0,
  });

  /// Figma nudges the To Pay title 4 px right and its hint 4 px left.
  final double titleX;

  /// The hint is centered in a 93 px box starting here.
  final double hintX;

  final String title;
  final String tag;
  final String hint;
  final String link;
  final VoidCallback onLink;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: titleX,
            top: 11,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$title ',
                    style: HomeSpec.text(16, weight: FontWeight.w700),
                  ),
                  TextSpan(
                    text: tag,
                    style: HomeSpec.text(
                      10,
                      weight: FontWeight.w300,
                      style: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: hintX,
            top: 32,
            width: 93,
            child: Text(
              hint,
              textAlign: TextAlign.center,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.visible,
              style: HomeSpec.text(
                8,
                weight: FontWeight.w600,
                style: FontStyle.italic,
                color: WalletSpec.note,
              ),
            ),
          ),
          Positioned(
            right: 0,
            top: 10,
            child: Semantics(
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onLink,
                child: Padding(
                  // A taller tap target around the 12 px link.
                  padding: const EdgeInsets.fromLTRB(8, 6, 0, 6),
                  child: Text(
                    link,
                    style: HomeSpec.text(10, color: HomeSpec.link),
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

/// A To Pay bill: name, due date, amount, and the Paid check (350 x 54),
/// with the note under it.
class WalletToPayRow extends StatelessWidget {
  const WalletToPayRow({
    required this.item,
    required this.currency,
    required this.busy,
    required this.onPaid,
    required this.onLongPress,
    super.key,
  });

  final ToPayItem item;
  final Currency currency;
  final bool busy;
  final ValueChanged<bool> onPaid;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final paid = item.isPaid;
    return SizedBox(
      width: 350,
      height: 70,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: 0,
            width: 350,
            height: 54,
            child: GestureDetector(
              onLongPress: onLongPress,
              child: AnimatedOpacity(
                opacity: paid ? 0.6 : 1,
                duration: const Duration(milliseconds: 200),
                child: DecoratedBox(
                  decoration: WalletSpec.rowCard,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 20,
                        top: 11,
                        width: 230,
                        child: Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              HomeSpec.text(
                                12,
                                weight: FontWeight.w800,
                                color: WalletSpec.rowName,
                              ).copyWith(
                                decoration: paid
                                    ? TextDecoration.lineThrough
                                    : TextDecoration.none,
                              ),
                        ),
                      ),
                      Positioned(
                        left: 20,
                        top: 29,
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '${AppStrings.dueLabel} ',
                                style: HomeSpec.text(
                                  10,
                                  weight: FontWeight.w800,
                                  color: WalletSpec.rowSub,
                                ),
                              ),
                              TextSpan(
                                text: AppStrings.monthDayYear(item.dueDate),
                                style: HomeSpec.text(
                                  10,
                                  weight: FontWeight.w300,
                                  color: WalletSpec.rowSub,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        right: 20,
                        top: 26,
                        child: Text(
                          WalletSpec.spaced(item.amount, currency),
                          style: HomeSpec.text(
                            12,
                            weight: FontWeight.w800,
                            color: WalletSpec.rowAmount,
                          ),
                        ),
                      ),
                      Positioned(
                        right: 40,
                        top: 9,
                        child: Text(
                          AppStrings.paid,
                          style: HomeSpec.text(
                            8,
                            weight: FontWeight.w600,
                            color: WalletSpec.rowSub,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // The check sits at x 314, y 8 on the card; the tap area is larger.
          Positioned(
            left: 304,
            top: -2,
            child: PaidCheck(
              checked: paid,
              enabled: !busy,
              label: '${AppStrings.paid}: ${item.name}',
              onChanged: onPaid,
            ),
          ),
          Positioned(
            left: 21,
            top: 59,
            child: Text(
              AppStrings.toPayNote,
              style: HomeSpec.text(8, color: WalletSpec.note),
            ),
          ),
        ],
      ),
    );
  }
}

/// Figma's 15 px "Paid" check, inside a 35 px tap target.
class PaidCheck extends StatelessWidget {
  const PaidCheck({
    required this.checked,
    required this.onChanged,
    required this.label,
    super.key,
    this.enabled = true,
  });

  final bool checked;
  final bool enabled;
  final String label;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: checked,
      enabled: enabled,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged(!checked) : null,
        child: SizedBox(
          width: 35,
          height: 35,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 15,
              height: 15,
              decoration: BoxDecoration(
                color: checked
                    ? HomeSpec.blue
                    : const Color(0x211C2434), // rgba(28,36,52,.13)
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: checked ? HomeSpec.blue : const Color(0x61000000),
                ),
              ),
              child: AnimatedScale(
                scale: checked ? 1 : 0.9,
                duration: Motion.reduced(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                curve: Motion.spring,
                child: CustomPaint(
                  painter: CheckPainter(
                    checked ? Colors.white : const Color(0x99000000),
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

/// A savings goal: name, progress against the target, and the latest
/// saving (350 x 54), with the note under it.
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
    return SizedBox(
      width: 350,
      height: 70,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: 0,
            width: 350,
            height: 54,
            child: Semantics(
              button: true,
              child: PressMotion(
                child: GestureDetector(
                  onTap: onTap,
                  child: DecoratedBox(
                    decoration: WalletSpec.rowCard,
                    child: Stack(
                      children: [
                        Positioned(
                          left: 21,
                          top: 12,
                          width: 220,
                          child: Text(
                            goal.goal.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: HomeSpec.text(
                              12,
                              weight: FontWeight.w800,
                              color: WalletSpec.rowName,
                            ),
                          ),
                        ),
                        Positioned(
                          left: 20,
                          top: 30,
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text:
                                      '${AppStrings.goalLabel} '
                                      '${goal.current.format(c)}/'
                                      '${goal.goal.target.format(c)}',
                                  style: HomeSpec.text(
                                    10,
                                    color: WalletSpec.rowSub,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          right: 21,
                          top: 19,
                          child: Text(
                            WalletSpec.spaced(latest, c),
                            style: HomeSpec.text(
                              12,
                              weight: FontWeight.w800,
                              color: goal.completed
                                  ? HomeSpec.green
                                  : WalletSpec.rowAmount,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 21,
            top: 59,
            child: Text(
              AppStrings.goalNote,
              style: HomeSpec.text(8, color: WalletSpec.note),
            ),
          ),
        ],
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
      height: 19,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: 0,
            child: Text(
              AppStrings.recentTransactions,
              style: HomeSpec.text(16, weight: FontWeight.w700),
            ),
          ),
          Positioned(
            left: 249,
            top: -6,
            child: Semantics(
              button: true,
              label: newestFirst
                  ? AppStrings.sortedByDate
                  : AppStrings.sortedOldest,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onToggle,
                child: SizedBox(
                  width: 95,
                  height: 30,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 4,
                        top: 11,
                        child: Text(
                          AppStrings.sortedByDate,
                          style: HomeSpec.text(10),
                        ),
                      ),
                      Positioned(
                        left: 81,
                        top: 13,
                        child: AnimatedRotation(
                          turns: newestFirst ? 0 : 0.5,
                          duration: const Duration(milliseconds: 220),
                          child: const CustomPaint(
                            size: Size(7, 7),
                            painter: _DownArrowPainter(),
                          ),
                        ),
                      ),
                    ],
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

/// Figma's "Arrow 1": a 6 px line pointing down with an open head.
class _DownArrowPainter extends CustomPainter {
  const _DownArrowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = HomeSpec.ink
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
  bool shouldRepaint(_DownArrowPainter oldDelegate) => false;
}

/// A transaction: red for expenses, green for income (350 x 54).
class WalletTransactionRow extends StatelessWidget {
  const WalletTransactionRow({
    required this.row,
    required this.name,
    required this.currency,
    super.key,
    this.who,
  });

  final TransactionRow row;
  final String name;
  final Currency currency;

  /// Whose row it is, in the shared view; null in "My spending".
  final String? who;

  @override
  Widget build(BuildContext context) {
    final e = row.entry;
    final out = row.isExpense;
    return Container(
      width: 350,
      height: 54,
      decoration: BoxDecoration(
        color: out ? WalletSpec.expenseBg : WalletSpec.incomeBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 21,
            top: 13,
            width: 220,
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: HomeSpec.text(
                12,
                weight: FontWeight.w800,
                color: Colors.black,
              ),
            ),
          ),
          Positioned(
            left: 21,
            top: 27,
            width: 220,
            child: Text(
              [
                AppStrings.transactionWhen(e.date, e.createdAt?.toLocal()),
                ?who,
              ].join('  ·  '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: HomeSpec.text(10, color: WalletSpec.txDate),
            ),
          ),
          Positioned(
            right: 21,
            top: 21,
            child: Text(
              '${out ? '-' : '+'} ${e.amount.format(currency)}',
              style: HomeSpec.text(
                12,
                weight: FontWeight.w800,
                color: out ? WalletSpec.expenseText : WalletSpec.incomeText,
              ),
            ),
          ),
        ],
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
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 26,
            constraints: const BoxConstraints(maxWidth: 140),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: on
                  ? const LinearGradient(
                      colors: [HomeSpec.blue, HomeSpec.headerEnd],
                    )
                  : null,
              color: on ? null : Colors.white,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: on ? Colors.transparent : HomeSpec.cardBorder,
              ),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: HomeSpec.text(
                11,
                weight: FontWeight.w700,
                color: on ? Colors.white : HomeSpec.ink,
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
        runSpacing: 8,
        children: [
          chip(null, AppStrings.everyone, AppStrings.everyone),
          for (final (id, name) in people)
            chip(id, name, AppStrings.showOnly(name)),
        ],
      ),
    );
  }
}

/// The grey line shown when a section has no rows yet.
class WalletEmptyLine extends StatelessWidget {
  const WalletEmptyLine(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 350,
      height: 54,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HomeSpec.cardBorder),
      ),
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(text, style: HomeSpec.text(10, color: HomeSpec.muted)),
    );
  }
}
