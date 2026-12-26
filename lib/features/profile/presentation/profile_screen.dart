import 'package:athena/features/profile/application/theme_mode.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/core/theme/app_colors.dart';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:athena/core/supabase/fresh_session.dart';
import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/core/supabase/backend_providers.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/household/application/household_controller.dart';
import 'package:athena/features/household/domain/household.dart';
import 'package:athena/features/household/presentation/partner_sheet.dart';
import 'package:athena/features/profile/application/my_profile.dart';
import 'package:athena/features/profile/application/profile_actions.dart';
import 'package:athena/features/profile/data/image_picker_photo_picker.dart';
import 'package:athena/features/profile/presentation/crop_photo_screen.dart';
import 'package:athena/features/profile/presentation/profile_sheets.dart';
import 'package:athena/features/profile/presentation/user_photo.dart';
import 'package:athena/features/tour/application/tour_controller.dart';
import 'package:athena/features/transactions/presentation/sync_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Values from the Figma frame "Profile Tuts Partner 9" (node 144:2541)
/// and, with a partner, "Profile Tuts Partner 8" (144:2862). Inter in
/// Figma; DM Sans here, the app font.
abstract final class ProfileSpec {
  static const double frameWidth = 390;
  static Color label(BuildContext c) =>
      c.pick(const Color(0xCC1A1D20), AppColors.darkText);
  static Color fieldText(BuildContext c) => c.fade(0x99);
  static Color fieldBorder(BuildContext c) =>
      c.pick(const Color(0x33000000), AppColors.darkBorder);
  static Color prefText(BuildContext c) =>
      c.pick(const Color(0xB31A1D20), AppColors.darkText);
  static Color toggleOff(BuildContext c) =>
      c.pick(const Color(0xFFE2E9F3), const Color(0xFF46557F));
  static Color page(BuildContext c) =>
      c.pick(Colors.white, AppColors.darkBottom);
  static Color bgTop(BuildContext c) =>
      c.pick(const Color(0xFFC1DBF4), const Color(0xFF1A2650));
  static Color bgBottom(BuildContext c) =>
      c.pick(const Color(0xFF5D7CBC), AppColors.darkDeep);
}

/// Profile: your picture, name, email and password; your partner; the
/// notification switch; sign out.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  /// The switch's position while its save is on the way.
  /// The new picture while it uploads: shown straight away.
  Uint8List? _newPhoto;
  bool _choosing = false;

  void _snack(String text, {AthenaNotice notice = AthenaNotice.hello}) =>
      showAthenaSnack(context, aboveNav: true, notice: notice, text: text);

  Future<void> _changePhoto() async {
    if (_choosing || _newPhoto != null) return;
    if (!ref.read(photoPickerProvider).available) {
      _snack(AppStrings.photoNotInBuild);
      return;
    }
    _choosing = true;
    // An earlier message would cover the crop page's buttons.
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    try {
      final picked = await ref.read(photoPickerProvider).pick();
      if (picked == null || !mounted) return;
      final photo = await cropPhoto(context, picked.bytes);
      if (photo == null || !mounted) return;
      setState(() => _newPhoto = photo);
      await ref.read(profileActionsProvider).savePhoto(photo);
      if (mounted) _snack(AppStrings.photoSaved);
    } on UnsupportedPhoto {
      if (mounted) {
        _snack(AppStrings.photoWrongType, notice: AthenaNotice.notAllowed);
      }
    } on Object catch (_) {
      if (mounted) _snack(AppStrings.photoFailed, notice: AthenaNotice.error);
    } finally {
      _choosing = false;
      if (mounted) setState(() => _newPhoto = null);
    }
  }

  Future<void> _rename(String current) async {
    final saved = await showNameSheet(context, current);
    if ((saved ?? false) && mounted) _snack(AppStrings.nameSaved);
  }

  Future<void> _password() async {
    final saved = await showPasswordSheet(context);
    if ((saved ?? false) && mounted) _snack(AppStrings.passwordChanged);
  }

  /// Changes at once; goes back if it could not be saved.
  Future<void> _setDarkMode(bool on) async {
    try {
      await ref.read(themeModeProvider.notifier).setDark(on: on);
    } on Object catch (e) {
      if (mounted) _snack(saveErrorText(e));
    }
  }

  Future<void> _signOut() async {
    final waiting = ref.read(moneySyncProvider).changes;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.signOutQuestion),
        content: Text(
          waiting == 0
              ? AppStrings.signOutBody
              : '${AppStrings.signOutBody}\n\n'
                    '${AppStrings.signOutWaiting(waiting)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(AppStrings.signOut),
          ),
        ],
      ),
    );
    if ((yes ?? false) && mounted) {
      await ref.read(sessionProvider.notifier).signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentUserIdProvider);
    final email = ref.watch(authRepositoryProvider).currentUser?.email ?? '';
    final mine = ref.watch(myProfileProvider);
    final profile = mine.value;
    final loading = mine.isLoading && !mine.hasError && profile == null;
    final typed = profile?.displayName.trim() ?? '';
    final name = typed.isNotEmpty
        ? typed
        : HouseholdMember(
            userId: '',
            role: HouseholdRole.member,
            email: email,
          ).label;
    final household = ref.watch(householdProvider).value;
    HouseholdMember? partner;
    for (final m in household?.members ?? const <HouseholdMember>[]) {
      if (m.userId != me) partner = m;
    }
    final picture = me == null ? null : ref.watch(avatarProvider(me));
    final photo = _newPhoto ?? picture?.value;

    return SkeletonScope(
      show: loading,
      child: ColoredBox(
        color: ProfileSpec.page(context),
        child: LayoutBuilder(
          builder: (context, box) {
            final scale = math.min(box.maxWidth / ProfileSpec.frameWidth, 1.25);
            final insets = MediaQuery.paddingOf(context);
            // Figma's frame starts with a 44 px status bar.
            final dy = insets.top / scale - 44;
            // At least a screen tall, so the blue reaches the bottom edge.
            return TopBarTint(
              page: ProfileSpec.page(context),
              header: TopBarHeader(
                left:
                    (box.maxWidth - ProfileSpec.frameWidth * scale) / 2 +
                    -4 * scale,
                width: 397 * scale,
                bottom: (223 + dy) * scale,
                colors: HomeSpec.header(context),
              ),
              child: SingleChildScrollView(
                child: Center(
                  child: SizedBox(
                    width: ProfileSpec.frameWidth * scale,
                    child: FittedBox(
                      fit: BoxFit.fitWidth,
                      alignment: Alignment.topCenter,
                      child: Container(
                        width: ProfileSpec.frameWidth,
                        constraints: BoxConstraints(
                          minHeight: box.maxHeight / scale,
                        ),
                        child: Stack(
                          clipBehavior: Clip.hardEdge,
                          children: [
                            Positioned(
                              left: -7,
                              top: 193 + dy,
                              width: 412,
                              bottom: -52,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(15),
                                  ),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      ProfileSpec.bgTop(context),
                                      ProfileSpec.bgBottom(context),
                                    ],
                                    stops: [0.45673, 0.97115],
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: -4,
                              top: math.min(-17 + dy, 0),
                              width: 397,
                              height: 240 + math.max(-17 + dy, 0),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(39),
                                  ),
                                  gradient: LinearGradient(
                                    colors: HomeSpec.header(context),
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                20,
                                54 + dy,
                                20,
                                // Room for the floating nav bar.
                                97 + insets.bottom / scale,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Container(
                                    constraints: const BoxConstraints(
                                      minHeight: 49,
                                    ),
                                    alignment: Alignment.topCenter,
                                    child: Semantics(
                                      header: true,
                                      child: Text(
                                        AppStrings.profileTitle,
                                        style: HomeSpec.text(
                                          context,
                                          20,
                                          weight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                  // The frosted panel with both cards; the
                                  // info card's top is under the other one.
                                  TourMark(
                                    TourSpot.account,
                                    radius: 24,
                                    child: Stack(
                                      children: [
                                        Positioned.fill(
                                          child: _Glass(
                                            radius: 24,
                                            color: Color(0x14FFFFFF),
                                            border: context.pick(
                                              const Color(0x91FFFFFF),
                                              const Color(0x26FFFFFF),
                                            ),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                            4,
                                            48,
                                            5,
                                            9,
                                          ),
                                          child: _UserInfoCard(
                                            name: name,
                                            email: email,
                                            onName: () => _rename(typed),
                                            onPassword: _password,
                                          ),
                                        ),
                                        Positioned(
                                          left: 5,
                                          top: 7,
                                          width: 340,
                                          height: 124,
                                          child: _ProfileCard(
                                            name: name,
                                            email: email,
                                            photo: photo,
                                            uploading: _newPhoto != null,
                                            partner: partner,
                                            onPhoto: _changePhoto,
                                            onPartner: () =>
                                                showPartnerSheet(context),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 15),
                                  TourMark(
                                    TourSpot.preferences,
                                    child: _PreferencesCard(
                                      dark: context.isDark,
                                      onDarkMode: _setDarkMode,
                                      onTour: ref
                                          .read(tourProvider.notifier)
                                          .start,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  RaisedPillButton(
                                    label: AppStrings.signOut,
                                    onPressed: _signOut,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Frosted glass: blur 6 in Figma (sigma 3), a tint and a hairline.
class _Glass extends StatelessWidget {
  const _Glass({
    required this.radius,
    required this.border,
    this.color,
    this.gradient,
    this.child,
  });

  final double radius;
  final Color border;
  final Color? color;
  final Gradient? gradient;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: r,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            gradient: gradient,
            borderRadius: r,
            border: Border.all(color: border),
          ),
          child: child ?? const SizedBox.expand(),
        ),
      ),
    );
  }
}

/// The green-to-blue glass card holding Display Name, Password and Email.
/// Its top is hidden under the profile card, as in Figma.
class _UserInfoCard extends StatelessWidget {
  const _UserInfoCard({
    required this.name,
    required this.email,
    required this.onName,
    required this.onPassword,
  });

  final String name;
  final String email;
  final VoidCallback onName;
  final VoidCallback onPassword;

  @override
  Widget build(BuildContext context) {
    return _Glass(
      radius: 20,
      border: const Color(0x40FFFFFF),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: context.isDark
            ? const [Color(0x753F8570), Color(0x754A68AE)]
            : const [Color(0x759CE4BE), Color(0x755B7ABB)],
      ),
      child: Padding(
        // 95 px down, clear of the profile card.
        padding: const EdgeInsets.fromLTRB(12, 95, 12, 27),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text(
                AppStrings.userInfo,
                style: HomeSpec.text(context, 16, weight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 19),
            _Field(
              label: AppStrings.displayName,
              semantics: '${AppStrings.editName}: $name',
              onTap: onName,
              child: Bone(
                width: 96,
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: HomeSpec.text(
                    context,
                    14,
                    color: ProfileSpec.fieldText(context),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            _Field(
              label: AppStrings.password,
              semantics: AppStrings.changePassword,
              onTap: onPassword,
              child: CustomPaint(
                size: Size(129, 26),
                painter: _DotsPainter(ProfileSpec.fieldText(context)),
              ),
            ),
            const SizedBox(height: 14),
            _Field(
              label: AppStrings.emailAddress,
              semantics: '${AppStrings.emailAddress}: $email',
              child: Text(
                email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: HomeSpec.text(
                  context,
                  13,
                  color: ProfileSpec.fieldText(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A white 315 x 38 field under its label. Tappable ones open a sheet, from
/// the label too; email is read-only.
class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.child,
    required this.semantics,
    this.onTap,
  });

  final String label;
  final Widget child;
  final String semantics;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: semantics,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 3, bottom: 2),
              child: Text(
                label,
                style: HomeSpec.text(
                  context,
                  12,
                  weight: FontWeight.w500,
                  color: ProfileSpec.label(context),
                ),
              ),
            ),
            Container(
              width: 315,
              constraints: const BoxConstraints(minHeight: 38),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: context.pick(Colors.white, AppColors.darkInput),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: ProfileSpec.fieldBorder(context)),
              ),
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

/// Figma's "..............": fourteen 40 px full stops, a hidden password.
class _DotsPainter extends CustomPainter {
  const _DotsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    const n = 14;
    final step = size.width / n;
    for (var i = 0; i < n; i++) {
      canvas.drawCircle(Offset(step * (i + 0.5), size.height / 2), 2.6, p);
    }
  }

  @override
  bool shouldRepaint(_DotsPainter oldDelegate) => oldDelegate.color != color;
}

/// The white card: picture with its upload button, name, email, and the
/// partner button (+, or your partner's picture once you have one).
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.name,
    required this.email,
    required this.photo,
    required this.uploading,
    required this.partner,
    required this.onPhoto,
    required this.onPartner,
  });

  final String name;
  final String email;
  final Uint8List? photo;
  final bool uploading;
  final HouseholdMember? partner;
  final VoidCallback onPhoto;
  final VoidCallback onPartner;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: HomeSpec.card(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x40FFFFFF)),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 17,
            top: 24,
            child: Semantics(
              button: true,
              label: AppStrings.changePhoto,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onPhoto,
                child: SizedBox(
                  width: 80,
                  height: 80,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Bone(
                        solid: true,
                        radius: 37.5,
                        child: _Avatar(photo: photo, uploading: uploading),
                      ),
                      const Positioned(
                        right: 0,
                        bottom: 0,
                        child: _CameraBadge(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 104,
            top: 31,
            right: 56,
            child: Bone(
              width: 130,
              radius: 8,
              // Large already: it keeps its size when the text setting
              // grows, clear of the email under it.
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textScaler: TextScaler.noScaling,
                style: HomeSpec.text(
                  context,
                  26,
                  weight: FontWeight.w800,
                  color: context.fade(0xFF),
                ),
              ),
            ),
          ),
          Positioned(
            left: 104,
            top: 68,
            right: 16,
            // Up to two lines; the whole address is in its field below.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.6,
              child: Text(
                email,
                maxLines: TextRoom.stacked(context) ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: HomeSpec.text(
                  context,
                  12,
                  color: ProfileSpec.label(context),
                ),
              ),
            ),
          ),
          if (partner == null)
            Positioned(
              left: 293 - _PlusButton.margin,
              top: 10 - _PlusButton.margin,
              child: TourMark(
                TourSpot.partner,
                radius: 22,
                child: _PlusButton(onTap: onPartner),
              ),
            )
          else
            Positioned(
              left: 286 - _PartnerAvatar.margin,
              top: 11 - _PartnerAvatar.margin,
              child: TourMark(
                TourSpot.partner,
                radius: 22,
                child: _PartnerAvatar(member: partner!, onTap: onPartner),
              ),
            ),
        ],
      ),
    );
  }
}

/// 75 px circle with a 2 px blue ring: your photo, or Athena until you
/// upload one.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.photo, required this.uploading});

  final Uint8List? photo;
  final bool uploading;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 75,
      height: 75,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: HomeSpec.blue, width: 2),
      ),
      child: ClipOval(
        child: Stack(
          fit: StackFit.expand,
          children: [
            CirclePhoto(
              photo: photo,
              fallback: Image.asset(
                'assets/profile/avatar.jpg',
                fit: BoxFit.cover,
              ),
            ),
            if (uploading)
              const ColoredBox(
                color: Color(0x66000000),
                child: Center(
                  child: SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The upload button on the picture: a small blue camera.
class _CameraBadge extends StatelessWidget {
  const _CameraBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: HomeSpec.header(context)),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [cssShadow(0, 2, 4, const Color(0x40000000))],
      ),
      child: const Icon(
        Icons.photo_camera_rounded,
        size: 13,
        color: Colors.white,
      ),
    );
  }
}

/// Figma's "Floating Action": 35 px blue circle with a white +.
class _PlusButton extends StatelessWidget {
  const _PlusButton({required this.onTap});

  final VoidCallback onTap;

  /// Around the circle, for a tap area of 44.
  static const double margin = 4.5;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppStrings.addPartner,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 35,
          height: 35,
          margin: const EdgeInsets.all(margin),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(colors: HomeSpec.header(context)),
            boxShadow: [cssShadow(-2, 5, 4, const Color(0x40000000))],
          ),
          child: const CustomPaint(painter: _PlusPainter()),
        ),
      ),
    );
  }
}

/// The 24 px plus icon: two 14 px strokes, 3 px wide, round caps.
class _PlusPainter extends CustomPainter {
  const _PlusPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final c = size.center(Offset.zero);
    const h = 7.0;
    canvas
      ..drawLine(c.translate(-h, 0), c.translate(h, 0), p)
      ..drawLine(c.translate(0, -h), c.translate(0, h), p);
  }

  @override
  bool shouldRepaint(_PlusPainter oldDelegate) => false;
}

/// Your partner's 40 px picture, or their initial until they add one.
class _PartnerAvatar extends StatelessWidget {
  const _PartnerAvatar({required this.member, required this.onTap});

  final HouseholdMember member;
  final VoidCallback onTap;

  /// Around the circle, for a tap area of 44.
  static const double margin = 2;

  @override
  Widget build(BuildContext context) {
    final initial = member.label.isEmpty
        ? '?'
        : member.label.characters.first.toUpperCase();
    return Semantics(
      button: true,
      label: AppStrings.partnerPhoto,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          margin: const EdgeInsets.all(margin),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: HomeSpec.header(context)),
            border: Border.all(color: HomeSpec.blue, width: 2),
          ),
          child: UserPhoto(
            userId: member.userId,
            fallback: Center(
              child: Text(
                initial,
                style: HomeSpec.text(
                  context,
                  16,
                  weight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Preferences: Dark Mode, and Athena's tour once more. The Notification
/// switch comes back with the bill reminders it is for (Phase 7).
class _PreferencesCard extends StatelessWidget {
  const _PreferencesCard({
    required this.dark,
    required this.onDarkMode,
    required this.onTour,
  });

  final bool dark;
  final ValueChanged<bool> onDarkMode;
  final VoidCallback onTour;

  @override
  Widget build(BuildContext context) {
    Widget row(String icon, String text, bool on, VoidCallback? onTap) =>
        Semantics(
          toggled: on,
          label: text,
          excludeSemantics: true,
          onTap: onTap,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  Image.asset(
                    icon,
                    width: 21,
                    height: 21, // The art is black.
                    color: context.isDark ? AppColors.darkText : null,
                  ),
                  const SizedBox(width: 17),
                  Expanded(
                    child: Text(
                      text,
                      style: HomeSpec.text(
                        context,
                        14,
                        weight: FontWeight.w500,
                        color: ProfileSpec.prefText(context),
                      ),
                    ),
                  ),
                  Bone(solid: true, radius: 12.5, child: _Toggle(on: on)),
                ],
              ),
            ),
          ),
        );

    return Container(
      decoration: BoxDecoration(
        color: HomeSpec.card(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HomeSpec.cardBorder(context)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 19, 20, 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.preferences,
            style: HomeSpec.text(context, 16, weight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          row(
            'assets/profile/moon.png',
            AppStrings.darkMode,
            dark,
            () => onDarkMode(!dark),
          ),
          Semantics(
            button: true,
            label: AppStrings.takeTour,
            excludeSemantics: true,
            onTap: onTour,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTour,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  children: [
                    Icon(
                      Icons.explore_rounded,
                      size: 21,
                      color: context.pick(Colors.black, AppColors.darkText),
                    ),
                    const SizedBox(width: 17),
                    Expanded(
                      child: Text(
                        AppStrings.takeTour,
                        style: HomeSpec.text(
                          context,
                          14,
                          weight: FontWeight.w500,
                          color: ProfileSpec.prefText(context),
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 24,
                      color: HomeSpec.muted(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Figma's toggle: a 50 x 25 pill, blue with the knob right when on,
/// pale with the knob left when off. The pill is pressed into the card (an
/// inner shadow) and the knob rides on top of it (a drop shadow).
class _Toggle extends StatelessWidget {
  const _Toggle({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      width: 50,
      height: 25,
      decoration: BoxDecoration(
        color: on ? HomeSpec.blue : ProfileSpec.toggleOff(context),
        borderRadius: BorderRadius.circular(12.5),
      ),
      child: CustomPaint(
        painter: const _InnerShadowPainter(),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          alignment: on
              ? const Alignment(0.857, 0)
              : const Alignment(-0.786, 0),
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                cssShadow(0, 2, 5, const Color(0x73000000)),
                cssShadow(0, 0, 1.5, const Color(0x33000000)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shade along the inside edge of a pill, deepest at the top. Flutter's own
/// shadows only fall outside a shape, so this is the shadow of everything
/// around the pill, seen through it.
class _InnerShadowPainter extends CustomPainter {
  const _InnerShadowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final pill = RRect.fromRectAndRadius(box, Radius.circular(size.height / 2));
    final around = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(box.inflate(12))
      ..addRRect(pill);
    canvas
      ..save()
      ..clipRRect(pill)
      ..drawPath(
        around.shift(const Offset(0, 1.5)),
        Paint()
          ..color = const Color(0x61000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_InnerShadowPainter old) => false;
}
