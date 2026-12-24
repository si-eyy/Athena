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
import 'package:athena/features/profile/presentation/profile_sheets.dart';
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
  static Color fieldText(BuildContext c) => c.fade(0x63);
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
  bool? _notifyPending;
  bool _uploading = false;

  void _snack(String text, {AthenaNotice notice = AthenaNotice.hello}) =>
      showAthenaSnack(context, notice: notice, text: text);

  Future<void> _changePhoto() async {
    if (_uploading) return;
    if (!ref.read(photoPickerProvider).available) {
      _snack(AppStrings.photoNotInBuild);
      return;
    }
    setState(() => _uploading = true);
    try {
      final changed = await ref.read(profileActionsProvider).changePhoto();
      if (changed && mounted) _snack(AppStrings.photoSaved);
    } on UnsupportedPhoto {
      if (mounted) _snack(AppStrings.photoWrongType);
    } on Object catch (_) {
      if (mounted) _snack(AppStrings.photoFailed);
    } finally {
      if (mounted) setState(() => _uploading = false);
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

  Future<void> _setNotifications(bool on) async {
    setState(() => _notifyPending = on);
    try {
      await ref.read(profileActionsProvider).setNotifications(on: on);
    } on Object catch (e) {
      if (mounted) _snack(saveErrorText(e));
    } finally {
      if (mounted) setState(() => _notifyPending = null);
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
    final photo = picture?.value;
    final notify = _notifyPending ?? profile?.notificationsOn ?? true;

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
            // Sign out sits under Preferences, then room for the nav bar.
            // At least a screen tall, so the blue reaches the bottom edge.
            final height = math.max(
              743 + dy + 97 + insets.bottom / scale,
              box.maxHeight / scale,
            );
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
                      child: SizedBox(
                        width: ProfileSpec.frameWidth,
                        height: height,
                        child: Stack(
                          clipBehavior: Clip.hardEdge,
                          children: [
                            Positioned(
                              left: -7,
                              top: 193 + dy,
                              width: 412,
                              height: 699,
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
                            Positioned(
                              left: 0,
                              right: 0,
                              top: 54 + dy,
                              child: Semantics(
                                header: true,
                                child: Text(
                                  AppStrings.profileTitle,
                                  textAlign: TextAlign.center,
                                  style: HomeSpec.text(
                                    context,
                                    20,
                                    weight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 20,
                              top: 103 + dy,
                              width: 350,
                              height: 421,
                              child: _Glass(
                                radius: 24,
                                color: Color(0x14FFFFFF),
                                border: context.pick(
                                  const Color(0x91FFFFFF),
                                  const Color(0x26FFFFFF),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 24,
                              top: 151 + dy,
                              width: 341,
                              height: 364,
                              child: _UserInfoCard(
                                name: name,
                                email: email,
                                onName: () => _rename(typed),
                                onPassword: _password,
                              ),
                            ),
                            Positioned(
                              left: 41,
                              top: 247 + dy,
                              child: Text(
                                AppStrings.userInfo,
                                style: HomeSpec.text(
                                  context,
                                  16,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Positioned(
                              left: 25,
                              top: 110 + dy,
                              width: 340,
                              height: 124,
                              child: _ProfileCard(
                                name: name,
                                email: email,
                                photo: photo,
                                uploading: _uploading,
                                partner: partner,
                                onPhoto: _changePhoto,
                                onPartner: () => showPartnerSheet(context),
                              ),
                            ),
                            Positioned(
                              left: 20,
                              top: 539 + dy,
                              width: 350,
                              height: 136,
                              child: _PreferencesCard(
                                notify: notify,
                                onNotify: _notifyPending == null
                                    ? _setNotifications
                                    : null,
                                dark: context.isDark,
                                onDarkMode: _setDarkMode,
                              ),
                            ),
                            Positioned(
                              left: 20,
                              top: 695 + dy,
                              width: 350,
                              child: RaisedPillButton(
                                label: AppStrings.signOut,
                                onPressed: () => ref
                                    .read(sessionProvider.notifier)
                                    .signOut(),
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
    Widget label(double top, String text) => Positioned(
      left: 16,
      top: top,
      child: Text(
        text,
        style: HomeSpec.text(context, 10, color: ProfileSpec.label(context)),
      ),
    );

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
      child: Stack(
        children: [
          label(138, AppStrings.displayName),
          Positioned(
            left: 13,
            top: 155,
            child: _Field(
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
          ),
          label(208, AppStrings.password),
          Positioned(
            left: 13,
            top: 223,
            child: _Field(
              semantics: AppStrings.changePassword,
              onTap: onPassword,
              child: CustomPaint(
                size: Size(129, 38),
                painter: _DotsPainter(ProfileSpec.fieldText(context)),
              ),
            ),
          ),
          label(281, AppStrings.emailAddress),
          Positioned(
            left: 13,
            top: 298,
            child: _Field(
              semantics: '${AppStrings.emailAddress}: $email',
              child: Text(
                email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: HomeSpec.text(
                  context,
                  10,
                  color: ProfileSpec.fieldText(context),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A white 315 x 38 field. Tappable ones open a sheet; email is read-only.
class _Field extends StatelessWidget {
  const _Field({required this.child, required this.semantics, this.onTap});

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
        child: Container(
          width: 315,
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: context.pick(Colors.white, AppColors.darkInput),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: ProfileSpec.fieldBorder(context)),
          ),
          child: child,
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
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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
            child: Text(
              email,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: HomeSpec.text(
                context,
                10,
                color: ProfileSpec.label(context),
              ),
            ),
          ),
          if (partner == null)
            Positioned(left: 293, top: 10, child: _PlusButton(onTap: onPartner))
          else
            Positioned(
              left: 286,
              top: 11,
              child: _PartnerAvatar(member: partner!, onTap: onPartner),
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
    final image = photo;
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
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: image == null
                  ? Image.asset(
                      'assets/profile/avatar.jpg',
                      key: const ValueKey('default'),
                      fit: BoxFit.cover,
                    )
                  : Image.memory(
                      image,
                      key: ValueKey(image.hashCode),
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      errorBuilder: (_, _, _) => Image.asset(
                        'assets/profile/avatar.jpg',
                        fit: BoxFit.cover,
                      ),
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
class _PartnerAvatar extends ConsumerWidget {
  const _PartnerAvatar({required this.member, required this.onTap});

  final HouseholdMember member;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = ref.watch(avatarProvider(member.userId)).value;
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
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: HomeSpec.header(context)),
            border: Border.all(color: HomeSpec.blue, width: 2),
          ),
          child: ClipOval(
            child: photo != null
                ? Image.memory(
                    photo,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  )
                : Center(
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

/// Preferences: Notification (saved to your account) and Dark Mode.
class _PreferencesCard extends StatelessWidget {
  const _PreferencesCard({
    required this.notify,
    required this.onNotify,
    required this.dark,
    required this.onDarkMode,
  });

  final bool notify;
  final ValueChanged<bool>? onNotify;
  final bool dark;
  final ValueChanged<bool> onDarkMode;

  @override
  Widget build(BuildContext context) {
    Widget row(
      double top,
      String icon,
      String text,
      bool on,
      VoidCallback? onTap,
    ) => Positioned(
      left: 20,
      top: top,
      right: 22,
      height: 27,
      child: Semantics(
        toggled: on,
        label: text,
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 2,
                child: Image.asset(
                  icon,
                  width: 21,
                  height: 21, // The art is black.
                  color: context.isDark ? AppColors.darkText : null,
                ),
              ),
              Positioned(
                left: 38,
                top: 4,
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
              Positioned(
                left: 258,
                top: 1,
                child: Bone(solid: true, radius: 12.5, child: _Toggle(on: on)),
              ),
            ],
          ),
        ),
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: HomeSpec.card(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HomeSpec.cardBorder(context)),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 20,
            top: 20,
            child: Text(
              AppStrings.preferences,
              style: HomeSpec.text(context, 16, weight: FontWeight.w700),
            ),
          ),
          row(
            53,
            'assets/profile/bell.png',
            AppStrings.notification,
            notify,
            onNotify == null ? null : () => onNotify!(!notify),
          ),
          row(
            91,
            'assets/profile/moon.png',
            AppStrings.darkMode,
            dark,
            () => onDarkMode(!dark),
          ),
        ],
      ),
    );
  }
}

/// Figma's toggle: a 50 x 25 pill, blue with the knob right when on,
/// pale with the knob left when off.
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
      child: AnimatedAlign(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        alignment: on ? const Alignment(0.857, 0) : const Alignment(-0.786, 0),
        child: Container(
          width: 22,
          height: 22,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
