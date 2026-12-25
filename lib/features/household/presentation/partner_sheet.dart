import 'package:athena/core/theme/app_colors.dart';
import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/household/domain/household.dart';
import 'package:athena/features/profile/presentation/user_photo.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/app_bottom_sheet.dart';
import 'package:athena/shared/widgets/app_text_field.dart';
import 'package:athena/shared/widgets/glass_card.dart';
import 'package:athena/shared/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens the "Partner" sheet from the Figma "Profile Tuts Partner 6" frame.
Future<void> showPartnerSheet(BuildContext context) =>
    showAppBottomSheet<void>(context, builder: (_) => const PartnerSheet());

/// Create a household, show and copy its invite code, or join a partner's
/// household with their code.
class PartnerSheet extends ConsumerStatefulWidget {
  const PartnerSheet({super.key});

  @override
  ConsumerState<PartnerSheet> createState() => _PartnerSheetState();
}

class _PartnerSheetState extends ConsumerState<PartnerSheet> {
  final _code = TextEditingController();
  bool _joining = false;
  bool _busy = false;
  String? _error;
  String? _notice;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<void> Function(HouseholdController c) action, {
    String? notice,
  }) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await action(ref.read(householdProvider.notifier));
      if (mounted) setState(() => _notice = notice);
    } on HouseholdFailure catch (e) {
      if (mounted) setState(() => _error = AppStrings.householdError(e.kind));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _join() async {
    final code = _code.text.trim();
    if (code.isEmpty) return;
    await _run((c) => c.join(code));
    if (mounted && _error == null) setState(() => _joining = false);
  }

  Future<void> _copy(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) setState(() => _notice = AppStrings.codeCopied);
  }

  Future<void> _confirmLeave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.leaveTitle),
        content: const Text(AppStrings.leaveBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(AppStrings.leave),
          ),
        ],
      ),
    );
    if (ok ?? false) await _run((c) => c.leave());
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final loaded = ref.watch(householdProvider);
    final household = loaded.value;
    final loading = loaded.isLoading && !loaded.hasError && household == null;
    final hasPartner = household?.hasPartner ?? false;
    final isOwner =
        household?.members.any(
          (m) => m.role == HouseholdRole.owner && _isMe(m),
        ) ??
        false;
    final white = t.onGradient;
    final soft = white.withValues(alpha: 0.81);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(
            AppStrings.partner,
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
              Text(
                (hasPartner ? AppStrings.yourHousehold : AppStrings.addPartner)
                    .toUpperCase(),
                style: AppTextStyles.bodyStrong.copyWith(
                  color: const Color(0xFFE2EBF4),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (loading)
                const SkeletonScope(
                  show: true,
                  child: Column(
                    children: [
                      Bone(
                        solid: true,
                        onHeader: true,
                        radius: AppRadius.input,
                        child: SizedBox(width: double.infinity, height: 44),
                      ),
                      SizedBox(height: AppSpacing.md),
                      Bone(
                        solid: true,
                        onHeader: true,
                        radius: AppRadius.input,
                        child: SizedBox(width: double.infinity, height: 44),
                      ),
                      SizedBox(height: AppSpacing.md),
                    ],
                  ),
                ),
              if (household == null && !loading) ...[
                _GlassButton(
                  label: AppStrings.createHousehold,
                  onPressed: _busy
                      ? null
                      : () => _run((c) => c.create(kDefaultHouseholdName)),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (!hasPartner && !loading) ...[
                if (!_joining)
                  _GlassButton(
                    label: AppStrings.joinWithCode,
                    onPressed: _busy
                        ? null
                        : () => setState(() => _joining = true),
                  )
                else ...[
                  AppTextField(
                    controller: _code,
                    hint: AppStrings.inviteCodeHint,
                    onGradient: true,
                    textInputAction: TextInputAction.go,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                      LengthLimitingTextInputFormatter(8),
                    ],
                    onSubmitted: (_) => _join(),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _GlassButton(
                    label: AppStrings.join,
                    loading: _busy,
                    onPressed: _busy ? null : _join,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    AppStrings.joinNote,
                    style: AppTextStyles.caption.copyWith(color: soft),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
              ],
              // A household of two is full, so the code is only shown while
              // waiting for a partner.
              if (household != null && !hasPartner) ...[
                Text(
                  AppStrings.yourInviteCode.toUpperCase(),
                  style: AppTextStyles.label.copyWith(
                    color: const Color(0xFFE2EBF4),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                _CodeBox(
                  code: household.inviteCode,
                  onCopy: () => _copy(household.inviteCode),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  AppStrings.shareCode,
                  style: AppTextStyles.caption.copyWith(color: soft),
                ),
                if (isOwner)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: _busy
                          ? null
                          : () => _run(
                              (c) => c.regenerateCode(),
                              notice: AppStrings.newCodeDone,
                            ),
                      style: TextButton.styleFrom(
                        foregroundColor: white,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(48, 40),
                      ),
                      child: const Text(AppStrings.newCode),
                    ),
                  ),
              ],
              if (hasPartner) ...[
                for (final m in household!.members)
                  _MemberRow(member: m, isMe: _isMe(m)),
              ],
            ],
          ),
        ),
        if (_error != null || _notice != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Semantics(
              liveRegion: true,
              child: Row(
                children: [
                  Icon(
                    _error != null
                        ? Icons.error_outline
                        : Icons.check_circle_outline,
                    size: 18,
                    color: white,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      _error ?? _notice!,
                      style: AppTextStyles.caption.copyWith(color: white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        Center(
          child: Text(
            AppStrings.createJoinHousehold,
            style: AppTextStyles.caption.copyWith(
              color: white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (hasPartner)
          Center(
            child: TextButton(
              onPressed: _busy ? null : _confirmLeave,
              style: TextButton.styleFrom(foregroundColor: soft),
              child: const Text(AppStrings.leaveHousehold),
            ),
          ),
      ],
    );
  }

  bool _isMe(HouseholdMember m) => m.userId == ref.read(currentUserIdProvider);
}

/// Translucent full-width button from the sheet (white at 30%, radius 10).
class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.label,
    required this.onPressed,
    this.loading = false,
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

/// The white invite code box with the copy icon.
class _CodeBox extends StatelessWidget {
  const _CodeBox({required this.code, required this.onCopy});

  final String code;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      height: 44,
      padding: const EdgeInsets.only(left: AppSpacing.md),
      decoration: BoxDecoration(
        color: t.card.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(AppRadius.input),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Expanded(
            child: SelectableText(
              code,
              maxLines: 1,
              style: AppTextStyles.body.copyWith(
                fontSize: 18,
                letterSpacing: 2,
                color: t.onCard.withValues(alpha: 0.8),
              ),
            ),
          ),
          IconButton(
            tooltip: AppStrings.copyCode,
            onPressed: onCopy,
            icon: Image.asset(
              'assets/brand/copy_icon.png',
              color: context.isDark ? t.onCard : null,
              width: 15,
              height: 15,
              errorBuilder: (context, error, stack) =>
                  const Icon(Icons.copy_rounded, size: 15),
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member, required this.isMe});

  final HouseholdMember member;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tags = [
      if (isMe) AppStrings.you,
      if (member.role == HouseholdRole.owner) AppStrings.owner,
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: t.onGradient,
              shape: BoxShape.circle,
            ),
            child: UserPhoto(
              userId: member.userId,
              fallback: Center(
                child: Text(
                  member.initial,
                  style: AppTextStyles.bodyStrong.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              member.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyStrong.copyWith(color: t.onGradient),
            ),
          ),
          if (tags.isNotEmpty)
            Text(
              tags.join(' · '),
              style: AppTextStyles.caption.copyWith(
                color: t.onGradient.withValues(alpha: 0.81),
              ),
            ),
        ],
      ),
    );
  }
}
