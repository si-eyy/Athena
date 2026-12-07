import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/supabase/backend_providers.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/auth/domain/auth_validation.dart';
import 'package:athena/features/auth/presentation/widgets/auth_layout.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Figma "Sign Up" (node 155:338). Email first, as in the design; Continue
/// then asks for a password on the same screen.
///
/// TODO(auth): "Continue with Google" and "Continue with Apple" are drawn as
/// in the design but only say they are not ready, until those providers are
/// set up in Supabase (Apple needs the paid developer account, Phase 11).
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
  String? _socialNotice;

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
    void social(String provider) =>
        setState(() => _socialNotice = AppStrings.socialNotReady(provider));
    return AuthLayout(
      title: AppStrings.createAccount,
      subtitle: _askPassword
          ? AppStrings.createPasswordSubtitle
          : AppStrings.signUpSubtitle,
      children: [
        AuthField(
          controller: _email,
          hint: AppStrings.emailHint,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          enabled: !_askPassword,
          errorText: _emailError,
          onSubmitted: (_) => _continue(),
        ),
        if (_askPassword) ...[
          const SizedBox(height: AuthSpec.fieldGap),
          PasswordField(
            controller: _password,
            focusNode: _passwordFocus,
            isNew: true,
            errorText: _passwordError,
            onSubmitted: (_) => _createAccount(),
          ),
          AuthHint(AppStrings.passwordTooShort()),
        ],
        const SizedBox(height: AuthSpec.fieldGap),
        if (error != null) AuthMessage(error!),
        AuthButton(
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
        const SizedBox(height: AuthSpec.sectionGap),
        AuthSocialButtons(
          onGoogle: busy ? null : () => social('Google'),
          onApple: busy ? null : () => social('Apple'),
        ),
        if (_socialNotice != null) ...[
          const SizedBox(height: AuthSpec.socialGap),
          AuthMessage(_socialNotice!),
        ] else
          const SizedBox(height: AuthSpec.sectionGap),
        const TermsNote(),
        const SizedBox(height: AuthSpec.socialGap),
        AuthLink(
          prefix: AppStrings.haveAccount,
          label: AppStrings.logIn,
          onPressed: () => context.go(AppRoutes.signIn),
        ),
      ],
    );
  }
}
