import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/supabase/backend_providers.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/auth/domain/auth_validation.dart';
import 'package:athena/features/auth/presentation/widgets/auth_layout.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Log in with email and password. Not in the Figma file: built from the
/// Sign Up frame's layout.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key, this.initialEmail});

  final String? initialEmail;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen>
    with AuthFormState {
  late final _email = TextEditingController(text: widget.initialEmail);
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  String? _emailError;
  String? _socialNotice;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _logIn() async {
    if (!AuthValidation.isValidEmail(_email.text)) {
      setState(() => _emailError = AppStrings.invalidEmail);
      return;
    }
    setState(() => _emailError = null);
    final email = AuthValidation.normalizeEmail(_email.text);
    final auth = ref.read(authRepositoryProvider);
    var unconfirmed = false;
    await run(() async {
      try {
        await auth.signIn(email: email, password: _password.text);
      } on AuthFailure catch (e) {
        if (e.kind != AuthFailureKind.emailNotConfirmed) rethrow;
        // Signed up but never confirmed: send a fresh code and go verify.
        unconfirmed = true;
        await auth.resendSignUpCode(email);
      }
    });
    // On success the session moves the user on by itself.
    if (unconfirmed && mounted) context.go(AppRoutes.verifyEmailFor(email));
  }

  @override
  Widget build(BuildContext context) {
    void social(String provider) =>
        setState(() => _socialNotice = AppStrings.socialNotReady(provider));
    return AuthLayout(
      title: AppStrings.welcomeBack,
      subtitle: AppStrings.logInSubtitle,
      children: [
        AuthField(
          controller: _email,
          hint: AppStrings.emailHint,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          errorText: _emailError,
          onSubmitted: (_) => _passwordFocus.requestFocus(),
        ),
        const SizedBox(height: AuthSpec.fieldGap),
        PasswordField(
          controller: _password,
          focusNode: _passwordFocus,
          onSubmitted: (_) => _logIn(),
        ),
        AuthLink(
          label: AppStrings.forgotPassword,
          alignment: Alignment.centerRight,
          onPressed: () => context.push(
            AppRoutes.forgotPasswordFor(
              AuthValidation.normalizeEmail(_email.text),
            ),
          ),
        ),
        if (error != null) AuthMessage(error!),
        AuthButton(label: AppStrings.logIn, loading: busy, onPressed: _logIn),
        const SizedBox(height: AuthSpec.sectionGap),
        AuthSocialButtons(
          onGoogle: busy ? null : () => social('Google'),
          onApple: busy ? null : () => social('Apple'),
        ),
        if (_socialNotice != null) ...[
          const SizedBox(height: AuthSpec.socialGap),
          AuthMessage(_socialNotice!),
        ] else
          const SizedBox(height: AuthSpec.socialGap),
        AuthLink(
          prefix: AppStrings.newHere,
          label: AppStrings.signUpLink,
          onPressed: () => context.go(AppRoutes.signUp),
        ),
      ],
    );
  }
}
