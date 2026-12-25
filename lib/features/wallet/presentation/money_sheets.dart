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

Future<void> showAddToPaySheet(BuildContext context) =>
    _showSheet(context, const AddToPaySheet());

Future<void> showAddGoalSheet(BuildContext context) =>
    _showSheet(context, const AddGoalSheet());

Future<void> showGoalSheet(BuildContext context, Goal goal) =>
    _showSheet(context, GoalSavingsSheet(goal: goal));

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

/// Values from the Add sheets.
abstract final class SheetSpec {
  static const double frameWidth = 390;
  static Color handle(BuildContext c) =>
      c.pick(const Color(0xFF2E4399), const Color(0xFF9DB4E8));
  static const Color title = Color(0xFFE2EBF4);
  static Color fieldLabel(BuildContext c) => c.fade(0x75); // black 46%
  static Color fieldValue(BuildContext c) =>
      c.pick(const Color(0xCC1A1D20), AppColors.darkText);
  static Color opInk(BuildContext c) =>
      c.pick(const Color(0xFF2E4399), AppColors.darkAccent);

  /// Three columns of 112 x 42 keys, 7 px apart, rows 50 px apart.
  static const List<double> keyX = [18, 137, 256];
  static const List<List<String>> keys = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    [kKeypadDot, '0', kCalcBackspace],
  ];

  /// The keypad panel is 334 tall: operators on top, keys from 54, the
  /// action button at 262.
  static const double keypadHeight = 334;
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
/// radius 39, with the drag handle on top. [height] includes room for the
/// phone's home indicator.
class SheetPanel extends StatelessWidget {
  const SheetPanel({required this.height, required this.children, super.key});

  final double height;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final total = height + bottom;
    return AnimatedContainer(
      duration: _anim(context, 260),
      curve: Curves.easeOutCubic,
      width: SheetSpec.frameWidth,
      height: total,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -6,
            top: 0,
            width: 397,
            bottom: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(39),
                ),
                border: Border.all(color: const Color(0x38000000)),
                gradient: cssLinearGradient(
                  degrees: 114.54,
                  size: Size(397, total),
                  colors: HomeSpec.header(context),
                  stops: const [0.2309, 0.6934],
                ),
              ),
            ),
          ),
          // EXIT: the 58 x 6 handle, 16 px from the top.
          Positioned(
            left: 0,
            right: 0,
            top: 16,
            child: Center(
              child: Semantics(
                button: true,
                label: AppStrings.closeSheet,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).maybePop(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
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
          ...children,
        ],
      ),
    );
  }
}

/// A sheet title such as "To Pay", centered at y 48.
class SheetTitle extends StatelessWidget {
  const SheetTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      top: 46,
      child: Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: HomeSpec.text(
          context,
          15,
          weight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// The frosted group the fields sit on.
class SheetGlass extends StatelessWidget {
  const SheetGlass({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0x26FFFFFF),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x40FFFFFF)),
      ),
    );
  }
}

/// "ADD INCOME", "ADD TO PAY": 14 px Medium, light blue.
class SheetSectionTitle extends StatelessWidget {
  const SheetSectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: HomeSpec.text(
      context,
      14,
      weight: FontWeight.w500,
      color: SheetSpec.title,
    ),
  );
}

/// "SHARE WITH PARTNER" and its 15 px check (109 x 15 in Figma).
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
      checked: value,
      label: AppStrings.shareWithPartner,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: SizedBox(
          width: 109,
          height: 15,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 6,
                top: 2,
                child: Text(
                  AppStrings.shareWithPartner,
                  style: HomeSpec.text(
                    context,
                    8,
                    weight: FontWeight.w300,
                    color: SheetSpec.title,
                  ),
                ),
              ),
              Positioned(
                left: 94,
                top: 0,
                child: AnimatedContainer(
                  duration: _anim(context, 160),
                  width: 15,
                  height: 15,
                  decoration: BoxDecoration(
                    color: value ? const Color(0x33FFFFFF) : Colors.transparent,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: const Color(0x99FFFFFF)),
                  ),
                  child: AnimatedOpacity(
                    opacity: value ? 1 : 0,
                    duration: _anim(context, 160),
                    child: const CustomPaint(
                      painter: CheckPainter(Color(0xE6FFFFFF)),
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

class _FieldBox extends StatelessWidget {
  const _FieldBox({
    required this.height,
    required this.label,
    required this.child,
    this.active = false,
    this.trailing,
  });

  final double height;
  final String label;
  final Widget child;
  final bool active;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: _anim(context, 160),
      width: 317,
      height: height,
      decoration: BoxDecoration(
        color: context.pick(const Color(0xE6FFFFFF), const Color(0xE61C2542)),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: active
              ? context.pick(const Color(0x995B7ABB), AppColors.darkAccent)
              : Colors.transparent,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 15.5,
            top: 10.5,
            child: Text(
              label,
              style: HomeSpec.text(
                context,
                8,
                weight: FontWeight.w500,
                color: SheetSpec.fieldLabel(context),
              ),
            ),
          ),
          child,
          ?trailing,
        ],
      ),
    );
  }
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
  });

  final String label;
  final String text;
  final bool active;
  final VoidCallback onTap;

  /// "= ₱150.00" when [text] is a sum.
  final String? result;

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
          height: 63,
          label: label,
          active: active,
          trailing: result == null
              ? null
              : Positioned(
                  right: 14,
                  top: 8.5,
                  child: Text(
                    result!,
                    style: HomeSpec.text(
                      context,
                      10,
                      weight: FontWeight.w700,
                      color: HomeSpec.accent(context),
                    ),
                  ),
                ),
          child: Positioned(
            left: 15.5,
            top: 25.5,
            right: 12,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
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
  });

  final String label;
  final String hint;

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
            height: 40,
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
        height: 56,
        label: label,
        trailing: Positioned(
          left: 296,
          top: 25,
          child: CustomPaint(
            size: const Size(8, 6),
            painter: _TrianglePainter(SheetSpec.fieldValue(context)),
          ),
        ),
        child: Positioned(
          left: 15.5,
          top: 26.5,
          right: 30,
          child: Text(
            chosen ?? hint,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: chosen == null
                ? HomeSpec.text(
                    context,
                    10,
                    color: SheetSpec.fieldLabel(context),
                  )
                : HomeSpec.text(
                    context,
                    12,
                    weight: FontWeight.w600,
                    color: SheetSpec.fieldValue(context),
                  ),
          ),
        ),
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
  });

  final String label;
  final String hint;
  final String? value;
  final VoidCallback onTap;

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
          height: 56,
          label: label,
          trailing: Positioned(
            left: 296,
            top: 25,
            child: CustomPaint(
              size: const Size(8, 6),
              painter: _TrianglePainter(SheetSpec.fieldValue(context)),
            ),
          ),
          child: Positioned(
            left: 15.5,
            top: 26.5,
            right: 30,
            child: Text(
              value ?? hint,
              maxLines: 1,
              style: value == null
                  ? HomeSpec.text(
                      context,
                      10,
                      color: SheetSpec.fieldLabel(context),
                    )
                  : HomeSpec.text(
                      context,
                      12,
                      weight: FontWeight.w600,
                      color: SheetSpec.fieldValue(context),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A typed name (317 x 56) such as "Electric Bill".
class SheetNameField extends StatelessWidget {
  const SheetNameField({required this.controller, super.key, this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return _FieldBox(
      height: 56,
      label: AppStrings.nameLabel,
      child: Positioned(
        left: 15.5,
        right: 12,
        top: 22,
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          maxLength: 60,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          cursorColor: HomeSpec.accent(context),
          style: HomeSpec.text(
            context,
            12,
            weight: FontWeight.w600,
            color: SheetSpec.fieldValue(context),
          ),
          decoration: InputDecoration(
            isDense: true,
            counterText: '',
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 4),
            hintText: AppStrings.nameHint,
            hintStyle: HomeSpec.text(
              context,
              10,
              color: SheetSpec.fieldLabel(context),
            ),
          ),
        ),
      ),
    );
  }
}

/// A ✓ drawn as a path, so it looks the same with any font.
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
/// and the action button (390 x 334).
class SheetKeypad extends StatelessWidget {
  const SheetKeypad({
    required this.onKey,
    required this.buttonLabel,
    required this.onSubmit,
    super.key,
    this.pendingOp,
    this.busy = false,
    this.error,
  });

  final ValueChanged<String> onKey;
  final String buttonLabel;

  /// The operator waiting for its number, shown highlighted.
  final String? pendingOp;

  /// Null greys the button out.
  final VoidCallback? onSubmit;
  final bool busy;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 390,
      height: SheetSpec.keypadHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: context.pick(
                    const Color(0xCCFFFFFF),
                    AppColors.darkBorder,
                  ),
                ),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    HomeSpec.card(context),
                    context.pick(
                      const Color(0xFFEFF6FC),
                      const Color(0xFF162040),
                    ),
                    context.pick(const Color(0xFFD5E3F3), AppColors.darkBottom),
                  ],
                  stops: [0, 0.55, 1],
                ),
              ),
            ),
          ),
          for (var i = 0; i < kCalcOps.length; i++)
            Positioned(
              left: 18 + 87.5 * i,
              top: 10,
              child: _OpKey(
                op: kCalcOps[i],
                pending: pendingOp == kCalcOps[i],
                onTap: onKey,
              ),
            ),
          for (var r = 0; r < SheetSpec.keys.length; r++)
            for (var c = 0; c < 3; c++)
              Positioned(
                left: SheetSpec.keyX[c],
                top: 54 + 50.0 * r,
                child: _Key(label: SheetSpec.keys[r][c], onTap: onKey),
              ),
          Positioned(
            left: 17,
            top: 262,
            child: _ActionButton(
              label: buttonLabel,
              busy: busy,
              onPressed: onSubmit,
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            top: 304,
            child: AnimatedSwitcher(
              duration: _anim(context, 200),
              child: error == null
                  ? const SizedBox.shrink()
                  : Row(
                      key: ValueKey(error),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AthenaAvatar(
                          notice: _noticeForText(error!),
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
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: HomeSpec.text(
                              context,
                              11,
                              weight: FontWeight.w600,
                              color: context.pick(
                                const Color(0xFFD64545),
                                AppColors.darkDanger,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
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
            width: 87.5,
            height: 36,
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

/// A soft white key (112 x 42). Backspace deletes; holding it clears.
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
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    const size = Size(351, 35);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: PressMotion(
        enabled: enabled,
        child: GestureDetector(
          onTap: enabled ? onPressed : null,
          child: AnimatedOpacity(
            opacity: onPressed == null ? 0.55 : 1,
            duration: _anim(context, 160),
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
                      : const [Color(0xC75B7ABB), Color(0xC79CE4BE)],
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
                  : Text(
                      label,
                      style: HomeSpec.text(
                        context,
                        14,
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
}

/// Shared state for every sheet: which amount the keypad types into, the
/// typed amounts, busy and error.
mixin _SheetForm<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  final Map<String, CalcState> amounts = {};
  late String activeAmount;
  bool busy = false;
  String? error;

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

  void press(String key) => setState(() {
    error = null;
    amounts[activeAmount] = calcReduce(_calc(activeAmount), key, currency);
  });

  bool get sharedByDefault => ref.read(effectiveScopeProvider) == Scope.ours;

  MoneyController get money => ref.read(moneyProvider.notifier);

  Future<void> save(Future<void> Function() write) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await write();
      if (!mounted) return;
      Navigator.of(context).pop();
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = moneyErrorText(e);
      });
    }
  }
}

/// Add: the Expenses tab, or Income with a budget below it.
class AddEntrySheet extends ConsumerStatefulWidget {
  const AddEntrySheet({super.key, this.startOnIncome = false});

  final bool startOnIncome;

  @override
  ConsumerState<AddEntrySheet> createState() => _AddEntrySheetState();
}

class _AddEntrySheetState extends ConsumerState<AddEntrySheet>
    with _SheetForm<AddEntrySheet> {
  late bool income = widget.startOnIncome;
  String? expenseCategory;
  String? incomeCategory;
  PeriodType? period;
  late bool shareExpense;
  late bool shareIncome;
  late bool shareBudget;

  @override
  void initState() {
    super.initState();
    activeAmount = income ? 'income' : 'expense';
    shareExpense = shareIncome = shareBudget = sharedByDefault;
  }

  void _tab(bool toIncome) => setState(() {
    income = toIncome;
    error = null;
    activeAmount = toIncome ? 'income' : 'expense';
  });

  bool get _incomeReady =>
      amountOf('income').isPositive && incomeCategory != null;
  bool get _budgetReady => amountOf('budget').isPositive && period != null;

  VoidCallback? get _submit {
    if (!income) {
      if (!amountOf('expense').isPositive || expenseCategory == null) {
        return null;
      }
      return () => save(
        () => money.addExpense(
          categoryId: expenseCategory!,
          amount: amountOf('expense'),
          shared: shareExpense,
        ),
      );
    }
    final incomeStarted = amountOf('income').isPositive;
    final budgetStarted = amountOf('budget').isPositive;
    // Each half needs both its amount and its choice; at least one half.
    if (incomeStarted && !_incomeReady) return null;
    if (budgetStarted && !_budgetReady) return null;
    if (!_incomeReady && !_budgetReady) return null;
    return () => save(() async {
      if (_incomeReady) {
        await money.addIncome(
          categoryId: incomeCategory!,
          amount: amountOf('income'),
          shared: shareIncome,
        );
      }
      if (_budgetReady) {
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
    // Figma: the income group is 392 tall; Expenses has one section.
    final glassHeight = income ? 392.0 : 200.0;
    final keypadTop = 77 + glassHeight + 20;

    Widget amount(String key, String label) => SheetAmountField(
      label: label,
      text: textOf(key),
      result: resultOf(key),
      active: activeAmount == key,
      onTap: () => setState(() => activeAmount = key),
    );

    return SheetPanel(
      height: keypadTop + SheetSpec.keypadHeight + 10,
      children: [
        Positioned(
          left: 89,
          top: 36,
          child: _TabLabel(
            text: AppStrings.expensesTab,
            selected: !income,
            onTap: () => _tab(false),
          ),
        ),
        Positioned(
          left: 214,
          top: 36,
          child: _TabLabel(
            text: AppStrings.incomeTab,
            selected: income,
            onTap: () => _tab(true),
          ),
        ),
        AnimatedPositioned(
          duration: _anim(context, 260),
          curve: Curves.easeOutCubic,
          left: 13,
          top: 77,
          width: 350,
          height: glassHeight,
          child: const SheetGlass(),
        ),
        Positioned(
          left: 42,
          top: 105,
          child: SheetSectionTitle(
            income ? AppStrings.addIncomeTitle : AppStrings.addExpenseTitle,
          ),
        ),
        Positioned(
          left: 235,
          top: 106,
          child: SheetShareToggle(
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
        Positioned(
          left: 33,
          top: 130,
          child: income
              ? amount('income', AppStrings.incomeFieldLabel)
              : amount('expense', AppStrings.expenseFieldLabel),
        ),
        Positioned(
          left: 33,
          top: 202,
          child: income
              ? SheetChoiceField<String>(
                  key: const ValueKey('income-category'),
                  label: AppStrings.categoryLabel,
                  hint: AppStrings.categoryHint,
                  options: names(snap.incomeCategories),
                  value: incomeCategory,
                  onSelected: (v) => setState(() => incomeCategory = v),
                )
              : SheetChoiceField<String>(
                  key: const ValueKey('expense-category'),
                  label: AppStrings.categoryLabel,
                  hint: AppStrings.categoryHint,
                  options: names(snap.expenseCategories),
                  value: expenseCategory,
                  onSelected: (v) => setState(() => expenseCategory = v),
                ),
        ),
        if (income) ...[
          Positioned(
            left: 42,
            top: 295,
            child: _FadeIn(
              child: const SheetSectionTitle(AppStrings.addBudgetTitle),
            ),
          ),
          Positioned(
            left: 235,
            top: 298,
            child: _FadeIn(
              child: SheetShareToggle(
                value: shareBudget,
                onChanged: (v) => setState(() => shareBudget = v),
              ),
            ),
          ),
          Positioned(
            left: 33,
            top: 321,
            child: _FadeIn(
              child: amount('budget', AppStrings.budgetFieldLabel),
            ),
          ),
          Positioned(
            left: 33,
            top: 394,
            child: _FadeIn(
              child: SheetChoiceField<PeriodType>(
                label: AppStrings.periodLabel,
                hint: AppStrings.periodHint,
                options: const {
                  PeriodType.daily: AppStrings.daily,
                  PeriodType.weekly: AppStrings.weekly,
                  PeriodType.monthly: AppStrings.monthly,
                },
                value: period,
                onSelected: (v) => setState(() => period = v),
              ),
            ),
          ),
        ],
        AnimatedPositioned(
          duration: _anim(context, 260),
          curve: Curves.easeOutCubic,
          left: 1,
          top: keypadTop,
          child: SheetKeypad(
            onKey: press,
            pendingOp: pendingOp,
            buttonLabel: income
                ? AppStrings.addIncomeBudgetButton
                : AppStrings.addExpenseButton,
            onSubmit: _submit,
            busy: busy,
            error: error,
          ),
        ),
      ],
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
          padding: const EdgeInsets.all(10),
          child: AnimatedDefaultTextStyle(
            duration: _anim(context, 180),
            style: HomeSpec.text(
              context,
              15,
              weight: selected ? FontWeight.w800 : FontWeight.w300,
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
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _due == null
          ? now
          : DateTime(_due!.year, _due!.month, _due!.day),
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() => _due = CalendarDate.fromDateTime(picked));
    }
  }

  VoidCallback? get _submit {
    final name = _name.text.trim();
    final due = _due;
    if (name.isEmpty || due == null || !amountOf('amount').isPositive) {
      return null;
    }
    return () => save(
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
        onTap: () {},
      ),
      second: SheetNameField(
        controller: _name,
        onChanged: (_) => setState(() => error = null),
      ),
      third: SheetTapField(
        label: AppStrings.dueDateLabel,
        hint: AppStrings.dueDateHint,
        value: due == null ? null : AppStrings.monthDayYear(due),
        onTap: _pickDate,
      ),
      keypad: SheetKeypad(
        onKey: press,
        pendingOp: pendingOp,
        buttonLabel: AppStrings.addToPayTitle,
        onSubmit: _submit,
        busy: busy,
        error: error,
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

  VoidCallback? get _submit {
    final name = _name.text.trim();
    if (name.isEmpty || !amountOf('target').isPositive) return null;
    return () => save(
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
        onChanged: (_) => setState(() => error = null),
      ),
      third: SheetAmountField(
        label: AppStrings.targetLabel,
        text: textOf('target'),
        result: resultOf('target'),
        active: activeAmount == 'target',
        onTap: () => setState(() => activeAmount = 'target'),
      ),
      keypad: SheetKeypad(
        onKey: press,
        pendingOp: pendingOp,
        buttonLabel: AppStrings.addGoalButton,
        onSubmit: _submit,
        busy: busy,
        error: error,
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
      height: 393 + SheetSpec.keypadHeight + 10,
      children: [
        SheetTitle(title),
        const Positioned(
          left: 18,
          top: 94,
          width: 350,
          height: 273,
          child: SheetGlass(),
        ),
        Positioned(left: 42, top: 121, child: SheetSectionTitle(section)),
        Positioned(
          left: 235,
          top: 124,
          child: SheetShareToggle(value: shared, onChanged: onShared),
        ),
        Positioned(left: 33, top: 147, child: first),
        Positioned(left: 33, top: 219, child: second),
        Positioned(left: 33, top: 284, child: third),
        Positioned(left: 1, top: 393, child: keypad),
      ],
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
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.deleteGoalQuestion(widget.goal.name)),
        content: const Text(AppStrings.deleteGoalBody),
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
    if (yes != true || !mounted) return;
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
      height: 260 + SheetSpec.keypadHeight + 10,
      children: [
        SheetTitle(widget.goal.name),
        const Positioned(
          left: 18,
          top: 94,
          width: 350,
          height: 146,
          child: SheetGlass(),
        ),
        const Positioned(
          left: 42,
          top: 121,
          child: SheetSectionTitle(AppStrings.addSavingsTitle),
        ),
        Positioned(
          right: 30,
          top: 112,
          child: Semantics(
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: busy ? null : _delete,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  AppStrings.deleteGoal,
                  style: HomeSpec.text(
                    context,
                    10,
                    weight: FontWeight.w600,
                    color: const Color(0xFFFFD2CF),
                  ).copyWith(decoration: TextDecoration.underline),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 33,
          top: 147,
          child: SheetAmountField(
            label: AppStrings.amountLabel,
            text: textOf('amount'),
            result: resultOf('amount'),
            active: true,
            onTap: () {},
          ),
        ),
        Positioned(
          left: 42,
          top: 217,
          child: Text(
            AppStrings.savedOf(saved.format(c), widget.goal.target.format(c)),
            style: HomeSpec.text(
              context,
              10,
              weight: FontWeight.w500,
              color: SheetSpec.title,
            ),
          ),
        ),
        Positioned(
          left: 1,
          top: 260,
          child: SheetKeypad(
            onKey: press,
            pendingOp: pendingOp,
            buttonLabel: AppStrings.addSavingsButton,
            onSubmit: amount.isPositive ? () => _add(saved, amount) : null,
            busy: busy,
            error: error,
          ),
        ),
      ],
    );
  }
}
