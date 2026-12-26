import 'package:athena/core/theme/app_colors.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Brand logo from the Figma Sign Up screen (node 155:399).
const String kLogoAsset = 'assets/brand/logo.png';

/// The logo with its black "BT" in white.
const String kLogoDarkAsset = 'assets/brand/logo_dark.png';
const String kGoogleLogoAsset = 'assets/brand/google_logo.png';
const String kAppleLogoAsset = 'assets/brand/apple_logo.png';

/// Exact values from the Figma "Sign Up" frame (node 155:338). The auth
/// screens use these instead of the app-wide tokens so they match it.
abstract final class AuthSpec {
  /// Logo top on the 844 pt tall frame; scaled with the screen height.
  static const double logoTop = 114;
  static const double frameHeight = 844;
  static const double logoSize = 124;

  /// Logo bottom (238) to the title, where the centered content starts.
  static const double logoGap = 34;
  static const double contentWidth = 327;
  static const double sectionGap = 24;
  static const double fieldGap = 16;
  static const double socialGap = 8;
  static const double controlHeight = 44;
  static const double radius = 8;

  static Color text(BuildContext c) =>
      c.pick(const Color(0xFF000000), AppColors.darkText);
  static Color muted(BuildContext c) =>
      c.pick(const Color(0xFF828282), AppColors.darkMuted);
  static Color fieldBorder(BuildContext c) =>
      c.pick(const Color(0xFFE0E0E0), AppColors.darkOutline);
  static Color divider(BuildContext c) =>
      c.pick(const Color(0xFFE6E6E6), AppColors.darkBorder);
  static Color socialFill(BuildContext c) =>
      c.pick(const Color(0xFFEEEEEE), AppColors.darkTrack);
  static Color page(BuildContext c) =>
      c.pick(const Color(0xFFFFFFFF), AppColors.darkBottom);

  /// Text on the solid Continue button.
  static Color onText(BuildContext c) =>
      c.pick(Colors.white, AppColors.darkBottom);

  /// Inter in Figma; DM Sans here, the app font.
  static TextStyle title(BuildContext c) => TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: kFontFallback,
    letterSpacing: 0,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.5,
    color: text(c),
  );
  static TextStyle subtitle(BuildContext c) => TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: kFontFallback,
    letterSpacing: 0,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: text(c),
  );
  static TextStyle field(BuildContext c) => TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: kFontFallback,
    letterSpacing: 0,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: text(c),
  );
  static TextStyle button(BuildContext c) => TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: kFontFallback,
    letterSpacing: 0,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.4,
  );
  static TextStyle small(BuildContext c) => TextStyle(
    fontFamily: kFontFamily,
    fontFamilyFallback: kFontFallback,
    letterSpacing: 0,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: muted(c),
  );
}

/// Layout shared by the auth screens, after the Figma "Sign Up" frame:
/// white page, 124 px logo 114 px from the top, a centered title and
/// subtitle, then a 327 px column of controls.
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
    final media = MediaQuery.of(context);
    // 114 from the top of the screen on an 844 tall phone, the status bar
    // included, as in the frame.
    final top =
        (media.size.height * AuthSpec.logoTop / AuthSpec.frameHeight -
                media.padding.top)
            .clamp(16.0, AuthSpec.logoTop);
    return Scaffold(
      backgroundColor: AuthSpec.page(context),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(24, top, 24, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AuthSpec.contentWidth,
              ),
              child: AutofillGroup(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child:
                          header ??
                          Image.asset(
                            context.isDark ? kLogoDarkAsset : kLogoAsset,
                            width: AuthSpec.logoSize,
                            height: AuthSpec.logoSize,
                            fit: BoxFit.cover,
                            semanticLabel: AppStrings.appLogo,
                            errorBuilder: (context, error, stack) =>
                                const SizedBox.square(
                                  dimension: AuthSpec.logoSize,
                                ),
                          ),
                    ),
                    const SizedBox(height: AuthSpec.logoGap),
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: AuthSpec.title(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: AuthSpec.subtitle(context),
                    ),
                    const SizedBox(height: AuthSpec.sectionGap),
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

OutlineInputBorder _fieldBorder(Color color) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(AuthSpec.radius),
  borderSide: BorderSide(color: color),
);

/// The Figma "Field": 40 px, white, #E0E0E0 border, radius 8, 16 px
/// padding, 14 px text with a #828282 placeholder.
class AuthField extends StatelessWidget {
  const AuthField({
    required this.controller,
    required this.hint,
    super.key,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.enabled = true,
    this.errorText,
    this.suffix,
    this.onSubmitted,
    this.inputFormatters,
    this.autofillHints,
  });

  final TextEditingController controller;
  final String hint;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final bool enabled;
  final String? errorText;
  final Widget? suffix;
  final ValueChanged<String>? onSubmitted;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) {
    final danger = context.tokens.danger;
    return TextField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      obscureText: obscureText,
      enabled: enabled,
      onSubmitted: onSubmitted,
      inputFormatters: inputFormatters,
      autofillHints: autofillHints,
      autocorrect: !obscureText,
      enableSuggestions: !obscureText,
      cursorColor: AuthSpec.text(context),
      style: AuthSpec.field(context).copyWith(
        color: enabled ? AuthSpec.text(context) : AuthSpec.muted(context),
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AuthSpec.field(
          context,
        ).copyWith(color: AuthSpec.muted(context)),
        errorText: errorText,
        errorStyle: AuthSpec.small(context).copyWith(color: danger),
        isDense: true,
        filled: true,
        fillColor: AuthSpec.page(context),
        hoverColor: AuthSpec.page(context),
        // (44 - 14 * 1.4) / 2 top and bottom makes the 44 px field.
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12.2,
        ),
        suffixIcon: suffix,
        suffixIconConstraints: const BoxConstraints.tightFor(
          width: AuthSpec.controlHeight,
          height: AuthSpec.controlHeight,
        ),
        border: _fieldBorder(AuthSpec.fieldBorder(context)),
        enabledBorder: _fieldBorder(AuthSpec.fieldBorder(context)),
        disabledBorder: _fieldBorder(AuthSpec.fieldBorder(context)),
        focusedBorder: _fieldBorder(AuthSpec.text(context)),
        errorBorder: _fieldBorder(danger),
        focusedErrorBorder: _fieldBorder(danger),
      ),
    );
  }
}

/// The Figma black "Button": 44 px, radius 8, white 14 px medium label.
class AuthButton extends StatelessWidget {
  const AuthButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return _AuthPlainButton(
      label: label,
      onPressed: enabled ? onPressed : null,
      fill: AuthSpec.text(context),
      foreground: AuthSpec.onText(context),
      loading: loading,
    );
  }
}

/// The "or" line between email and the Google / Apple buttons.
class AuthOrDivider extends StatelessWidget {
  const AuthOrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    Widget line() => Expanded(
      child: ColoredBox(
        color: AuthSpec.divider(context),
        child: SizedBox(height: 1),
      ),
    );
    return ExcludeSemantics(
      child: Row(
        children: [
          line(),
          const SizedBox(width: 8),
          Text(
            AppStrings.or,
            style: AuthSpec.field(
              context,
            ).copyWith(color: AuthSpec.muted(context)),
          ),
          const SizedBox(width: 8),
          line(),
        ],
      ),
    );
  }
}

/// "or", then Continue with Google and Continue with Apple (Figma nodes
/// 155:348 to 155:364). Not on a screen until they work.
class AuthSocialButtons extends StatelessWidget {
  const AuthSocialButtons({
    required this.onGoogle,
    required this.onApple,
    super.key,
  });

  final VoidCallback? onGoogle;
  final VoidCallback? onApple;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AuthOrDivider(),
        const SizedBox(height: AuthSpec.sectionGap),
        _AuthPlainButton(
          label: AppStrings.continueWithGoogle,
          onPressed: onGoogle,
          fill: AuthSpec.socialFill(context),
          foreground: AuthSpec.text(context),
          leading: Image.asset(kGoogleLogoAsset, width: 20, height: 20),
        ),
        const SizedBox(height: AuthSpec.socialGap),
        _AuthPlainButton(
          label: AppStrings.continueWithApple,
          onPressed: onApple,
          fill: AuthSpec.socialFill(context),
          foreground: AuthSpec.text(context),
          leading: Image.asset(
            kAppleLogoAsset,
            width: 20,
            height: 20, // The art is black.
            color: context.isDark ? AuthSpec.text(context) : null,
          ),
        ),
      ],
    );
  }
}

class _AuthPlainButton extends StatelessWidget {
  const _AuthPlainButton({
    required this.label,
    required this.onPressed,
    required this.fill,
    required this.foreground,
    this.loading = false,
    this.leading,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color fill;
  final Color foreground;
  final bool loading;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AuthSpec.radius);
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: fill,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onPressed,
          child: SizedBox(
            height: AuthSpec.controlHeight,
            width: double.infinity,
            child: Center(
              child: loading
                  ? SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: foreground,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (leading != null) ...[
                          leading!,
                          const SizedBox(width: 8),
                        ],
                        Text(
                          label,
                          style: AuthSpec.button(
                            context,
                          ).copyWith(color: foreground),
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
      padding: const EdgeInsets.only(bottom: AuthSpec.fieldGap),
      child: Semantics(
        liveRegion: true,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: AuthSpec.small(
            context,
          ).copyWith(color: isError ? t.danger : t.success),
        ),
      ),
    );
  }
}

/// "Already have an account? Log in" style row, in the small text of the
/// Figma terms line: gray prefix, black link.
class AuthLink extends StatelessWidget {
  const AuthLink({
    required this.label,
    required this.onPressed,
    super.key,
    this.prefix,
    this.alignment = Alignment.center,
  });

  final String? prefix;
  final String label;
  final VoidCallback? onPressed;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Align(
      alignment: alignment,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: [?prefix, label].join(' '),
        excludeSemantics: true,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AuthSpec.radius),
          child: Padding(
            // 18 px of text plus 2 x 13 makes a 44 px touch target.
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
            child: Wrap(
              alignment: WrapAlignment.center,
              children: [
                if (prefix != null)
                  Text('${prefix!} ', style: AuthSpec.small(context)),
                Text(
                  label,
                  style: AuthSpec.small(context).copyWith(
                    color: enabled
                        ? AuthSpec.text(context)
                        : AuthSpec.muted(context),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The Figma terms line under the buttons (node 155:365). Not on a screen
/// until its words open something.
class TermsNote extends StatelessWidget {
  const TermsNote({super.key});

  @override
  Widget build(BuildContext context) {
    final strong = AuthSpec.small(
      context,
    ).copyWith(color: AuthSpec.text(context));
    // TODO(legal): link to the real Terms of Service and Privacy Policy.
    return Text.rich(
      TextSpan(
        style: AuthSpec.small(context),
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

/// Small gray helper line under a field.
class AuthHint extends StatelessWidget {
  const AuthHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Text(text, style: AuthSpec.small(context)),
  );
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
    return AuthField(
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
        color: AuthSpec.muted(context),
        iconSize: 18,
        padding: EdgeInsets.zero,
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
