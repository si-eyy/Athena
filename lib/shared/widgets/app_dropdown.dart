import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/shared/widgets/app_text_field.dart';
import 'package:flutter/material.dart';

/// White dropdown with a tiny uppercase label, styled like [AppTextField].
class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({
    required this.items,
    required this.onChanged,
    super.key,
    this.value,
    this.hint,
    this.label,
    this.onGradient = false,
  });

  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final T? value;
  final String? hint;
  final String? label;
  final bool onGradient;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) FieldLabel(label!, onGradient: onGradient),
        Container(
          constraints: const BoxConstraints(minHeight: AppSizes.fieldHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: t.inputFill,
            borderRadius: BorderRadius.circular(AppRadius.input),
            border: Border.all(color: t.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              isExpanded: true,
              value: value,
              items: items,
              onChanged: onChanged,
              hint: hint == null
                  ? null
                  : Text(
                      hint!,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.body.copyWith(color: t.textMuted),
                    ),
              icon: Icon(Icons.keyboard_arrow_down_rounded, color: t.textMuted),
              dropdownColor: t.card,
              borderRadius: BorderRadius.circular(AppRadius.input),
              style: AppTextStyles.body.copyWith(color: t.onCard),
            ),
          ),
        ),
      ],
    );
  }
}
