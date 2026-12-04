import 'dart:async';

import 'package:athena/core/athena/athena_art.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/supabase/backend_providers.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/auth/domain/auth_validation.dart';
import 'package:athena/features/auth/presentation/widgets/auth_layout.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/app_text_field.dart';
import 'package:athena/shared/widgets/athena_image.dart';
import 'package:athena/shared/widgets/buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Enter the code from the sign-up email. A correct code signs the user in
/// and the session moves them on to onboarding.
///
/// The code only appears in the email if the Supabase "Confirm signup"
/// template includes {{ .Token }} (see README). With the default template
/// the email has a link instead: tapping it confirms the account, and the
/// user then logs in here.
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({required this.email, super.key});

  final String email;

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen>
    with AuthFormState {
  /// Supabase lets an address get one email per 60 seconds.
  static const int resendCooldown = 60;

  final _code = TextEditingController();
  String? _codeError;
  int _wait = resendCooldown;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _wait = resendCooldown);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _wait--);
      if (_wait <= 0) timer.cancel();
    });
  }

  Future<void> _verify() async {
    if (!AuthValidation.isValidCode(_code.text)) {
      setState(() => _codeError = AppStrings.invalidCodeFormat);
      return;
    }
    setState(() => _codeError = null);
    await run(
      () => ref
          .read(authRepositoryProvider)
          .verifySignUpCode(
            email: widget.email,
            code: AuthValidation.normalizeCode(_code.text),
          ),
    );
  }

  Future<void> _resend() async {
    final ok = await run(
      () => ref.read(authRepositoryProvider).resendSignUpCode(widget.email),
    );
    if (ok && mounted) {
      setState(() => notice = AppStrings.codeResent);
      _startCooldown();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AuthLayout(
      title: AppStrings.checkEmail,
      subtitle: AppStrings.codeSentTo(widget.email),
      header: const AthenaImage(art: AthenaArt.wave, height: 124),
      children: [
        AppTextField(
          controller: _code,
          hint: AppStrings.codeHint,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          errorText: _codeError,
          onSubmitted: (_) => _verify(),
        ),
        const SizedBox(height: AppSpacing.md),
        if (error != null) AuthMessage(error!),
        if (notice != null) AuthMessage(notice!, isError: false),
        BlackButton(
          label: AppStrings.verify,
          loading: busy,
          onPressed: _verify,
        ),
        AuthLink(
          label: _wait > 0 ? AppStrings.resendIn(_wait) : AppStrings.resendCode,
          onPressed: _wait > 0 || busy ? null : _resend,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          AppStrings.verifyHelp,
          textAlign: TextAlign.center,
          style: AppTextStyles.caption.copyWith(color: t.textMuted),
        ),
        AuthLink(
          label: AppStrings.backToLogIn,
          onPressed: () => context.go(
            Uri(
              path: AppRoutes.signIn,
              queryParameters: {'email': widget.email},
            ).toString(),
          ),
        ),
      ],
    );
  }
}
