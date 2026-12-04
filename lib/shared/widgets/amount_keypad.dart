import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';

/// Add sheet keypad. It only reports key presses: feed them to the engine's
/// `keypadReduce` and keep the `KeypadState` in the parent.
class AmountKeypad extends StatelessWidget {
  const AmountKeypad({required this.onKey, super.key});

  final ValueChanged<String> onKey;

  static const List<List<String>> _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    [kKeypadDot, '0', kKeypadClear],
  ];

  String _semantics(String key) {
    if (key == kKeypadDot) return AppStrings.keypadDot;
    if (key == kKeypadClear) return AppStrings.keypadClear;
    return key;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in _rows)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: [
                for (final key in row)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                      ),
                      child: Semantics(
                        button: true,
                        label: _semantics(key),
                        excludeSemantics: true,
                        child: Material(
                          color: t.primary,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            onTap: () => onKey(key),
                            child: SizedBox(
                              height: AppSizes.keypadKeyHeight,
                              child: Center(
                                child: Text(
                                  key,
                                  style: AppTextStyles.cardTitle.copyWith(
                                    color: t.onGradient,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
