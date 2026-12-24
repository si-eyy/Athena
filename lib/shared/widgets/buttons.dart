import 'package:athena/core/theme/app_shadows.dart';
import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:flutter/material.dart';

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.onPressed,
    required this.decoration,
    required this.foreground,
    this.loading = false,
    this.compact = false,
    this.expand = true,
    this.leading,
  });

  final String label;
  final VoidCallback? onPressed;
  final BoxDecoration decoration;
  final Color foreground;
  final bool loading;
  final bool compact;
  final bool expand;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final height = compact
        ? AppSizes.buttonHeightCompact
        : AppSizes.buttonHeight;
    final radius = BorderRadius.circular(AppRadius.pill);

    final Widget content = loading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.button.copyWith(color: foreground),
                ),
              ),
            ],
          );

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : AppSizes.disabledOpacity,
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: decoration.copyWith(borderRadius: radius),
            child: InkWell(
              borderRadius: radius,
              onTap: enabled ? onPressed : null,
              child: SizedBox(
                height: height,
                width: expand ? double.infinity : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Center(widthFactor: expand ? null : 1, child: content),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gradient pill: Let's Get Started, Next, Start Budgeting, ADD buttons.
/// TODO(design): white text on the mint end is low contrast. Check in Phase 11.
class PrimaryGradientButton extends StatelessWidget {
  const PrimaryGradientButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.loading = false,
    this.compact = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool compact;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return _PillButton(
      label: label,
      onPressed: onPressed,
      loading: loading,
      compact: compact,
      expand: expand,
      decoration: BoxDecoration(gradient: t.ctaGradient),
      foreground: t.onGradient,
    );
  }
}

/// White pill with a dark outline: Skip Tour.
class OutlineButton extends StatelessWidget {
  const OutlineButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.compact = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool compact;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return _PillButton(
      label: label,
      onPressed: onPressed,
      compact: compact,
      expand: expand,
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.navy, width: AppSizes.outlineWidth),
      ),
      foreground: t.onCard,
    );
  }
}

/// White pill lifted by a soft drop shadow instead of a stroke: Sign out.
class RaisedPillButton extends StatelessWidget {
  const RaisedPillButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    // The shadow sits outside the button: Material clips what Ink paints.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        boxShadow: AppShadows.raised,
      ),
      child: _PillButton(
        label: label,
        onPressed: onPressed,
        decoration: BoxDecoration(color: t.card),
        foreground: t.onCard,
      ),
    );
  }
}

/// Solid dark pill. Black for sign up Continue, navy for Pay Now.
class BlackButton extends StatelessWidget {
  const BlackButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.navy = false,
    this.loading = false,
    this.compact = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool navy;
  final bool loading;
  final bool compact;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return _PillButton(
      label: label,
      onPressed: onPressed,
      loading: loading,
      compact: compact,
      expand: expand,
      decoration: BoxDecoration(color: navy ? t.navy : t.black),
      foreground: t.onGradient,
    );
  }
}

/// Light gray pill with a logo: Continue with Google / Apple.
class SocialButton extends StatelessWidget {
  const SocialButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    super.key,
  });

  final String label;
  final Widget icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return _PillButton(
      label: label,
      onPressed: onPressed,
      leading: icon,
      decoration: BoxDecoration(color: t.socialFill),
      foreground: t.onCard,
    );
  }
}
