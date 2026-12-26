import 'package:athena/core/theme/athena_tokens.dart';
import 'dart:math' as math;

import 'package:athena/core/athena/athena_art.dart';
import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/theme/app_colors.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/profile/presentation/user_photo.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_image.dart';
import 'package:athena/shared/widgets/athena_sprite.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:flutter/material.dart';

/// Values measured from the chat sample (a 390 x 844 frame with a 44 px
/// status bar), with Athena in place of the orb.
abstract final class ChatSpec {
  // The app palette (AppColors), in place of the sample's violet.
  static Color ink(BuildContext c) => c.pick(AppColors.ink, AppColors.darkText);
  static Color body(BuildContext c) =>
      c.pick(const Color(0xFF3D4A63), const Color(0xFFD3DCF0));
  static Color muted(BuildContext c) =>
      c.pick(AppColors.neutral, AppColors.darkMuted);
  static Color soft(BuildContext c) =>
      c.pick(AppColors.textMuted, AppColors.darkMuted);
  static Color chip(BuildContext c) =>
      c.pick(AppColors.neutralTint, AppColors.darkTrack);
  static Color glass(BuildContext c) =>
      c.pick(const Color(0xC7FFFFFF), const Color(0x29FFFFFF));
  static Color card(BuildContext c) =>
      c.pick(const Color(0xBFFFFFFF), const Color(0xE61C2542));
  static Color blueInk(BuildContext c) => c.pick(blue, AppColors.darkAccent);

  /// Red text: deeper than the app's red, to read well on the page.
  static Color dangerInk(BuildContext c) =>
      c.pick(const Color(0xFFC4251D), AppColors.darkDanger);

  // The accent: the header gradient, light top left to brand blue.
  static const Color blueLight = AppColors.headerEnd;
  static const Color blue = AppColors.primary;
  static const LinearGradient accent = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [blueLight, blue],
  );
  static LinearGradient userBubble(BuildContext c) => LinearGradient(
    colors: c.isDark
        ? const [Color(0xFF5B86C4), AppColors.darkCtaStart]
        : const [blueLight, blue],
  );

  // Suggestion card icons: brand blue, and Savings green.
  static Color planChip(BuildContext c) =>
      c.pick(const Color(0xFFE3EBF7), const Color(0xFF2A3B66));
  static Color planIcon(BuildContext c) => blueInk(c);
  static Color saveChip(BuildContext c) =>
      c.pick(AppColors.successTint, AppColors.darkSuccessTint);
  static Color saveIcon(BuildContext c) =>
      c.pick(AppColors.success, AppColors.darkSuccess);

  /// The orb behind Athena: header blues with the Savings mint.
  static const List<Color> orb = [
    AppColors.headerEnd,
    AppColors.ctaEnd,
    Color(0xFFC1DBF4),
    Color(0xFFEFF6FC),
    AppColors.ctaStart,
    AppColors.headerEnd,
  ];

  /// Widest the content gets; wider screens centre it.
  static const double maxWidth = 390 * 1.25;

  /// Side margin of the cards and composer.
  static const double margin = 16;

  /// Top bar: 44 px circles, 14 px under the status bar, 15 px from the edge.
  static const double barTop = 14;
  static const double barSide = 15;
  static const double barButton = 44;

  static TextStyle text(
    BuildContext context,
    double size, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    double height = HomeSpec.normalHeight,
  }) => HomeSpec.text(
    context,
    size,
    weight: weight,
    color: color ?? ink(context),
    height: height,
  );

  static List<BoxShadow> lift([double a = 0.08]) => [
    BoxShadow(
      color: AppColors.navy.withValues(alpha: a),
      blurRadius: 18,
      offset: const Offset(0, 6),
    ),
  ];
}

/// The page: brand-blue tint top left, sky top right, Savings mint low
/// left, fading into the app's page colour.
class ChatBackground extends StatelessWidget {
  const ChatBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: context.isDark
              ? const [
                  Color(0xFF1A2650),
                  AppColors.darkBottom,
                  AppColors.darkDeep,
                ]
              : const [
                  Color(0xFFDCE7F6),
                  Color(0xFFEFF6FC),
                  AppColors.pageBottom,
                ],
          stops: [0, 0.32, 1],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(1, -1),
                  radius: 0.9,
                  colors: context.isDark
                      ? const [Color(0xFF24406B), Color(0x0024406B)]
                      : const [Color(0xFFCFE4F1), Color(0x00CFE4F1)],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(-1, -0.95),
                  radius: 0.8,
                  colors: context.isDark
                      ? const [Color(0xFF26356B), Color(0x0026356B)]
                      : const [Color(0xFFD9E3F6), Color(0x00D9E3F6)],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(-1.1, 0.2),
                  radius: 0.75,
                  colors: context.isDark
                      ? const [Color(0xFF173A3A), Color(0x00173A3A)]
                      : const [Color(0xFFE6F6EE), Color(0x00E6F6EE)],
                ),
              ),
            ),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

/// A frosted circle button: back, more, and the message actions.
class ChatCircleButton extends StatelessWidget {
  const ChatCircleButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    super.key,
    this.size = ChatSpec.barButton,
    this.iconSize = 20,
    this.color,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;

  /// [ChatSpec.glass(context)] and [ChatSpec.ink(context)] when null.
  final Color? color;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: PressMotion(
          enabled: onPressed != null,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onPressed,
            child: Container(
              width: size,
              height: size,
              // A smaller one still takes taps on 44.
              margin: EdgeInsets.all(math.max(0, (44 - size) / 2)),
              decoration: BoxDecoration(
                color: color ?? ChatSpec.glass(context),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: iconSize,
                color: iconColor ?? ChatSpec.ink(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Back, the title, and what the page offers on the right.
class ChatTopBar extends StatelessWidget {
  const ChatTopBar({
    required this.onBack,
    super.key,
    this.title = AppStrings.chatTitle,
    this.actions = const [],
  });

  final String title;
  final VoidCallback onBack;
  final List<Widget> actions;

  static const double _gap = 8;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: ChatSpec.barButton,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Centred between the buttons; large text shrinks to fit there.
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal:
                  ChatSpec.barSide +
                  (ChatSpec.barButton + _gap) *
                      (actions.length > 1 ? actions.length : 1),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                style: ChatSpec.text(context, 17, weight: FontWeight.w600),
              ),
            ),
          ),
          Positioned(
            left: ChatSpec.barSide,
            child: ChatCircleButton(
              icon: Icons.chevron_left_rounded,
              iconSize: 24,
              label: AppStrings.chatBack,
              onPressed: onBack,
            ),
          ),
          Positioned(
            right: ChatSpec.barSide,
            child: Row(spacing: _gap, children: actions),
          ),
        ],
      ),
    );
  }
}

/// Athena inside a slowly turning orb: she bobs and sways, and three
/// sparkles twinkle around her. With action frames added she waves once,
/// then idles ([AthenaSprite]); until then the waving art stands in.
/// Still when the user asks for reduced motion.
class ChatMascot extends StatefulWidget {
  const ChatMascot({super.key, this.size = 188, this.rest = AthenaAction.idle});

  final double size;

  /// Her mood. She waves first only when all is well.
  final AthenaAction rest;

  /// Her height as a share of the orb: small enough to leave sky above.
  static const double artShare = 0.74;

  @override
  State<ChatMascot> createState() => _ChatMascotState();
}

class _ChatMascotState extends State<ChatMascot>
    with SingleTickerProviderStateMixin {
  // One 12 s loop; the bob, sway and sparkles run at whole multiples of it
  // so the loop is seamless.
  static const _loop = Duration(seconds: 12);
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: _loop,
  );

  @override
  void initState() {
    super.initState();
    AthenaAvatars.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.loopsEnabled && !Motion.reduced(context)) {
      _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static double _wave(double t, int times, [double phase = 0]) =>
      math.sin((t * times + phase) * 2 * math.pi);

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final art = size * ChatMascot.artShare;
    return SizedBox(
      width: size,
      height: size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          // Waves hello once, then idles; still art until frames exist.
          final fine = widget.rest == AthenaAction.idle;
          final figure = AthenaSprite(
            action: fine ? AthenaAction.wave : widget.rest,
            then: fine ? AthenaAction.idle : null,
            height: art,
            fallback: AthenaImage(
              art: AthenaArt.wave,
              height: art,
              semanticLabel: AppStrings.chatTitle,
            ),
          );
          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // The orb, turning once a loop.
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: SweepGradient(
                    colors: ChatSpec.orb,
                    transform: GradientRotation(t * 2 * math.pi),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.28),
                      blurRadius: 40,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
              ),
              // A white glow in the middle so Athena reads against it.
              Container(
                width: size,
                height: size,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [Color(0xD9FFFFFF), Color(0x00FFFFFF)],
                    stops: [0.2, 0.8],
                  ),
                ),
              ),
              ClipOval(
                child: SizedBox(
                  width: size,
                  height: size,
                  child: Stack(
                    children: [
                      for (final s in _sparkles)
                        Positioned(
                          left: size * s.x - s.size / 2,
                          top: size * s.y - s.size / 2,
                          child: Opacity(
                            opacity:
                                0.35 +
                                0.65 * (0.5 + 0.5 * _wave(t, 6, s.phase)),
                            child: Transform.scale(
                              scale:
                                  0.7 +
                                  0.3 * (0.5 + 0.5 * _wave(t, 6, s.phase)),
                              child: Icon(
                                Icons.auto_awesome,
                                size: s.size,
                                color: s.color,
                              ),
                            ),
                          ),
                        ),
                      // Her torso runs off the bottom of the art, so she
                      // stands a little below the orb's edge and the curve
                      // hides the cut.
                      Positioned(
                        left: (size - art) / 2,
                        bottom: -art * 0.04,
                        child: Transform.translate(
                          offset: Offset(0, -3 * (0.5 + 0.5 * _wave(t, 4))),
                          child: Transform.rotate(
                            angle: 0.035 * _wave(t, 3),
                            alignment: Alignment.bottomCenter,
                            child: figure,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  static const _sparkles = [
    (x: 0.24, y: 0.27, size: 13.0, phase: 0.0, color: Colors.white),
    (x: 0.80, y: 0.33, size: 10.0, phase: 0.33, color: Colors.white),
    (x: 0.2, y: 0.6, size: 12.0, phase: 0.66, color: Color(0xFFFFE08A)),
  ];
}

/// A suggestion under the greeting: icon chip, arrow, title and a line.
class ChatSuggestionCard extends StatelessWidget {
  const ChatSuggestionCard({
    required this.icon,
    required this.chip,
    required this.iconColor,
    required this.title,
    required this.body,
    required this.onTap,
    super.key,
    this.whole = true,
  });

  /// Room for all the words. Without it the end is cut off.
  final bool whole;
  final IconData icon;
  final Color chip;
  final Color iconColor;
  final String title;
  final String body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: title,
      child: PressMotion(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            // Grows when the phone uses large text.
            constraints: const BoxConstraints(minHeight: 125),
            padding: const EdgeInsets.fromLTRB(13, 12, 13, 8),
            decoration: BoxDecoration(
              color: ChatSpec.card(context),
              borderRadius: BorderRadius.circular(17),
              boxShadow: ChatSpec.lift(0.05),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: chip,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 17, color: iconColor),
                    ),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.only(top: 1, right: 3),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: context.pick(
                              AppColors.border,
                              AppColors.darkBorder,
                            ),
                          ),
                        ),
                        child: Icon(
                          Icons.north_east_rounded,
                          size: 15,
                          color: ChatSpec.ink(context),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  maxLines: whole ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: ChatSpec.text(context, 14, weight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  body,
                  maxLines: whole ? 5 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: ChatSpec.text(
                    context,
                    11.5,
                    color: ChatSpec.soft(context),
                    height: 1.25,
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

/// The bottom panel: a note on Athena's state, New chat, and the input box
/// with its
/// tools and the send button.
class ChatComposer extends StatelessWidget {
  const ChatComposer({
    required this.controller,
    required this.focusNode,
    required this.note,
    required this.canSend,
    required this.onSend,
    required this.onIdea,
    required this.onAdd,
    required this.onNewChat,
    super.key,
    this.onNote,
  });

  final TextEditingController controller;
  final FocusNode focusNode;

  /// One line above the input: free and on the phone, or how to get her.
  final String note;

  /// Opens the download sheet when Athena still needs downloading.
  final VoidCallback? onNote;
  final bool canSend;
  final VoidCallback onSend;
  final VoidCallback onIdea;
  final VoidCallback onAdd;

  /// Null when there is nothing to clear.
  final VoidCallback? onNewChat;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 2, 13, 14),
      decoration: BoxDecoration(
        color: context.pick(
          const Color(0x8CFFFFFF),
          const Color(0x8C1C2542),
        ), // white 55%
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: context.pick(const Color(0x99FFFFFF), AppColors.darkBorder),
        ),
        boxShadow: ChatSpec.lift(0.06),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onNote,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      alignment: Alignment.centerLeft,
                      child: Text(
                        note,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: ChatSpec.text(
                          context,
                          12,
                          weight: onNote == null
                              ? FontWeight.w400
                              : FontWeight.w600,
                          color: onNote == null
                              ? ChatSpec.muted(context)
                              : ChatSpec.blueInk(context),
                        ),
                      ),
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  enabled: onNewChat != null,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onNewChat,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 24),
                      margin: const EdgeInsets.symmetric(vertical: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: ChatSpec.glass(context),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Text(
                          AppStrings.chatNewChat,
                          style: ChatSpec.text(
                            context,
                            12,
                            weight: FontWeight.w600,
                            color: onNewChat == null
                                ? ChatSpec.soft(context)
                                : ChatSpec.ink(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 5),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 4, 9.5, 10.5),
            decoration: BoxDecoration(
              color: context.pick(Colors.white, AppColors.darkInput),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => canSend ? onSend() : null,
                    style: ChatSpec.text(
                      context,
                      13.5,
                      color: ChatSpec.ink(context),
                    ),
                    cursorColor: ChatSpec.blueInk(context),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.only(top: 11, bottom: 6),
                      hintText: AppStrings.chatPlaceholder,
                      hintStyle: ChatSpec.text(
                        context,
                        13.5,
                        color: ChatSpec.muted(context),
                      ),
                    ),
                  ),
                ),
                // Tools 66 px under the box top, as in the sample.
                const SizedBox(height: 25.5),
                Row(
                  children: [
                    ChatCircleButton(
                      icon: Icons.auto_fix_high_outlined,
                      label: AppStrings.chatIdea,
                      size: 36,
                      iconSize: 18,
                      color: ChatSpec.chip(context),
                      onPressed: onIdea,
                    ),
                    ChatCircleButton(
                      icon: Icons.add_rounded,
                      label: AppStrings.chatAddEntry,
                      size: 36,
                      iconSize: 20,
                      color: ChatSpec.chip(context),
                      onPressed: onAdd,
                    ),
                    const Spacer(),
                    _SendButton(enabled: canSend, onPressed: onSend),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({required this.enabled, required this.onPressed});

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: AppStrings.chatSend,
      excludeSemantics: true,
      child: PressMotion(
        enabled: enabled,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? onPressed : null,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: enabled ? 1 : 0.55,
            child: Container(
              width: 41,
              height: 41,
              margin: const EdgeInsets.all(1.5),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: ChatSpec.accent,
              ),
              alignment: Alignment.center,
              child: Transform.rotate(
                angle: -math.pi / 4,
                child: const Padding(
                  padding: EdgeInsets.only(left: 3),
                  child: Icon(
                    Icons.send_outlined,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Athena's head and shoulders beside her answers, with no circle: the
/// art is zoomed to her face and fades out at the bottom. With [action]
/// she plays that action's frames (thinking while she types); with [then]
/// too, [action] plays [times] times and [then] loops after it.
class ChatAthenaAvatar extends StatelessWidget {
  const ChatAthenaAvatar({super.key, this.action, this.then, this.times = 1});

  final AthenaAction? action;
  final AthenaAction? then;
  final int times;

  static const double size = 42;

  /// How much larger than the slot the art is drawn.
  static const double zoom = 1.45;

  @override
  Widget build(BuildContext context) {
    const scene = size * zoom;
    // Her first idle frame once the action frames exist, so the still
    // avatars match the moving ones.
    final idle = AthenaAvatars.framesFor(AthenaAction.idle);
    final Widget still = idle.isEmpty
        ? const AthenaImage(art: AthenaArt.wave, height: scene)
        : Image.asset(
            idle.first,
            height: scene,
            width: scene,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          );
    // The visible area reaches [spill] past the slot at the top and right,
    // so the thinking dots and lightbulb above her head are not cut off.
    // Her face stays where it was: centred on the slot, near its top.
    const spill = 10.0;
    const left = (size - scene) / 2 * (1 + 0.05);
    const top = (size - scene) / 2 * (1 - 0.75) + spill;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: -spill,
            width: size + spill,
            height: size + spill,
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              // Fades out over the bottom of the slot, as before.
              shaderCallback: (r) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.white, Colors.white, Color(0x00FFFFFF)],
                stops: [0, (spill + size * 0.72) / (size + spill), 1],
              ).createShader(r),
              child: ClipRect(
                child: Stack(
                  children: [
                    Positioned(
                      left: left,
                      top: top,
                      width: scene,
                      height: scene,
                      child: action == null
                          ? still
                          : AthenaSprite(
                              action: action!,
                              then: then,
                              times: times,
                              height: scene,
                              fallback: still,
                            ),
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

/// The user's picture, or their initial in a blue circle.
class ChatUserAvatar extends StatelessWidget {
  const ChatUserAvatar({required this.name, this.userId, super.key});

  final String name;
  final String? userId;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty
        ? '?'
        : name.trim().characters.first.toUpperCase();
    return Container(
      width: 43,
      height: 43,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: ChatSpec.accent,
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: UserPhoto(
        userId: userId,
        fallback: Center(
          child: Text(
            initial,
            style: ChatSpec.text(
              context,
              16,
              weight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

/// One of Athena's answers: avatar, white bubble, and copy / helpful /
/// not helpful / try again under it. Bubble 232 px wide at most, from 74.
class ChatAthenaMessage extends StatelessWidget {
  const ChatAthenaMessage({
    required this.text,
    required this.feedback,
    required this.onCopy,
    required this.onRate,
    required this.onRetry,
    super.key,
    this.talking = false,
    this.rest = AthenaAction.idle,
    this.failed = false,
    this.onDetails,
  });

  final String text;
  final bool? feedback;
  final VoidCallback onCopy;
  final ValueChanged<bool?> onRate;

  /// Null for all but the last answer: asking again replaces it.
  final VoidCallback? onRetry;

  /// She couldn't answer: there is nothing to copy or rate, only the reason
  /// to look at and trying again.
  final bool failed;
  final VoidCallback? onDetails;

  /// Her newest answer: she talks for a moment, then goes to [rest].
  final bool talking;

  /// Her mood after talking.
  final AthenaAction rest;

  /// Times the talk frames play when an answer arrives.
  static const int talkTimes = 4;

  static const double column = 232;

  @override
  Widget build(BuildContext context) {
    Widget action(IconData icon, String label, VoidCallback? onTap) =>
        ChatCircleButton(
          icon: icon,
          label: label,
          size: 28,
          iconSize: 15,
          color: context.pick(const Color(0xD9FFFFFF), const Color(0xD92A3558)),
          iconColor: context.pick(AppColors.navy, AppColors.darkText),
          onPressed: onTap,
        );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const SizedBox(width: 18),
        Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: talking
              ? ChatAthenaAvatar(
                  action: AthenaAction.talk,
                  then: rest,
                  times: talkTimes,
                )
              : const ChatAthenaAvatar(),
        ),
        const SizedBox(width: 14),
        SizedBox(
          width: column,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ChatBubble(text: text),
              const SizedBox(height: 9),
              Row(
                children: [
                  if (failed) ...[
                    if (onDetails != null)
                      action(
                        Icons.info_outline_rounded,
                        AppStrings.chatDetails,
                        onDetails,
                      ),
                  ] else ...[
                    action(Icons.copy_rounded, AppStrings.chatCopy, onCopy),
                    const SizedBox(width: 8),
                    action(
                      feedback == true
                          ? Icons.thumb_up_alt_rounded
                          : Icons.thumb_up_alt_outlined,
                      AppStrings.chatLike,
                      () => onRate(feedback == true ? null : true),
                    ),
                    const SizedBox(width: 8),
                    action(
                      feedback == false
                          ? Icons.thumb_down_alt_rounded
                          : Icons.thumb_down_alt_outlined,
                      AppStrings.chatDislike,
                      () => onRate(feedback == false ? null : false),
                    ),
                  ],
                  const Spacer(),
                  if (onRetry != null)
                    action(Icons.cached_rounded, AppStrings.chatRetry, onRetry),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Athena's white bubble.
class ChatBubble extends StatelessWidget {
  const ChatBubble({super.key, this.text, this.child});

  final String? text;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      decoration: BoxDecoration(
        color: ChatSpec.card(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: ChatSpec.lift(0.04),
      ),
      child:
          child ??
          SelectableText(
            text ?? '',
            style: ChatSpec.text(
              context,
              13,
              color: ChatSpec.body(context),
              height: 18 / 13,
            ),
          ),
    );
  }
}

/// The user's blue bubble with their avatar on the right.
class ChatUserMessage extends StatelessWidget {
  const ChatUserMessage({
    required this.text,
    required this.name,
    this.userId,
    this.onRemembered,
    super.key,
  });

  final String text;

  /// Athena keeps something from this message: opens what she knows.
  final VoidCallback? onRemembered;

  /// Its first letter shows until there is a picture.
  final String name;
  final String? userId;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        const SizedBox(width: 60),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: ChatAthenaMessage.column,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                gradient: ChatSpec.userBubble(context),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(4),
                ),
              ),
              child: Text(
                text,
                style: ChatSpec.text(
                  context,
                  13,
                  color: Colors.white,
                  height: 18 / 13,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 13),
        ChatUserAvatar(name: name, userId: userId),
        const SizedBox(width: 14),
      ],
    );
    final remembered = onRemembered;
    if (remembered == null) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        row,
        // Under the bubble, ending where it ends.
        Padding(
          padding: const EdgeInsets.only(right: 70),
          child: Semantics(
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: remembered,
              child: SizedBox(
                height: 44,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.bookmark_added_outlined,
                      size: 15,
                      color: ChatSpec.blueInk(context),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      AppStrings.chatRemembersThis,
                      style: ChatSpec.text(
                        context,
                        12,
                        weight: FontWeight.w500,
                        color: ChatSpec.blueInk(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Athena typing: three dots rising in turn inside her bubble.
class ChatTyping extends StatefulWidget {
  const ChatTyping({super.key});

  @override
  State<ChatTyping> createState() => _ChatTypingState();
}

class _ChatTypingState extends State<ChatTyping>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.loopsEnabled && !Motion.reduced(context)) {
      _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppStrings.chatTyping,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const SizedBox(width: 18),
          const ChatAthenaAvatar(action: AthenaAction.think),
          const SizedBox(width: 14),
          ChatBubble(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 5),
                    Transform.translate(
                      offset: Offset(
                        0,
                        -3 *
                            math.max(
                              0,
                              math.sin((_c.value - i * 0.18) * 2 * math.pi),
                            ),
                      ),
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: ChatSpec.blueLight,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
