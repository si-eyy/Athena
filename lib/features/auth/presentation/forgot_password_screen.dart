import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/supabase/backend_providers.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/features/auth/domain/auth_validation.dart';
import 'package:athena/features/auth/presentation/widgets/auth_layout.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/app_text_field.dart';
import 'package:athena/shared/widgets/buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Two steps on one screen: ask for a reset code, then enter the code with
/// a new password. Success signs the user in and the session moves them on.
///
/// Needs {{ .Token }} in the Supabase "Reset password" email template (see
/// README): the default template only has a link, which a mobile app cannot
/// open without deep links.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail});

  final String? initialEmail;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen>
    with AuthFormState {
  late final _email = TextEditingController(text: widget.initialEmail);
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _codeSent = false;
  String? _emailError;
  String? _codeError;
  String? _passwordError;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  String get _normalizedEmail => AuthValidation.normalizeEmail(_email.text);

  Future<void> _sendCode() async {
    if (!AuthValidation.isValidEmail(_email.text)) {
      setState(() => _emailError = AppStrings.invalidEmail);
      return;
    }
    setState(() => _emailError = null);
    final ok = await run(
      () =>
          ref.read(authRepositoryProvider).sendPasswordReset(_normalizedEmail),
    );
    if (ok && mounted) setState(() => _codeSent = true);
  }

  Future<void> _reset() async {
    final codeOk = AuthValidation.isValidCode(_code.text);
    final passwordOk = AuthValidation.isValidPassword(_password.text);
    setState(() {
      _codeError = codeOk ? null : AppStrings.invalidCodeFormat;
      _passwordError = passwordOk ? null : AppStrings.passwordTooShort();
    });
    if (!codeOk || !passwordOk) return;
    await run(
      () => ref
          .read(authRepositoryProvider)
          .resetPassword(
            email: _normalizedEmail,
            code: AuthValidation.normalizeCode(_code.text),
            newPassword: _password.text,
          ),
    );
  }

  void _backToLogIn() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.signIn);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: AppStrings.resetPassword,
      subtitle: _codeSent
          ? AppStrings.resetCodeSentTo(_normalizedEmail)
          : AppStrings.resetSubtitle,
      children: [
        AppTextField(
          controller: _email,
          hint: AppStrings.emailHint,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          enabled: !_codeSent,
          errorText: _emailError,
          onSubmitted: (_) => _sendCode(),
        ),
        const SizedBox(height: AppSpacing.md),
        if (_codeSent) ...[
          AppTextField(
            controller: _code,
            hint: AppStrings.codeHint,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            errorText: _codeError,
          ),
          const SizedBox(height: AppSpacing.md),
          PasswordField(
            controller: _password,
            hint: AppStrings.newPasswordHint,
            isNew: true,
            errorText: _passwordError,
            onSubmitted: (_) => _reset(),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (error != null) AuthMessage(error!),
        BlackButton(
          label: _codeSent ? AppStrings.setNewPassword : AppStrings.sendCode,
          loading: busy,
          onPressed: _codeSent ? _reset : _sendCode,
        ),
        if (_codeSent)
          AuthLink(
            label: AppStrings.resendCode,
            onPressed: busy ? null : _sendCode,
          ),
        AuthLink(label: AppStrings.backToLogIn, onPressed: _backToLogIn),
      ],
    );
  }
}
