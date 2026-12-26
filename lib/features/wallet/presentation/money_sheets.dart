import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/core/theme/app_colors.dart';
import 'dart:math' as math;

import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/profile/application/my_profile.dart';
import 'package:athena/features/transactions/application/money_controller.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_avatar.dart';
import 'package:athena/shared/widgets/athena_snack.dart';
import 'package:athena/shared/widgets/figma_canvas.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// The Add sheets, built to the Figma frames "Wallet/Add Page Private"
// (144:3405), "Wallet/Add To Pay Private" (144:4575) and "Wallet/Goal
// Private" (144:4715). Like Home, each is laid out on the 390 px frame and
// scaled to the screen width. x values are on the screen; y values are
// from the top of the blue panel.

/// Opens Add on the Expenses tab, or on Income with [income].
Future<void> showAddEntrySheet(BuildContext context, {bool income = false}) =>
    _showSheet(context, AddEntrySheet(startOnIncome: income));

/// Add, ready for a budget amount. [period] is the one it has now.
Future<void> showBudgetSheet(BuildContext context, [PeriodType? period]) =>
    _showSheet(
      context,
      AddEntrySheet(startOnIncome: true, startOnBudget: true, period: period),
    );

Future<void> showAddToPaySheet(BuildContext context) =>
    _showSheet(context, const AddToPaySheet());

Future<void> showAddGoalSheet(BuildContext context) =>
    _showSheet(context, const AddGoalSheet());

Future<void> showGoalSheet(BuildContext context, Goal goal) =>
    _showSheet(context, GoalSavingsSheet(goal: goal));

/// Opens a bill to change it, mark it as paid or delete it.
Future<void> showBillSheet(BuildContext context, ToPayItem item) =>
    _showSheet(context, BillSheet(item: item));

/// Opens one of your own entries to change or delete it.
Future<void> showEditEntrySheet(BuildContext context, TransactionRow row) =>
    _showSheet(context, EditEntrySheet(row: row));

Future<void> _showSheet(BuildContext context, Widget sheet) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      barrierColor: const Color(0x591A1D20),
      builder: (context) => _SheetScaler(child: sheet),
    );

/// The friendly text for a failed write.
String moneyErrorText(Object error) => switch (error) {
  MoneyFailure(kind: MoneyFailureKind.network) => AppStrings.moneyOffline,
  MoneyFailure(kind: MoneyFailureKind.notAllowed) => AppStrings.moneyNotAllowed,
  _ => AppStrings.moneyUnknown,
};

/// Athena's avatar for a failed write.
AthenaNotice moneyErrorNotice(Object error) => switch (error) {
  MoneyFailure(kind: MoneyFailureKind.network) => AthenaNotice.offline,
  MoneyFailure(kind: MoneyFailureKind.notAllowed) => AthenaNotice.notAllowed,
  _ => AthenaNotice.error,
};

/// Athena's avatar for a message from [moneyErrorText].
AthenaNotice _noticeForText(String text) => switch (text) {
  AppStrings.moneyOffline => AthenaNotice.offline,
  AppStrings.moneyNotAllowed => AthenaNotice.notAllowed,
  _ => AthenaNotice.error,
};

/// Says what happened on the [page] under a closed sheet, with Undo when
/// it can be taken back.
void _tell(BuildContext page, String text, [Future<void> Function()? undo]) {
  if (!page.mounted) return;
  showAthenaSnack(
    page,
    aboveNav: true,
    notice: AthenaNotice.hello,
    text: text,
    actionLabel: undo == null ? null : AppStrings.undo,
    onAction: undo == null
        ? null
        : () async {
            try {
              await undo();
            } on Object catch (e) {
              if (!page.mounted) return;
              showAthenaSnack(
                page,
                aboveNav: true,
                notice: moneyErrorNotice(e),
                text: moneyErrorText(e),
              );
            }
          },
  );
}

/// Asks before something that Undo cannot bring back.
Future<bool> _confirmDelete(
  BuildContext context, {
  required String title,
  required String body,
}) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text(AppStrings.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text(AppStrings.delete),
        ),
      ],
    ),
  );
  return yes ?? false;
}

/// The phone's calendar for a due date, open on [current].
Future<CalendarDate?> _pickDueDate(
  BuildContext context,
  CalendarDate? current,
) async {
  final now = DateTime.now();
  final picked = await showDatePicker(
    context: context,
    initialDate: current == null
        ? now
        : DateTime(current.year, current.month, current.day),
    firstDate: DateTime(math.min(current?.year ?? now.year, now.year - 1)),
    lastDate: DateTime(
      math.max(current?.year ?? now.year, now.year + 5),
      12,
      31,
    ),
  );
  return picked == null ? null : CalendarDate.fromDateTime(picked);
}

/// Values from the Add sheets.
abstract final class SheetSpec {
  static const double frameWidth = 390;
  static Color handle(BuildContext c) =>
      c.pick(const Color(0xFF2E4399), const Color(0xFF9DB4E8));
  static const Color title = Colors.white;
  static Color fieldLabel(BuildContext c) => c.fade(0x99);
  static Color fieldValue(BuildContext c) =>
      c.pick(const Color(0xCC1A1D20), AppColors.darkText);
  static Color opInk(BuildContext c) =>
      c.pick(const Color(0xFF2E4399), AppColors.darkAccent);

  /// Three columns of 112 x 42 keys, 7 px apart, rows 50 px apart, with
  /// 20 px on both sides.
  static const double keysLeft = 20;
  static const double keysWidth = 350;
  static const List<double> keyX = [20, 139, 258];
  static const List<List<String>> keys = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    [kKeypadDot, '0', kCalcBackspace],
  ];

  /// The keypad panel is 334 tall: operators on top, keys from 54, the
  /// action button at 262. It runs on under the phone's home indicator.
  static const double keypadHeight = 334;

  /// The same panel with only the button.
  static const double footerHeight = 104;

  /// The least a finger needs. Smaller buttons keep their look and take
  /// taps around it.
  static const double tap = 44;

  /// Cancel fits beside the title; with larger text it goes above.
  static bool cancelBeside(BuildContext c) =>
      MediaQuery.textScalerOf(c).scale(100) <= 120;
}

/// Scales the 390 px wide sheet to the screen and keeps it clear of the
/// on-screen keyboard.
class _SheetScaler extends StatelessWidget {
  const _SheetScaler({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final scale = math.min(box.maxWidth / SheetSpec.frameWidth, 1.25);
        final keyboard = MediaQuery.viewInsetsOf(context).bottom;
        return SingleChildScrollView(
          padding: EdgeInsets.only(bottom: keyboard),
          child: Center(
            child: SizedBox(
              width: SheetSpec.frameWidth * scale,
              child: FittedBox(
                fit: BoxFit.fitWidth,
                alignment: Alignment.topCenter,
                child: SizedBox(width: SheetSpec.frameWidth, child: child),
              ),
            ),
          ),
        );
      },
    );
  }
}

Duration _anim(BuildContext context, int ms) =>
    Motion.reduced(context) ? Duration.zero : Duration(milliseconds: ms);

/// The blue panel: Figma's "Header Area Gradient", 397 wide from x -6,
/// radius 39, with the drag handle on top. Under it a title or tabs, the
/// frosted [group] of fields, then the [keypad], which runs on under the
/// phone's home indicator. It is as tall as its text needs.
class SheetPanel extends StatelessWidget {
  const SheetPanel({
    required this.top,
    required this.group,
    required this.keypad,
    super.key,
    this.keypadHeight = SheetSpec.keypadHeight,
  });

  /// [SheetTitle], or tabs.
  final Widget top;
  final Widget group;
  final Widget keypad;
  final double keypadHeight;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return SizedBox(
      width: SheetSpec.frameWidth,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -6,
            top: 0,
            width: 397,
            bottom: 0,
            child: LayoutBuilder(
              builder: (context, box) => DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(39),
                  ),
                  border: Border.all(color: const Color(0x38000000)),
                  gradient: cssLinearGradient(
                    degrees: 114.54,
                    size: Size(397, box.maxHeight),
                    colors: HomeSpec.header(context),
                    stops: const [0.2309, 0.6934],
                  ),
                ),
              ),
            ),
          ),
          // The 58 x 6 handle, 24 px from the top. Swiping down or tapping
          // it closes the sheet, as Cancel does.
          Positioned(
            left: 0,
            right: 0,
            top: 5,
            child: Center(
              child: ExcludeSemantics(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).maybePop(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 19,
                    ),
                    child: Container(
                      width: 58,
                      height: 6,
                      decoration: BoxDecoration(
                        color: SheetSpec.handle(context),
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 38),
              top,
              GrowMotion(
                duration: const Duration(milliseconds: 260),
                child: group,
              ),
              const SizedBox(height: 20),
              SizedBox(height: keypadHeight + bottom, child: keypad),
            ],
          ),
          Positioned(
            left: 8,
            top: SheetSpec.cancelBeside(context) ? 38 : 5,
            child: const _SheetCancel(),
          ),
        ],
      ),
    );
  }
}

/// Cancel, at the top left of every sheet.
class _SheetCancel extends StatelessWidget {
  const _SheetCancel();

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).maybePop(),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: SheetSpec.tap),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              AppStrings.cancel,
              style: HomeSpec.text(
                context,
                15,
                weight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A sheet title such as "To Pay".
class SheetTitle extends StatelessWidget {
  const SheetTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    // Clear of Cancel, and still in the middle.
    final side = SheetSpec.cancelBeside(context) ? 84.0 : 20.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(side, 11, side, 15),
      child: Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: HomeSpec.text(
          context,
          17,
          weight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// The frosted group the fields sit on, in line with the keypad's keys.
class SheetGroup extends StatelessWidget {
  const SheetGroup({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: SheetSpec.keysWidth,
      decoration: BoxDecoration(
        color: const Color(0x26FFFFFF),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x40FFFFFF)),
      ),
      // The fields are 317 wide.
      padding: const EdgeInsets.fromLTRB(15.5, 12, 15.5, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

/// "ADD INCOME" with its [action] on the right, or under it when larger
/// text needs the room.
class SheetSectionHeader extends StatelessWidget {
  const SheetSectionHeader(this.text, {required this.action, super.key});

  final String text;
  final Widget action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 9, right: 4),
    child: SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            text,
            style: HomeSpec.text(
              context,
              14,
              weight: FontWeight.w700,
              color: SheetSpec.title,
            ),
          ),
          action,
        ],
      ),
    ),
  );
}

/// A small button on the blue: red words on white.
class SheetDeleteButton extends StatelessWidget {
  const SheetDeleteButton({
    required this.label,
    required this.onTap,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => _SheetPill(
    icon: Icons.delete_outline_rounded,
    label: label,
    ink: context.pick(const Color(0xFFB42318), AppColors.darkDanger),
    onTap: onTap,
  );
}

/// A white pill on the blue, with an icon and coloured words.
class _SheetPill extends StatelessWidget {
  const _SheetPill({
    required this.icon,
    required this.label,
    required this.ink,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color ink;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: PressMotion(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
              decoration: BoxDecoration(
                color: context.pick(
                  const Color(0xF2FFFFFF),
                  AppColors.darkCard,
                ),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 16, color: ink),
                  const SizedBox(width: 5),
                  Text(
                    label,
                    style: HomeSpec.text(
                      context,
                      13,
                      weight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "SHARE WITH PARTNER" and its box: empty, or with a tick.
class SheetShareToggle extends StatelessWidget {
  const SheetShareToggle({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      checked: value,
      label: AppStrings.shareWithPartner,
      excludeSemantics: true,
      onTap: () => onChanged(!value),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Container(
          constraints: const BoxConstraints(minHeight: SheetSpec.tap),
          padding: const EdgeInsets.fromLTRB(12, 8, 5, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  AppStrings.shareWithPartner,
                  style: HomeSpec.text(
                    context,
                    11,
                    weight: FontWeight.w700,
                    color: SheetSpec.title,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              AnimatedContainer(
                duration: _anim(context, 160),
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: value ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: AnimatedOpacity(
                  opacity: value ? 1 : 0,
                  duration: _anim(context, 160),
                  child: const CustomPaint(
                    painter: CheckPainter(HomeSpec.blue),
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

/// A white field, 317 wide: its [label] over its value, and a ▼ when it
/// opens a list. At least [minHeight] tall, and as tall as its text needs.
class _FieldBox extends StatelessWidget {
  const _FieldBox({
    required this.minHeight,
    required this.label,
    required this.child,
    this.active = false,
    this.missing = false,
    this.opens = false,
    this.result,
  });

  /// Left empty when the button was tapped: outlined in red.
  final bool missing;
  final double minHeight;
  final String label;
  final Widget child;
  final bool active;
  final bool opens;

  /// "= ₱150.00", across from the label.
  final String? result;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: _anim(context, 160),
      width: 317,
      constraints: BoxConstraints(minHeight: minHeight),
      decoration: BoxDecoration(
        color: context.pick(const Color(0xF2FFFFFF), const Color(0xE61C2542)),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: active
              ? context.pick(HomeSpec.blue, AppColors.darkAccent)
              : Colors.transparent,
        ),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          width: 2,
          color: missing
              ? context.pick(AppColors.danger, AppColors.darkDanger)
              : Colors.transparent,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(14.5, 7, 12, 7),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      label,
                      style: HomeSpec.text(
                        context,
                        11,
                        weight: FontWeight.w500,
                        color: SheetSpec.fieldLabel(context),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: result == null
                          ? const SizedBox.shrink()
                          : FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                result!,
                                style: HomeSpec.text(
                                  context,
                                  12,
                                  weight: FontWeight.w700,
                                  color: HomeSpec.accent(context),
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
                child,
              ],
            ),
          ),
          if (opens)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: CustomPaint(
                size: const Size(9, 7),
                painter: _TrianglePainter(SheetSpec.fieldValue(context)),
              ),
            ),
        ],
      ),
    );
  }
}

/// What was picked in a field, or the grey hint until then.
class _FieldValue extends StatelessWidget {
  const _FieldValue({required this.value, required this.hint});

  final String? value;
  final String hint;

  @override
  Widget build(BuildContext context) => Text(
    value ?? hint,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: value == null
        ? HomeSpec.text(context, 13, color: SheetSpec.fieldLabel(context))
        : HomeSpec.text(
            context,
            14,
            weight: FontWeight.w600,
            color: SheetSpec.fieldValue(context),
          ),
  );
}

/// An amount the keypad types into (317 x 63). Tap it to type there.
class SheetAmountField extends StatelessWidget {
  const SheetAmountField({
    required this.label,
    required this.text,
    required this.active,
    required this.onTap,
    super.key,
    this.result,
    this.replacing = false,
    this.missing = false,
  });

  final String label;
  final String text;
  final bool active;
  final VoidCallback onTap;
  final bool missing;

  /// "= ₱150.00" when [text] is a sum.
  final String? result;

  /// The next digit starts a new amount, shown like selected text.
  final bool replacing;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: label,
      value: result == null ? text : '$text $result',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: _FieldBox(
          minHeight: 63,
          label: label,
          active: active,
          missing: missing,
          result: result,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: replacing
                    ? HomeSpec.accent(context).withValues(alpha: 0.2)
                    : null,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                text,
                maxLines: 1,
                style: HomeSpec.text(
                  context,
                  18,
                  color: SheetSpec.fieldValue(context),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A pick-one field with Figma's ▼ (317 x 56).
class SheetChoiceField<T> extends StatelessWidget {
  const SheetChoiceField({
    required this.label,
    required this.hint,
    required this.options,
    required this.value,
    required this.onSelected,
    super.key,
    this.missing = false,
  });

  final String label;
  final String hint;
  final bool missing;

  /// Value to display name, in menu order.
  final Map<T, String> options;
  final T? value;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final chosen = value == null ? null : options[value];
    return PopupMenuButton<T>(
      tooltip: label,
      position: PopupMenuPosition.under,
      color: HomeSpec.card(context),
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      constraints: const BoxConstraints(minWidth: 200),
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final e in options.entries)
          PopupMenuItem<T>(
            value: e.key,
            height: SheetSpec.tap,
            child: Text(
              e.value,
              style: HomeSpec.text(
                context,
                13,
                weight: e.key == value ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
      ],
      child: _FieldBox(
        minHeight: 56,
        label: label,
        missing: missing,
        opens: true,
        child: _FieldValue(value: chosen, hint: hint),
      ),
    );
  }
}

/// A tap-to-pick field that is not a menu, such as the due date.
class SheetTapField extends StatelessWidget {
  const SheetTapField({
    required this.label,
    required this.hint,
    required this.value,
    required this.onTap,
    super.key,
    this.missing = false,
  });

  final String label;
  final String hint;
  final String? value;
  final VoidCallback onTap;
  final bool missing;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      value: value,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: _FieldBox(
          minHeight: 56,
          label: label,
          missing: missing,
          opens: true,
          child: _FieldValue(value: value, hint: hint),
        ),
      ),
    );
  }
}

/// A typed name (317 x 56) such as "Electric Bill".
class SheetNameField extends StatelessWidget {
  const SheetNameField({
    required this.controller,
    super.key,
    this.onChanged,
    this.label = AppStrings.nameLabel,
    this.missing = false,
  });

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final String label;
  final bool missing;

  @override
  Widget build(BuildContext context) {
    return _FieldBox(
      minHeight: 56,
      label: label,
      missing: missing,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        maxLength: 60,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        cursorColor: HomeSpec.accent(context),
        style: HomeSpec.text(
          context,
          14,
          weight: FontWeight.w600,
          color: SheetSpec.fieldValue(context),
        ),
        decoration: InputDecoration(
          isDense: true,
          counterText: '',
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 2),
          hintText: AppStrings.nameHint,
          hintStyle: HomeSpec.text(
            context,
            13,
            color: SheetSpec.fieldLabel(context),
          ),
        ),
      ),
    );
  }
}

/// A tick, drawn to fill its box.
class CheckPainter extends CustomPainter {
  const CheckPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.27, h * 0.52)
        ..lineTo(w * 0.44, h * 0.68)
        ..lineTo(w * 0.74, h * 0.32),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(CheckPainter oldDelegate) => oldDelegate.color != color;
}

class _TrianglePainter extends CustomPainter {
  const _TrianglePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width / 2, size.height)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_TrianglePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// The calculator: a soft white panel with + − × ÷ on top, twelve keys
/// and the action button. It fills the sheet from side to side and down to
/// the bottom of the screen.
class SheetKeypad extends StatelessWidget {
  const SheetKeypad({
    required this.onKey,
    required this.buttonLabel,
    required this.onSubmit,
    super.key,
    this.pendingOp,
    this.busy = false,
    this.error,
    this.asking = false,
  });

  final ValueChanged<String> onKey;
  final String buttonLabel;

  /// The operator waiting for its number, shown highlighted.
  final String? pendingOp;

  final VoidCallback onSubmit;
  final bool busy;
  final String? error;

  /// [error] asks for a field left empty; nothing went wrong.
  final bool asking;

  @override
  Widget build(BuildContext context) {
    // The keys are large already and keep their places: their text grows
    // up to half again.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.5,
      child: SizedBox.expand(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const _KeypadPanel(),
            for (var i = 0; i < kCalcOps.length; i++)
              Positioned(
                left: SheetSpec.keysLeft + SheetSpec.keysWidth / 4 * i,
                top: 6,
                child: _OpKey(
                  op: kCalcOps[i],
                  pending: pendingOp == kCalcOps[i],
                  onTap: onKey,
                ),
              ),
            for (var r = 0; r < SheetSpec.keys.length; r++)
              for (var c = 0; c < 3; c++)
                Positioned(
                  // The key's tap area, half the gaps around it included.
                  left: SheetSpec.keyX[c] - 3.5,
                  top: 50 + 50.0 * r,
                  child: _Key(label: SheetSpec.keys[r][c], onTap: onKey),
                ),
            Positioned(
              left: SheetSpec.keysLeft,
              right: SheetSpec.keysLeft,
              top: 257.5,
              child: _SheetAction(
                label: buttonLabel,
                busy: busy,
                onPressed: onSubmit,
                error: error,
                asking: asking,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The keypad's panel with only its button, for a sheet with nothing to
/// type.
class SheetFooter extends StatelessWidget {
  const SheetFooter({
    required this.buttonLabel,
    required this.onSubmit,
    super.key,
    this.busy = false,
    this.error,
  });

  final String buttonLabel;
  final VoidCallback onSubmit;
  final bool busy;
  final String? error;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.5,
    child: SizedBox.expand(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const _KeypadPanel(),
          Positioned(
            left: SheetSpec.keysLeft,
            right: SheetSpec.keysLeft,
            top: 17.5,
            child: _SheetAction(
              label: buttonLabel,
              busy: busy,
              onPressed: onSubmit,
              error: error,
            ),
          ),
        ],
      ),
    ),
  );
}

/// The soft white panel behind the keys.
class _KeypadPanel extends StatelessWidget {
  const _KeypadPanel();

  @override
  Widget build(BuildContext context) => Positioned(
    // 1 px over the sides and the end, so the outline shows only along the
    // top.
    left: -1,
    right: -1,
    top: 0,
    bottom: -1,
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(
          color: context.pick(const Color(0xCCFFFFFF), AppColors.darkBorder),
        ),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            HomeSpec.card(context),
            context.pick(const Color(0xFFEFF6FC), const Color(0xFF162040)),
            context.pick(const Color(0xFFD5E3F3), AppColors.darkBottom),
          ],
          stops: const [0, 0.55, 1],
        ),
      ),
    ),
  );
}

/// The sheet's button, and under it why nothing was saved.
class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.label,
    required this.busy,
    required this.onPressed,
    required this.error,
    this.asking = false,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;
  final String? error;
  final bool asking;

  @override
  Widget build(BuildContext context) {
    final red = context.pick(const Color(0xFFB42318), AppColors.darkDanger);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ActionButton(label: label, busy: busy, onPressed: onPressed),
        AnimatedSwitcher(
          duration: _anim(context, 200),
          child: error == null
              ? const SizedBox.shrink()
              : Semantics(
                  key: ValueKey(error),
                  container: true,
                  liveRegion: true,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AthenaAvatar(
                        notice: asking
                            ? AthenaNotice.hello
                            : _noticeForText(error!),
                        size: 22,
                        ring: context.pick(
                          const Color(0xFFD64545),
                          AppColors.darkDanger,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          error!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: HomeSpec.text(
                            context,
                            12,
                            weight: FontWeight.w600,
                            color: red,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

/// + − × ÷: a plain sign, with a soft pill while it waits for a number.
class _OpKey extends StatelessWidget {
  const _OpKey({required this.op, required this.pending, required this.onTap});

  final String op;
  final bool pending;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final spoken = switch (op) {
      kCalcPlus => AppStrings.keypadPlus,
      kCalcMinus => AppStrings.keypadMinus,
      kCalcTimes => AppStrings.keypadTimes,
      _ => AppStrings.keypadDivide,
    };
    return Semantics(
      button: true,
      selected: pending,
      label: spoken,
      excludeSemantics: true,
      child: PressMotion(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onTap(op),
          child: SizedBox(
            width: SheetSpec.keysWidth / 4,
            height: SheetSpec.tap,
            child: Center(
              child: AnimatedContainer(
                duration: _anim(context, 160),
                width: 52,
                height: 30,
                decoration: BoxDecoration(
                  color: pending
                      ? HomeSpec.accent(context).withValues(alpha: 0.14)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(15),
                ),
                alignment: Alignment.center,
                child: Text(
                  op,
                  style: HomeSpec.text(
                    context,
                    24,
                    weight: pending ? FontWeight.w600 : FontWeight.w400,
                    color: pending
                        ? HomeSpec.accent(context)
                        : SheetSpec.opInk(context).withValues(alpha: 0.7),
                    height: 1,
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

/// A soft white key (112 x 42 in a tap area of 119 x 50). Backspace deletes; holding it clears.
class _Key extends StatelessWidget {
  const _Key({required this.label, required this.onTap});

  final String label;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final back = label == kCalcBackspace;
    final spoken = switch (label) {
      kKeypadDot => AppStrings.keypadDot,
      kCalcBackspace => AppStrings.keypadBackspace,
      _ => label,
    };
    return Semantics(
      button: true,
      label: spoken,
      hint: back ? AppStrings.keypadBackspaceHint : null,
      excludeSemantics: true,
      child: PressMotion(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onTap(label),
          onLongPress: back ? () => onTap(kKeypadClear) : null,
          child: Container(
            width: 112,
            height: 42,
            margin: const EdgeInsets.symmetric(horizontal: 3.5, vertical: 4),
            decoration: BoxDecoration(
              color: context.pick(
                Colors.white.withValues(alpha: 0.92),
                AppColors.darkTrack,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: context.pick(Colors.white, const Color(0xFF38456F)),
              ),
              boxShadow: [
                cssShadow(0, 3, 10, const Color(0x245B7ABB)),
                cssShadow(
                  0,
                  -1,
                  2,
                  context.pick(const Color(0xCCFFFFFF), Colors.transparent),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: back
                ? Icon(
                    Icons.backspace_outlined,
                    size: 21,
                    color: HomeSpec.accent(context),
                  )
                : Text(
                    label,
                    style: HomeSpec.text(
                      context,
                      22,
                      weight: FontWeight.w500,
                      color: HomeSpec.accent(context),
                      height: 1,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    const size = Size(SheetSpec.keysWidth, 35);
    return Semantics(
      button: true,
      enabled: !busy,
      label: label,
      excludeSemantics: true,
      child: PressMotion(
        enabled: !busy,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: busy ? null : onPressed,
          child: SizedBox(
            height: SheetSpec.tap,
            child: Center(
              child: Container(
                width: size.width,
                height: size.height,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(50),
                  gradient: cssLinearGradient(
                    degrees: 66.28,
                    size: size,
                    colors: context.isDark
                        ? const [AppColors.darkCtaStart, AppColors.darkCtaEnd]
                        : const [AppColors.buttonStart, AppColors.buttonEnd],
                    stops: const [0, 1],
                  ),
                  boxShadow: [cssShadow(0, 4, 10.8, const Color(0x40000000))],
                ),
                alignment: Alignment.center,
                child: busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          style: HomeSpec.text(
                            context,
                            14,
                            weight: FontWeight.w700,
                            color: Colors.white,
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

/// Shared state for every sheet: which amount the keypad types into, the
/// typed amounts, busy and error.
mixin _SheetForm<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  final Map<String, CalcState> amounts = {};
  late String activeAmount;
  bool busy = false;
  String? error;

  /// The field that was empty when the button was tapped.
  String? missing;

  /// Points to an empty [field] and says what it needs. An amount is also
  /// the one the keypad types into next.
  void needs(String field, String message) {
    setState(() {
      missing = field;
      error = message;
      if (message == AppStrings.needAmount ||
          message == AppStrings.needTarget) {
        activeAmount = field;
      }
    });
    _showError();
  }

  /// Runs [change] and takes the last message away.
  void change([VoidCallback? change]) => setState(() {
    missing = null;
    error = null;
    change?.call();
  });

  Currency get currency => ref.watch(myCurrencyProvider);

  CalcState _calc(String key) => amounts[key] ?? const CalcState();

  Money amountOf(String key) => _calc(key).amount(currency);

  String textOf(String key) => _calc(key).display(currency);

  /// "= ₱150.00" under a sum, or null for a single number.
  String? resultOf(String key) {
    final calc = _calc(key);
    if (!calc.hasOp) return null;
    final v = calc.value(currency);
    return v == null ? '= —' : '= ${v.format(currency)}';
  }

  String? get pendingOp => _calc(activeAmount).pendingOp;

  /// The amount as it was when the sheet opened: the next digit starts a
  /// new one. + or the backspace key works on it instead.
  bool replacing = false;

  void press(String key) => change(() {
    final fresh = replacing && key != kCalcBackspace && !CalcState.isOp(key)
        ? const CalcState()
        : _calc(activeAmount);
    replacing = false;
    amounts[activeAmount] = calcReduce(fresh, key, currency);
  });

  bool get sharedByDefault => ref.read(effectiveScopeProvider) == Scope.ours;

  MoneyController get money => ref.read(moneyProvider.notifier);

  /// With larger text the error can be below the screen: scroll to it.
  void _showError() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    final position = Scrollable.maybeOf(context)?.position;
    if (position == null || position.extentAfter <= 0) return;
    position.animateTo(
      position.maxScrollExtent,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
    );
  });

  /// Writes, then closes the sheet. False when it could not be saved: the
  /// sheet stays open and says why.
  Future<bool> save(Future<void> Function() write) async {
    setState(() {
      busy = true;
      error = null;
      missing = null;
    });
    try {
      await write();
      // Closed with Cancel while it was saving: leave the page under it.
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
        Navigator.of(context).pop();
      }
      return true;
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = moneyErrorText(e);
        });
        _showError();
      }
      return false;
    }
  }
}

/// Add: the Expenses tab, or Income with a budget below it.
class AddEntrySheet extends ConsumerStatefulWidget {
  const AddEntrySheet({
    super.key,
    this.startOnIncome = false,
    this.startOnBudget = false,
    this.period,
  });

  final bool startOnIncome;

  /// With [startOnIncome]: the keypad types the budget first.
  final bool startOnBudget;

  /// The budget period chosen already.
  final PeriodType? period;

  @override
  ConsumerState<AddEntrySheet> createState() => _AddEntrySheetState();
}

class _AddEntrySheetState extends ConsumerState<AddEntrySheet>
    with _SheetForm<AddEntrySheet> {
  late bool income = widget.startOnIncome;
  String? expenseCategory;
  String? incomeCategory;
  late PeriodType? period = widget.period;
  late bool shareExpense;
  late bool shareIncome;
  late bool shareBudget;

  @override
  void initState() {
    super.initState();
    activeAmount = !income
        ? 'expense'
        : widget.startOnBudget
        ? 'budget'
        : 'income';
    shareExpense = shareIncome = shareBudget = sharedByDefault;
  }

  void _tab(bool toIncome) => setState(() {
    income = toIncome;
    error = null;
    missing = null;
    activeAmount = toIncome ? 'income' : 'expense';
  });

  void _submit() {
    if (!income) {
      final category = expenseCategory;
      if (!amountOf('expense').isPositive) {
        return needs('expense', AppStrings.needAmount);
      }
      if (category == null) return needs('category', AppStrings.needCategory);
      save(
        () => money.addExpense(
          categoryId: category,
          amount: amountOf('expense'),
          shared: shareExpense,
        ),
      );
      return;
    }
    // Each half needs both its amount and its choice; at least one half.
    final hasIncome = amountOf('income').isPositive;
    final hasBudget = amountOf('budget').isPositive;
    if (!hasIncome && !hasBudget) {
      final budgetOnly = period != null && incomeCategory == null;
      return needs(budgetOnly ? 'budget' : 'income', AppStrings.needAmount);
    }
    if (hasIncome && incomeCategory == null) {
      return needs('category', AppStrings.needCategory);
    }
    if (hasBudget && period == null) {
      return needs('period', AppStrings.needPeriod);
    }
    save(() async {
      if (hasIncome) {
        await money.addIncome(
          categoryId: incomeCategory!,
          amount: amountOf('income'),
          shared: shareIncome,
        );
      }
      if (hasBudget) {
        await money.addBudget(
          amount: amountOf('budget'),
          period: period!,
          shared: shareBudget,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final snap = ref.watch(moneyProvider).value ?? const MoneySnapshot();
    Map<String, String> names(List<Category> list) => {
      for (final c in list) c.id: c.name,
    };

    Widget amount(String key, String label) => SheetAmountField(
      label: label,
      text: textOf(key),
      result: resultOf(key),
      active: activeAmount == key,
      missing: missing == key,
      onTap: () => setState(() => activeAmount = key),
    );

    return SheetPanel(
      top: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _TabLabel(
            text: AppStrings.expensesTab,
            selected: !income,
            onTap: () => _tab(false),
          ),
          const SizedBox(width: 28),
          _TabLabel(
            text: AppStrings.incomeTab,
            selected: income,
            onTap: () => _tab(true),
          ),
        ],
      ),
      group: SheetGroup(
        children: [
          SheetSectionHeader(
            income ? AppStrings.addIncomeTitle : AppStrings.addExpenseTitle,
            action: SheetShareToggle(
              value: income ? shareIncome : shareExpense,
              onChanged: (v) => setState(() {
                if (income) {
                  shareIncome = v;
                } else {
                  shareExpense = v;
                }
              }),
            ),
          ),
          income
              ? amount('income', AppStrings.incomeFieldLabel)
              : amount('expense', AppStrings.expenseFieldLabel),
          const SizedBox(height: 9),
          income
              ? SheetChoiceField<String>(
                  key: const ValueKey('income-category'),
                  label: AppStrings.categoryLabel,
                  hint: AppStrings.categoryHint,
                  options: names(snap.incomeCategories),
                  value: incomeCategory,
                  missing: missing == 'category',
                  onSelected: (v) => change(() => incomeCategory = v),
                )
              : SheetChoiceField<String>(
                  key: const ValueKey('expense-category'),
                  label: AppStrings.categoryLabel,
                  hint: AppStrings.categoryHint,
                  options: names(snap.expenseCategories),
                  value: expenseCategory,
                  missing: missing == 'category',
                  onSelected: (v) => change(() => expenseCategory = v),
                ),
          if (income) ...[
            const SizedBox(height: 7),
            _FadeIn(
              child: SheetSectionHeader(
                AppStrings.addBudgetTitle,
                action: SheetShareToggle(
                  value: shareBudget,
                  onChanged: (v) => setState(() => shareBudget = v),
                ),
              ),
            ),
            _FadeIn(child: amount('budget', AppStrings.budgetFieldLabel)),
            const SizedBox(height: 9),
            _FadeIn(
              child: SheetChoiceField<PeriodType>(
                label: AppStrings.periodLabel,
                hint: AppStrings.periodHint,
                options: const {
                  PeriodType.daily: AppStrings.daily,
                  PeriodType.weekly: AppStrings.weekly,
                  PeriodType.monthly: AppStrings.monthly,
                },
                value: period,
                missing: missing == 'period',
                onSelected: (v) => change(() => period = v),
              ),
            ),
          ],
        ],
      ),
      keypad: SheetKeypad(
        onKey: press,
        pendingOp: pendingOp,
        buttonLabel: income
            ? AppStrings.addIncomeBudgetButton
            : AppStrings.addExpenseButton,
        onSubmit: _submit,
        busy: busy,
        error: error,
        asking: missing != null,
      ),
    );
  }
}

class _FadeIn extends StatelessWidget {
  const _FadeIn({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => EntranceMotion(
    delay: const Duration(milliseconds: 60),
    offsetY: 8,
    duration: const Duration(milliseconds: 260),
    child: child,
  );
}

/// "Expenses" / "Income": ExtraBold when chosen, Light when not.
class _TabLabel extends StatelessWidget {
  const _TabLabel({
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: AnimatedDefaultTextStyle(
            duration: _anim(context, 180),
            style: HomeSpec.text(
              context,
              16,
              weight: selected ? FontWeight.w800 : FontWeight.w500,
              color: Colors.white,
            ),
            child: Text(text),
          ),
        ),
      ),
    );
  }
}

/// "To Pay": amount, name and due date.
class AddToPaySheet extends ConsumerStatefulWidget {
  const AddToPaySheet({super.key});

  @override
  ConsumerState<AddToPaySheet> createState() => _AddToPaySheetState();
}

class _AddToPaySheetState extends ConsumerState<AddToPaySheet>
    with _SheetForm<AddToPaySheet> {
  final _name = TextEditingController();
  CalendarDate? _due;
  late bool _shared;

  @override
  void initState() {
    super.initState();
    activeAmount = 'amount';
    _shared = sharedByDefault;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await _pickDueDate(context, _due);
    if (picked != null && mounted) change(() => _due = picked);
  }

  void _submit() {
    final name = _name.text.trim();
    final due = _due;
    if (!amountOf('amount').isPositive) {
      return needs('amount', AppStrings.needAmount);
    }
    if (name.isEmpty) return needs('name', AppStrings.needBillName);
    if (due == null) return needs('due', AppStrings.needDueDate);
    save(
      () => money.addToPay(
        name: name,
        amount: amountOf('amount'),
        dueDate: due,
        shared: _shared,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final due = _due;
    return _ThreeFieldSheet(
      title: AppStrings.toPay,
      section: AppStrings.addToPayTitle,
      shared: _shared,
      onShared: (v) => setState(() => _shared = v),
      first: SheetAmountField(
        label: AppStrings.amountLabel,
        text: textOf('amount'),
        result: resultOf('amount'),
        active: true,
        missing: missing == 'amount',
        onTap: () {},
      ),
      second: SheetNameField(
        controller: _name,
        missing: missing == 'name',
        onChanged: (_) => change(),
      ),
      third: SheetTapField(
        label: AppStrings.dueDateLabel,
        hint: AppStrings.dueDateHint,
        value: due == null ? null : AppStrings.longDate(due),
        missing: missing == 'due',
        onTap: _pickDate,
      ),
      keypad: SheetKeypad(
        onKey: press,
        pendingOp: pendingOp,
        buttonLabel: AppStrings.addToPayTitle,
        onSubmit: _submit,
        busy: busy,
        error: error,
        asking: missing != null,
      ),
    );
  }
}

/// "Savings Goal": a first saving, the name and the target.
class AddGoalSheet extends ConsumerStatefulWidget {
  const AddGoalSheet({super.key});

  @override
  ConsumerState<AddGoalSheet> createState() => _AddGoalSheetState();
}

class _AddGoalSheetState extends ConsumerState<AddGoalSheet>
    with _SheetForm<AddGoalSheet> {
  final _name = TextEditingController();
  late bool _shared;

  @override
  void initState() {
    super.initState();
    activeAmount = 'target';
    _shared = sharedByDefault;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) return needs('name', AppStrings.needGoalName);
    if (!amountOf('target').isPositive) {
      return needs('target', AppStrings.needTarget);
    }
    save(
      () => money.addGoal(
        name: name,
        target: amountOf('target'),
        firstSaving: amountOf('first'),
        shared: _shared,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _ThreeFieldSheet(
      title: AppStrings.savingsGoal,
      section: AppStrings.addNewGoalTitle,
      shared: _shared,
      onShared: (v) => setState(() => _shared = v),
      first: SheetAmountField(
        label: AppStrings.firstSavingLabel,
        text: textOf('first'),
        result: resultOf('first'),
        active: activeAmount == 'first',
        onTap: () => setState(() => activeAmount = 'first'),
      ),
      second: SheetNameField(
        controller: _name,
        missing: missing == 'name',
        onChanged: (_) => change(),
      ),
      third: SheetAmountField(
        label: AppStrings.targetLabel,
        text: textOf('target'),
        result: resultOf('target'),
        active: activeAmount == 'target',
        missing: missing == 'target',
        onTap: () => setState(() => activeAmount = 'target'),
      ),
      keypad: SheetKeypad(
        onKey: press,
        pendingOp: pendingOp,
        buttonLabel: AppStrings.addGoalButton,
        onSubmit: _submit,
        busy: busy,
        error: error,
        asking: missing != null,
      ),
    );
  }
}

/// The To Pay and Goal layout: a title, a 273 px group of three fields,
/// then the keypad.
class _ThreeFieldSheet extends StatelessWidget {
  const _ThreeFieldSheet({
    required this.title,
    required this.section,
    required this.shared,
    required this.onShared,
    required this.first,
    required this.second,
    required this.third,
    required this.keypad,
  });

  final String title;
  final String section;
  final bool shared;
  final ValueChanged<bool> onShared;
  final Widget first;
  final Widget second;
  final Widget third;
  final Widget keypad;

  @override
  Widget build(BuildContext context) {
    return SheetPanel(
      top: SheetTitle(title),
      group: SheetGroup(
        children: [
          SheetSectionHeader(
            section,
            action: SheetShareToggle(value: shared, onChanged: onShared),
          ),
          first,
          const SizedBox(height: 9),
          second,
          const SizedBox(height: 9),
          third,
        ],
      ),
      keypad: keypad,
    );
  }
}

/// Manage a goal: put money toward it, or delete it.
class GoalSavingsSheet extends ConsumerStatefulWidget {
  const GoalSavingsSheet({required this.goal, super.key});

  final Goal goal;

  @override
  ConsumerState<GoalSavingsSheet> createState() => _GoalSavingsSheetState();
}

class _GoalSavingsSheetState extends ConsumerState<GoalSavingsSheet>
    with _SheetForm<GoalSavingsSheet> {
  @override
  void initState() {
    super.initState();
    activeAmount = 'amount';
  }

  Future<void> _delete() async {
    final yes = await _confirmDelete(
      context,
      title: AppStrings.deleteGoalQuestion(widget.goal.name),
      body: AppStrings.deleteGoalBody,
    );
    if (!yes || !mounted) return;
    await save(() => money.deleteGoal(widget.goal.id));
  }

  /// Saves, and cheers when this reaches the target.
  Future<void> _add(Money saved, Money amount) async {
    final goal = widget.goal;
    final reached = saved < goal.target && saved + amount >= goal.target;
    // The sheet is gone by then: the cheer shows on the page under it.
    final page = Navigator.of(context).context;
    var done = false;
    await save(() async {
      await money.addToGoal(goal.id, amount);
      done = true;
    });
    if (!reached || !done || !page.mounted) return;
    showAthenaSnack(
      page,
      aboveNav: true,
      notice: AthenaNotice.goalReached,
      text: AppStrings.goalReached(goal.name),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(moneyProvider).value ?? const MoneySnapshot();
    final saved = Money.sum(
      data.contributions
          .where((c) => c.goalId == widget.goal.id)
          .map((c) => c.amount),
    );
    final c = currency;
    final amount = amountOf('amount');
    return SheetPanel(
      top: SheetTitle(widget.goal.name),
      group: SheetGroup(
        children: [
          SheetSectionHeader(
            AppStrings.addSavingsTitle,
            action: SheetDeleteButton(
              label: AppStrings.deleteGoal,
              onTap: busy ? null : _delete,
            ),
          ),
          SheetAmountField(
            label: AppStrings.amountLabel,
            text: textOf('amount'),
            result: resultOf('amount'),
            active: true,
            missing: missing == 'amount',
            onTap: () {},
          ),
          const SizedBox(height: 9),
          Padding(
            padding: const EdgeInsets.only(left: 9),
            child: Text(
              AppStrings.savedOf(saved.format(c), widget.goal.target.format(c)),
              style: HomeSpec.text(
                context,
                13,
                weight: FontWeight.w700,
                color: SheetSpec.title,
              ),
            ),
          ),
        ],
      ),
      keypad: SheetKeypad(
        onKey: press,
        pendingOp: pendingOp,
        buttonLabel: AppStrings.addSavingsButton,
        onSubmit: () => amount.isPositive
            ? _add(saved, amount)
            : needs('amount', AppStrings.needAmount),
        busy: busy,
        error: error,
        asking: missing != null,
      ),
    );
  }
}

/// Changes or deletes one of your own entries. Both can be undone from the
/// message that follows.
class EditEntrySheet extends ConsumerStatefulWidget {
  const EditEntrySheet({required this.row, super.key});

  final TransactionRow row;

  @override
  ConsumerState<EditEntrySheet> createState() => _EditEntrySheetState();
}

class _EditEntrySheetState extends ConsumerState<EditEntrySheet>
    with _SheetForm<EditEntrySheet> {
  LedgerEntry get _entry => widget.row.entry;
  bool get _isExpense => widget.row.isExpense;

  late String _category = _entry.categoryId;
  late bool _shared = _entry.visibility == RowVisibility.shared;

  @override
  void initState() {
    super.initState();
    activeAmount = 'amount';
    amounts['amount'] = CalcState.of(
      _entry.amount,
      ref.read(myCurrencyProvider),
    );
    replacing = true;
  }

  Future<void> _save() async {
    final amount = amountOf('amount');
    if (!amount.isPositive) return needs('amount', AppStrings.needAmount);
    final old = widget.row;
    final same =
        amount == _entry.amount &&
        _category == _entry.categoryId &&
        _shared == (_entry.visibility == RowVisibility.shared);
    if (same) return Navigator.of(context).pop();
    final page = Navigator.of(context).context;
    final controller = money;
    final saved = await save(
      () => controller.updateEntry(
        old,
        categoryId: _category,
        amount: amount,
        shared: _shared,
      ),
    );
    if (!saved || !page.mounted) return;
    _tell(
      page,
      AppStrings.changesSaved,
      () => controller.updateEntry(
        old,
        categoryId: old.entry.categoryId,
        amount: old.entry.amount,
        shared: old.entry.visibility == RowVisibility.shared,
      ),
    );
  }

  Future<void> _delete(String? bill) async {
    final page = Navigator.of(context).context;
    final controller = money;
    final row = widget.row;
    final deleted = await save(() => controller.deleteEntry(row));
    if (!deleted || !page.mounted) return;
    _tell(
      page,
      bill != null
          ? AppStrings.billUnpaidAgain(bill)
          : row.isExpense
          ? AppStrings.expenseDeleted
          : AppStrings.incomeDeleted,
      () => controller.restoreEntry(row),
    );
  }

  @override
  Widget build(BuildContext context) {
    final snap = ref.watch(moneyProvider).value ?? const MoneySnapshot();
    // The bill this expense paid, while it is still in To Pay.
    final bill = snap.toPayItems
        .where((t) => t.id == _entry.billId && t.isPaid)
        .firstOrNull
        ?.name;
    final small = HomeSpec.text(
      context,
      12,
      weight: FontWeight.w700,
      color: SheetSpec.title,
    );
    return SheetPanel(
      top: SheetTitle(
        _isExpense ? AppStrings.editExpense : AppStrings.editIncome,
      ),
      group: SheetGroup(
        children: [
          SheetSectionHeader(
            _isExpense
                ? AppStrings.expenseFieldLabel
                : AppStrings.incomeFieldLabel,
            action: SheetShareToggle(
              value: _shared,
              onChanged: (v) => setState(() => _shared = v),
            ),
          ),
          SheetAmountField(
            label: AppStrings.amountLabel,
            text: textOf('amount'),
            result: resultOf('amount'),
            active: true,
            missing: missing == 'amount',
            replacing: replacing,
            onTap: () => setState(() => replacing = !replacing),
          ),
          const SizedBox(height: 9),
          SheetChoiceField<String>(
            label: AppStrings.categoryLabel,
            hint: AppStrings.categoryHint,
            options: {
              for (final c
                  in _isExpense
                      ? snap.expenseCategories
                      : snap.incomeCategories)
                c.id: c.name,
            },
            value: _category,
            onSelected: (v) => change(() => _category = v),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 9),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    AppStrings.transactionWhen(
                      _entry.date,
                      _entry.createdAt?.toLocal(),
                    ),
                    style: small,
                  ),
                ),
                const SizedBox(width: 8),
                SheetDeleteButton(
                  label: AppStrings.delete,
                  onTap: busy ? null : () => _delete(bill),
                ),
              ],
            ),
          ),
          if (bill != null)
            Padding(
              padding: const EdgeInsets.only(left: 9, right: 4),
              child: Text(AppStrings.paidThisBill(bill), style: small),
            ),
        ],
      ),
      keypad: SheetKeypad(
        onKey: press,
        pendingOp: pendingOp,
        buttonLabel: AppStrings.saveChanges,
        onSubmit: _save,
        busy: busy,
        error: error,
        asking: missing != null,
      ),
    );
  }
}

/// A bill in To Pay: change it, mark it as paid, or delete it. A paid bill
/// has to be marked as not paid before it can change, because its payment
/// is already in the transactions.
class BillSheet extends ConsumerStatefulWidget {
  const BillSheet({required this.item, super.key});

  final ToPayItem item;

  @override
  ConsumerState<BillSheet> createState() => _BillSheetState();
}

class _BillSheetState extends ConsumerState<BillSheet>
    with _SheetForm<BillSheet> {
  ToPayItem get _item => widget.item;

  /// Only the owner decides who sees it, or can put it back with Undo.
  bool get _mine => _item.ownerId == ref.read(currentUserIdProvider);

  late final _name = TextEditingController(text: _item.name);
  late CalendarDate _due = _item.dueDate;
  late bool _shared = _item.visibility == RowVisibility.shared;

  @override
  void initState() {
    super.initState();
    activeAmount = 'amount';
    amounts['amount'] = CalcState.of(
      _item.amount,
      ref.read(myCurrencyProvider),
    );
    replacing = true;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await _pickDueDate(context, _due);
    if (picked != null && mounted) change(() => _due = picked);
  }

  /// The bill as the fields say, or null after pointing to an empty one.
  ToPayItem? _edited() {
    final name = _name.text.trim();
    if (!amountOf('amount').isPositive) {
      needs('amount', AppStrings.needAmount);
      return null;
    }
    if (name.isEmpty) {
      needs('name', AppStrings.needBillName);
      return null;
    }
    return _item.copyWith(
      name: name,
      amount: amountOf('amount'),
      dueDate: _due,
      visibility: _shared ? RowVisibility.shared : RowVisibility.private,
    );
  }

  bool _changed(ToPayItem bill) =>
      bill.name != _item.name ||
      bill.amount != _item.amount ||
      bill.dueDate != _item.dueDate ||
      bill.visibility != _item.visibility;

  Future<void> _save() async {
    final bill = _edited();
    if (bill == null) return;
    if (!_changed(bill)) return Navigator.of(context).pop();
    final page = Navigator.of(context).context;
    final controller = money;
    final old = _item;
    if (await save(() => controller.updateToPay(bill)) && page.mounted) {
      _tell(page, AppStrings.changesSaved, () => controller.updateToPay(old));
    }
  }

  Future<void> _pay() async {
    final bill = _edited();
    if (bill == null) return;
    final page = Navigator.of(context).context;
    final controller = money;
    final changed = _changed(bill);
    final paid = await save(() async {
      if (changed) await controller.updateToPay(bill);
      await controller.setPaid(bill, paid: true);
    });
    if (!paid || !page.mounted) return;
    _tell(
      page,
      AppStrings.billPaid(bill.name),
      () => controller.setPaid(bill, paid: false),
    );
  }

  Future<void> _unpay() async {
    final page = Navigator.of(context).context;
    final controller = money;
    final bill = _item;
    if (await save(() => controller.setPaid(bill, paid: false)) &&
        page.mounted) {
      _tell(page, AppStrings.billNotPaid(bill.name));
    }
  }

  Future<void> _delete() async {
    final page = Navigator.of(context).context;
    final controller = money;
    final bill = _item;
    final mine = _mine;
    if (!mine) {
      final yes = await _confirmDelete(
        context,
        title: AppStrings.deleteBillQuestion(bill.name),
        body: AppStrings.deleteBillBody,
      );
      if (!yes || !mounted) return;
    }
    if (await save(() => controller.deleteToPay(bill.id)) && page.mounted) {
      _tell(
        page,
        AppStrings.billDeleted(bill.name),
        mine ? () => controller.restoreToPay(bill) : null,
      );
    }
  }

  @override
  Widget build(BuildContext context) =>
      _item.isPaid ? _paidBill(context) : _openBill(context);

  Widget get _deleteButton =>
      SheetDeleteButton(label: AppStrings.delete, onTap: busy ? null : _delete);

  Widget _openBill(BuildContext context) => SheetPanel(
    top: const SheetTitle(AppStrings.editBill),
    group: SheetGroup(
      children: [
        SheetSectionHeader(
          AppStrings.billLabel,
          action: _mine
              ? SheetShareToggle(
                  value: _shared,
                  onChanged: (v) => setState(() => _shared = v),
                )
              : const SizedBox(height: SheetSpec.tap),
        ),
        SheetAmountField(
          label: AppStrings.amountLabel,
          text: textOf('amount'),
          result: resultOf('amount'),
          active: true,
          missing: missing == 'amount',
          replacing: replacing,
          onTap: () => setState(() => replacing = !replacing),
        ),
        const SizedBox(height: 9),
        SheetNameField(
          controller: _name,
          label: AppStrings.billNameLabel,
          missing: missing == 'name',
          onChanged: (_) => change(),
        ),
        const SizedBox(height: 9),
        SheetTapField(
          label: AppStrings.billDueLabel,
          hint: AppStrings.dueDateHint,
          value: AppStrings.longDate(_due),
          onTap: _pickDate,
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              _SheetPill(
                icon: Icons.check_circle_outline_rounded,
                label: AppStrings.markPaid,
                ink: HomeSpec.green(context),
                onTap: busy ? null : _pay,
              ),
              _deleteButton,
            ],
          ),
        ),
      ],
    ),
    keypad: SheetKeypad(
      onKey: press,
      pendingOp: pendingOp,
      buttonLabel: AppStrings.saveChanges,
      onSubmit: _save,
      busy: busy,
      error: error,
      asking: missing != null,
    ),
  );

  Widget _paidBill(BuildContext context) => SheetPanel(
    keypadHeight: SheetSpec.footerHeight,
    top: const SheetTitle(AppStrings.paidBill),
    group: SheetGroup(
      children: [
        SheetSectionHeader(AppStrings.billLabel, action: _deleteButton),
        for (final (label, value) in [
          (AppStrings.amountLabel, _item.amount.format(currency)),
          (AppStrings.billNameLabel, _item.name),
          (AppStrings.billDueLabel, AppStrings.longDate(_item.dueDate)),
        ]) ...[
          MergeSemantics(
            child: _FieldBox(
              minHeight: 56,
              label: label,
              child: _FieldValue(value: value, hint: ''),
            ),
          ),
          const SizedBox(height: 9),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9),
          child: Text(
            AppStrings.billPaidNote,
            style: HomeSpec.text(
              context,
              12,
              weight: FontWeight.w700,
              color: SheetSpec.title,
            ),
          ),
        ),
      ],
    ),
    keypad: SheetFooter(
      buttonLabel: AppStrings.markUnpaidButton,
      onSubmit: _unpay,
      busy: busy,
      error: error,
    ),
  );
}
