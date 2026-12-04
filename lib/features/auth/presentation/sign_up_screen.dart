import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/supabase/backend_providers.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/auth/domain/auth_validation.dart';
import 'package:athena/features/auth/presentation/widgets/auth_layout.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/app_text_field.dart';
import 'package:athena/shared/widgets/buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Figma "Sign Up" (node 155:338). Email first, as in the design; Continue
/// then asks for a password on the same screen.
///
/// TODO(design): "Continue with Google" and "Continue with Apple" from the
/// design are left out until those providers are set up in Supabase (Apple
/// needs the paid developer account, see Roadmap Phase 11).
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen>
    with AuthFormState {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _askPassword = false;
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _continue() {
    if (!AuthValidation.isValidEmail(_email.text)) {
      setState(() => _emailError = AppStrings.invalidEmail);
      return;
    }
    setState(() {
      _emailError = null;
      _askPassword = true;
    });
    _passwordFocus.requestFocus();
  }

  Future<void> _createAccount() async {
    if (!AuthValidation.isValidPassword(_password.text)) {
      setState(() => _passwordError = AppStrings.passwordTooShort());
      return;
    }
    setState(() => _passwordError = null);
    final email = AuthValidation.normalizeEmail(_email.text);
    var outcome = SignUpOutcome.signedIn;
    final ok = await run(() async {
      outcome = await ref
          .read(authRepositoryProvider)
          .signUp(email: email, password: _password.text);
    });
    // When signed in straight away, the session moves the user on.
    if (ok && mounted && outcome == SignUpOutcome.needsVerification) {
      context.go(AppRoutes.verifyEmailFor(email));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AuthLayout(
      title: AppStrings.createAccount,
      subtitle: _askPassword
          ? AppStrings.createPasswordSubtitle
          : AppStrings.signUpSubtitle,
      children: [
        AppTextField(
          controller: _email,
          hint: AppStrings.emailHint,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          enabled: !_askPassword,
          errorText: _emailError,
          onSubmitted: (_) => _continue(),
        ),
        const SizedBox(height: AppSpacing.md),
        if (_askPassword) ...[
          PasswordField(
            controller: _password,
            focusNode: _passwordFocus,
            isNew: true,
            errorText: _passwordError,
            onSubmitted: (_) => _createAccount(),
          ),
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              AppStrings.passwordTooShort(),
              style: AppTextStyles.caption.copyWith(color: t.textMuted),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (error != null) AuthMessage(error!),
        BlackButton(
          label: _askPassword
              ? AppStrings.createAccountButton
              : AppStrings.continueLabel,
          loading: busy,
          onPressed: _askPassword ? _createAccount : _continue,
        ),
        if (_askPassword)
          AuthLink(
            label: AppStrings.changeEmail,
            onPressed: busy
                ? null
                : () => setState(() {
                    _askPassword = false;
                    _password.clear();
                    error = null;
                  }),
          ),
        const SizedBox(height: AppSpacing.lg),
        const TermsNote(),
        const SizedBox(height: AppSpacing.sm),
        AuthLink(
          prefix: AppStrings.haveAccount,
          label: AppStrings.logIn,
          onPressed: () => context.go(AppRoutes.signIn),
        ),
      ],
    );
  }
}
