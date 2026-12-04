import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/app_text_field.dart';
import 'package:flutter/material.dart';

/// Brand logo from the Figma Sign Up screen (node 155:399).
const String kLogoAsset = 'assets/brand/logo.png';

/// Layout shared by the auth screens, after the Figma "Sign Up" frame:
/// white page, 124 px logo, a centered title and subtitle, then a 327 px
/// column of fields and buttons with 16 px gaps.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    required this.title,
    required this.subtitle,
    required this.children,
    super.key,
    this.header,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  /// Replaces the logo (the verify screen shows Athena instead).
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Scaffold(
      backgroundColor: t.card,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child:
                          header ??
                          Image.asset(
                            kLogoAsset,
                            width: 124,
                            height: 124,
                            semanticLabel: AppStrings.appLogo,
                            errorBuilder: (context, error, stack) =>
                                const SizedBox(width: 124, height: 124),
                          ),
                    ),
                    const SizedBox(height: AppSpacing.lg + AppSpacing.sm),
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodyStrong.copyWith(
                          color: t.onCard,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption.copyWith(color: t.onCard),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An error or confirmation line above a form's button. Read out by screen
/// readers when it appears.
class AuthMessage extends StatelessWidget {
  const AuthMessage(this.text, {super.key, this.isError = true});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Semantics(
        liveRegion: true,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: AppTextStyles.caption.copyWith(
            color: isError ? t.danger : t.success,
          ),
        ),
      ),
    );
  }
}

/// "Already have an account? Log in" style row.
class AuthLink extends StatelessWidget {
  const AuthLink({
    required this.label,
    required this.onPressed,
    super.key,
    this.prefix,
  });

  final String? prefix;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (prefix != null)
          Text(
            prefix!,
            style: AppTextStyles.caption.copyWith(color: t.textMuted),
          ),
        TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: t.primary,
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            textStyle: AppTextStyles.bodyStrong,
          ),
          child: Text(label),
        ),
      ],
    );
  }
}

/// The Figma terms line under the buttons.
class TermsNote extends StatelessWidget {
  const TermsNote({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final muted = AppTextStyles.caption.copyWith(color: t.textMuted);
    final strong = AppTextStyles.caption.copyWith(color: t.onCard);
    // TODO(legal): link to the real Terms of Service and Privacy Policy.
    return Text.rich(
      TextSpan(
        style: muted,
        children: [
          const TextSpan(text: AppStrings.termsPrefix),
          TextSpan(text: AppStrings.termsOfService, style: strong),
          const TextSpan(text: AppStrings.termsAnd),
          TextSpan(text: AppStrings.privacyPolicy, style: strong),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}

/// Password field with a show/hide toggle.
class PasswordField extends StatefulWidget {
  const PasswordField({
    required this.controller,
    super.key,
    this.hint = AppStrings.passwordHint,
    this.isNew = false,
    this.errorText,
    this.focusNode,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;

  /// A new password (sign up, reset) rather than the current one, so
  /// password managers offer to generate and save it.
  final bool isNew;
  final String? errorText;
  final FocusNode? focusNode;
  final ValueChanged<String>? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AppTextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      hint: widget.hint,
      obscureText: _hidden,
      errorText: widget.errorText,
      textInputAction: TextInputAction.done,
      onSubmitted: widget.onSubmitted,
      autofillHints: [
        if (widget.isNew) AutofillHints.newPassword else AutofillHints.password,
      ],
      suffix: IconButton(
        tooltip: _hidden ? AppStrings.showPassword : AppStrings.hidePassword,
        color: t.textMuted,
        icon: Icon(
          _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        ),
        onPressed: () => setState(() => _hidden = !_hidden),
      ),
    );
  }
}

/// Busy flag, message and error handling shared by the auth forms.
mixin AuthFormState<T extends StatefulWidget> on State<T> {
  bool busy = false;
  String? error;
  String? notice;

  /// Runs [action] with the button in its loading state. Returns false if
  /// it failed; the failure is shown as [error].
  Future<bool> run(Future<void> Function() action) async {
    if (busy) return false;
    setState(() {
      busy = true;
      error = null;
      notice = null;
    });
    try {
      await action();
      return true;
    } on AuthFailure catch (e) {
      if (mounted) setState(() => error = AppStrings.authError(e.kind));
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
