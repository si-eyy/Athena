import 'package:athena/core/supabase/fresh_session.dart';
import 'package:athena/core/supabase/backend_providers.dart';
import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/auth/domain/auth_validation.dart';
import 'package:athena/features/profile/application/profile_actions.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens the sheet that renames you. True when the name was saved.
Future<bool?> showNameSheet(BuildContext context, String current) =>
    showAppBottomSheet<bool>(
      context,
      builder: (_) => NameSheet(current: current),
    );

/// Opens the change-password sheet. True when the password changed.
Future<bool?> showPasswordSheet(BuildContext context) =>
    showAppBottomSheet<bool>(context, builder: (_) => const PasswordSheet());

class NameSheet extends ConsumerStatefulWidget {
  const NameSheet({required this.current, super.key});

  final String current;

  /// The database has no limit; this keeps the profile card tidy.
  static const int maxLength = 40;

  @override
  ConsumerState<NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends ConsumerState<NameSheet> {
  late final _name = TextEditingController(text: widget.current);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = AppStrings.nameEmpty);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(profileActionsProvider).rename(name);
      if (mounted) Navigator.pop(context, true);
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = saveErrorText(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetBody(
      title: AppStrings.editName,
      error: _error,
      button: SheetButton(
        label: AppStrings.save,
        loading: _busy,
        onPressed: _busy ? null : _save,
      ),
      fields: [
        AppTextField(
          controller: _name,
          hint: AppStrings.nameHint,
          onGradient: true,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.name],
          inputFormatters: [
            LengthLimitingTextInputFormatter(NameSheet.maxLength),
          ],
          onSubmitted: (_) => _save(),
        ),
      ],
    );
  }
}

class PasswordSheet extends ConsumerStatefulWidget {
  const PasswordSheet({super.key});

  @override
  ConsumerState<PasswordSheet> createState() => _PasswordSheetState();
}

class _PasswordSheetState extends ConsumerState<PasswordSheet> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_current.text.isEmpty) {
      setState(() => _error = AppStrings.wrongCurrentPassword);
      return;
    }
    if (!AuthValidation.isValidPassword(_next.text)) {
      setState(() => _error = AppStrings.passwordTooShort());
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .changePassword(
            currentPassword: _current.text,
            newPassword: _next.text,
          );
      if (mounted) Navigator.pop(context, true);
    } on AuthFailure catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.kind == AuthFailureKind.invalidCredentials
              ? AppStrings.wrongCurrentPassword
              : AppStrings.authError(e.kind);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetBody(
      title: AppStrings.changePassword,
      error: _error,
      button: SheetButton(
        label: AppStrings.save,
        loading: _busy,
        onPressed: _busy ? null : _save,
      ),
      fields: [
        AppTextField(
          controller: _current,
          hint: AppStrings.currentPassword,
          onGradient: true,
          obscureText: true,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.password],
        ),
        const SizedBox(height: AppSpacing.sm),
        AppTextField(
          controller: _next,
          hint: AppStrings.newPasswordHint,
          onGradient: true,
          obscureText: true,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.newPassword],
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: AppSpacing.xs),
        AuthHintText(AppStrings.passwordTooShort()),
      ],
    );
  }
}

/// Muted helper line under a field on the blue sheet.
class AuthHintText extends StatelessWidget {
  const AuthHintText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTextStyles.caption.copyWith(
      color: context.tokens.onGradient.withValues(alpha: 0.81),
    ),
  );
}

/// Title, a glass card of fields, an error line and the button.
class _SheetBody extends StatelessWidget {
  const _SheetBody({
    required this.title,
    required this.fields,
    required this.button,
    this.error,
  });

  final String title;
  final List<Widget> fields;
  final Widget button;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final white = context.tokens.onGradient;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(
            title,
            style: AppTextStyles.body.copyWith(
              color: white,
              fontSize: 15,
              fontWeight: FontWeight.w300,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GlassCard(
          radius: 24,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...fields,
              const SizedBox(height: AppSpacing.md),
              button,
            ],
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Semantics(
              liveRegion: true,
              child: Row(
                children: [
                  Icon(Icons.error_outline, size: 18, color: white),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      error!,
                      style: AppTextStyles.caption.copyWith(color: white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}

/// The frosted button on the blue sheets.
class SheetButton extends StatelessWidget {
  const SheetButton({
    required this.label,
    required this.onPressed,
    this.loading = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(AppRadius.input);
    return Material(
      color: t.onGradient.withValues(alpha: 0.3),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: t.onGradient.withValues(alpha: 0.25)),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onPressed,
        child: SizedBox(
          height: 44,
          child: Center(
            child: loading
                ? SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: t.onGradient,
                    ),
                  )
                : Text(
                    label,
                    style: AppTextStyles.bodyStrong.copyWith(
                      color: t.onGradient,
                      fontSize: 18,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
