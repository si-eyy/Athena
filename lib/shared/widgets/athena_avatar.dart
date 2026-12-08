import 'package:athena/core/athena/athena_avatar.dart';
import 'package:flutter/material.dart';

/// Rebuilds once the list of bundled avatar files is known. It is normally
/// read in main(); this covers tests and previews.
mixin _AvatarFiles<W extends StatefulWidget> on State<W> {
  @override
  void initState() {
    super.initState();
    AthenaAvatars.load().then((_) {
      if (mounted) setState(() {});
    });
  }
}

/// Athena's full figure for a notification: the notice's own file when it
/// is bundled, otherwise its stand-in scene art. Shown standing in the
/// notice banner.
class AthenaNoticeImage extends StatefulWidget {
  const AthenaNoticeImage({required this.notice, super.key, this.height});

  final AthenaNotice notice;
  final double? height;

  @override
  State<AthenaNoticeImage> createState() => _AthenaNoticeImageState();
}

class _AthenaNoticeImageState extends State<AthenaNoticeImage>
    with _AvatarFiles {
  @override
  Widget build(BuildContext context) {
    final h = widget.height;
    return Image.asset(
      AthenaAvatars.pathFor(widget.notice),
      height: h,
      width: h,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.none, // pixel art stays crisp
      excludeFromSemantics: true,
      errorBuilder: (context, error, stackTrace) =>
          SizedBox(width: h, height: h),
    );
  }
}

/// Athena's face in a small circle, for places with no room for her
/// figure, such as the error line above a sheet's keypad.
class AthenaAvatar extends StatefulWidget {
  const AthenaAvatar({
    required this.notice,
    super.key,
    this.size = 36,
    this.background = Colors.white,
    this.ring,
  });

  final AthenaNotice notice;
  final double size;
  final Color background;

  /// Optional 1.5 px outline, usually the notice's status colour.
  final Color? ring;

  /// How much larger than the circle the scene art is drawn, so her face
  /// fills it.
  static const double sceneZoom = 1.9;

  @override
  State<AthenaAvatar> createState() => _AthenaAvatarState();
}

class _AthenaAvatarState extends State<AthenaAvatar> with _AvatarFiles {
  @override
  Widget build(BuildContext context) {
    final notice = widget.notice;
    final size = widget.size;
    final scene = size * AthenaAvatar.sceneZoom;
    final own = AthenaAvatars.has(notice);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: widget.background,
        shape: BoxShape.circle,
        border: widget.ring == null
            ? null
            : Border.all(color: widget.ring!, width: 1.5),
      ),
      child: ClipOval(
        child: OverflowBox(
          minWidth: scene,
          maxWidth: scene,
          minHeight: scene,
          maxHeight: scene,
          // Her face: measured on the stand-in art, centred-high on her own.
          alignment: own
              ? const Alignment(0, -0.5)
              : Alignment(notice.faceX, notice.faceY),
          child: Image.asset(
            AthenaAvatars.pathFor(notice),
            width: scene,
            height: scene,
            filterQuality: FilterQuality.none,
            excludeFromSemantics: true,
            errorBuilder: (context, error, stackTrace) => const SizedBox(),
          ),
        ),
      ),
    );
  }
}
