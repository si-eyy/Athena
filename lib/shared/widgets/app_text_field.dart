import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

OutlineInputBorder _border(Color color, {double width = 1}) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.input),
      borderSide: BorderSide(color: color, width: width),
    );

/// Tiny uppercase label shared by fields and dropdowns.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.onGradient = false});

  final String text;

  /// Use the on-gradient color when the label sits on the blue sheet.
  final bool onGradient;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(
        text.toUpperCase(),
        style: AppTextStyles.label.copyWith(
          color: onGradient ? t.onGradient : t.textMuted,
        ),
      ),
    );
  }
}

/// Label above a white field. [outlined] gives the stronger outline used on
/// the onboarding name field.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.label,
    this.hint,
    this.controller,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.enabled = true,
    this.outlined = false,
    this.onGradient = false,
    this.errorText,
    this.suffix,
    this.onChanged,
    this.onSubmitted,
    this.inputFormatters,
    this.autofillHints,
  });

  final String? label;
  final String? hint;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final bool enabled;
  final bool outlined;
  final bool onGradient;
  final String? errorText;
  final Widget? suffix;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final List<TextInputFormatter>? inputFormatters;

  /// Lets password managers fill the field (AutofillHints.email, ...).
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final idle = outlined ? t.primary : t.border;
    final idleWidth = outlined ? AppSizes.outlineWidth : 1.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) FieldLabel(label!, onGradient: onGradient),
        TextField(
          controller: controller,
          focusNode: focusNode,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          obscureText: obscureText,
          enabled: enabled,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          inputFormatters: inputFormatters,
          autofillHints: autofillHints,
          autocorrect: !obscureText,
          enableSuggestions: !obscureText,
          style: AppTextStyles.body.copyWith(color: t.onCard),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.body.copyWith(color: t.textMuted),
            errorText: errorText,
            suffixIcon: suffix,
            isDense: true,
            filled: true,
            fillColor: t.inputFill,
            constraints: const BoxConstraints(minHeight: AppSizes.fieldHeight),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md - 2,
            ),
            border: _border(idle, width: idleWidth),
            enabledBorder: _border(idle, width: idleWidth),
            disabledBorder: _border(t.border),
            focusedBorder: _border(t.primary, width: AppSizes.outlineWidth),
            errorBorder: _border(t.danger),
            focusedErrorBorder: _border(t.danger, width: AppSizes.outlineWidth),
          ),
        ),
      ],
    );
  }
}
