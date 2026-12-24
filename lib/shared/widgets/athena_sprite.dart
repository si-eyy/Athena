import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:flutter/material.dart';

/// Plays one of Athena's actions frame by frame. With [then] the action
/// plays [times] times and hands over to [then], which loops; otherwise it
/// loops. An action without frames is skipped, and with no frames at all
/// [fallback] shows. Holds the first frame under reduced motion.
class AthenaSprite extends StatefulWidget {
  const AthenaSprite({
    required this.action,
    required this.fallback,
    super.key,
    this.then,
    this.times = 1,
    this.height,
    this.fps,
  });

  final AthenaAction action;
  final AthenaAction? then;
  final int times;
  final Widget fallback;
  final double? height;

  /// Overrides the action's own speed ([AthenaAction.fps]).
  final int? fps;

  @override
  State<AthenaSprite> createState() => _AthenaSpriteState();
}

class _AthenaSpriteState extends State<AthenaSprite>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late AthenaAction _playing = widget.action;
  var _rounds = 1;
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
    final once = next == widget.action && widget.then != null;
    setState(() {
      _playing = next;
      _rounds = once ? widget.times.clamp(1, 99) : 1;
    });
    // Decode every frame up front so none flickers on first show.
    for (final f in _frames) {
      precacheImage(AssetImage(f), context);
    }
    final n = _frames.length;
    _c.stop();
    if (n == 0 || !_moving) return;
    final fps = widget.fps ?? next.fps;
    _c.duration = Duration(milliseconds: (1000 * n * _rounds / fps).round());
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
    final n = frames.length;
    final i = (_c.value * n * _rounds).floor().clamp(0, n * _rounds - 1) % n;
    final h = widget.height;
    return Image.asset(
      frames[i],
      height: h,
      width: h,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      // Frames are drawn well below their size (the chat avatar is 61 px):
      // smooth shrinking keeps her outlines even instead of jagged.
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
  }
}
