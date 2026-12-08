import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:flutter/material.dart';

/// Plays one of Athena's actions frame by frame. With [then] the action
/// plays once and hands over to [then], which loops; otherwise it loops.
/// An action without frames is skipped, and with no frames at all
/// [fallback] shows. Holds the first frame under reduced motion.
class AthenaSprite extends StatefulWidget {
  const AthenaSprite({
    required this.action,
    required this.fallback,
    super.key,
    this.then,
    this.height,
    this.fps = 8,
  });

  final AthenaAction action;
  final AthenaAction? then;
  final Widget fallback;
  final double? height;
  final int fps;

  @override
  State<AthenaSprite> createState() => _AthenaSpriteState();
}

class _AthenaSpriteState extends State<AthenaSprite>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late AthenaAction _playing = widget.action;
  var _ready = false;

  bool get _moving => Motion.loopsEnabled && !Motion.reduced(context);

  List<String> get _frames => AthenaAvatars.framesFor(_playing);

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this)
      ..addListener(() => setState(() {}))
      ..addStatusListener(_onStatus);
    AthenaAvatars.load().then((_) {
      if (!mounted) return;
      _ready = true;
      _start(widget.action);
    });
  }

  @override
  void didUpdateWidget(AthenaSprite old) {
    super.didUpdateWidget(old);
    if (old.action != widget.action && _ready) _start(widget.action);
  }

  void _start(AthenaAction action) {
    var next = action;
    if (AthenaAvatars.framesFor(next).isEmpty && widget.then != null) {
      next = widget.then!;
    }
    setState(() => _playing = next);
    // Decode every frame up front so none flickers on first show.
    for (final f in _frames) {
      precacheImage(AssetImage(f), context);
    }
    final n = _frames.length;
    _c.stop();
    if (n == 0 || !_moving) return;
    _c.duration = Duration(milliseconds: (1000 * n / widget.fps).round());
    final once = next == widget.action && widget.then != null;
    if (once) {
      _c.forward(from: 0);
    } else {
      _c.repeat();
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && widget.then != null) {
      _start(widget.then!);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final frames = _frames;
    if (frames.isEmpty) return widget.fallback;
    final i = (_c.value * frames.length).floor().clamp(0, frames.length - 1);
    final h = widget.height;
    return Image.asset(
      frames[i],
      height: h,
      width: h,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      filterQuality: FilterQuality.none, // pixel art stays crisp
      excludeFromSemantics: true,
    );
  }
}
