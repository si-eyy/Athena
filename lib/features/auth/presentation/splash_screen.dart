import 'dart:async';
import 'dart:math' as math;

import 'package:athena/core/router/session.dart';
import 'package:athena/features/transactions/application/money_controller.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:athena/shared/widgets/top_bar_tint.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The opening: Athena pops up, the ribbon writes the A, and she leans on
/// it. Then the router sends the user on by session state.
///
/// The art is the opening video with its background cut out, so the page's
/// own glow fills any screen without a visible square. In the video Athena
/// is cut off by the bottom edge at first: that part sits on the bottom of
/// the screen, and the logo in the middle.
///
/// A tap moves on early. With "reduce motion" on, only the last picture
/// shows, for a moment. The page is light in dark mode too: the art has a
/// black "BT", and the theme is not known until the profile has loaded.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  static const String art = 'assets/brand/opening.webp';
  static const String still = 'assets/brand/opening_still.webp';

  /// The frame of [art] where Athena has left and the ribbon starts.
  static const int logoFrame = 28;
  static const int lastFrame = 137;

  /// The finished logo stays this long. With the 4.7 seconds before it, the
  /// opening takes 5. (Its frames are saved as 28 ms, so that each one is
  /// ready for every second refresh of a 60 Hz screen: 30 a second.)
  static const Duration endHold = Duration(milliseconds: 270);

  /// The art's part of the screen's short side, and its largest size. The
  /// logo and Athena fill about three quarters of the art.
  static const double artShare = 0.56;
  static const double artLimit = 340;

  /// The app opens anyway when the art has not appeared by then...
  static const Duration startLimit = Duration(seconds: 2);

  /// ...or when a slow phone needs much longer than its 5 seconds.
  static const Duration playLimit = Duration(milliseconds: 6500);
  static const Duration stillTime = Duration(milliseconds: 1500);

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  late final ImageStreamListener _listener = ImageStreamListener(
    _onFrame,
    onError: (_, _) => _finish(),
  );
  ImageStream? _stream;
  ImageInfo? _image;
  int _frame = -1;
  bool _still = false;
  Timer? _limit;
  Timer? _slow;
  bool _finished = false;
  bool _waiting = false;

  @override
  void initState() {
    super.initState();
    // Use the time: a returning user's figures are often ready by the time
    // Home opens.
    ref.listenManual(moneyProvider, (_, _) {});
    _limit = Timer(SplashScreen.startLimit, _finish);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_stream != null) return;
    _still = Motion.reduced(context);
    _stream = AssetImage(
      _still ? SplashScreen.still : SplashScreen.art,
    ).resolve(createLocalImageConfiguration(context))..addListener(_listener);
  }

  void _onFrame(ImageInfo info, bool _) {
    setState(() {
      _image?.dispose();
      _image = info;
      _frame++;
    });
    if (_frame == 0 && !_finished) {
      _limit?.cancel();
      _limit = Timer(
        _still ? SplashScreen.stillTime : SplashScreen.playLimit,
        _finish,
      );
    }
    if (!_still && _frame == SplashScreen.lastFrame && !_finished) {
      _limit?.cancel();
      _limit = Timer(SplashScreen.endHold, _finish);
    }
  }

  void _finish() {
    if (!mounted || _finished) return;
    _finished = true;
    _limit?.cancel();
    // Only a slow connection keeps the splash up from here: say so.
    _slow = Timer(const Duration(milliseconds: 800), () {
      setState(() => _waiting = true);
    });
    ref.read(sessionProvider.notifier).finishLaunch();
  }

  @override
  void dispose() {
    _limit?.cancel();
    _slow?.cancel();
    _stream?.removeListener(_listener);
    _image?.dispose();
    // Kept in the image cache, it would be stuck on its last frame the next
    // time.
    unawaited(const AssetImage(SplashScreen.art).evict());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TopBarTint.onLight,
      child: Scaffold(
        // The phone's own launch screen is white; the glow comes up from it.
        backgroundColor: Colors.white,
        body: Semantics(
          image: true,
          label: AppStrings.appLogo,
          onTapHint: AppStrings.skipOpening,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _finish,
            child: LayoutBuilder(
              builder: (context, box) {
                final short = math.min(box.maxWidth, box.maxHeight);
                final side = math.min(
                  short * SplashScreen.artShare,
                  SplashScreen.artLimit,
                );
                final hello = !_still && _frame < SplashScreen.logoFrame;
                return Stack(
                  children: [
                    Positioned.fill(child: _Glow(side: math.min(short, 600))),
                    Positioned(
                      left: (box.maxWidth - side) / 2,
                      top: (box.maxHeight - side) / (hello ? 1 : 2),
                      width: side,
                      height: side,
                      child: RawImage(
                        image: _image?.image,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                    if (_waiting)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: MediaQuery.paddingOf(context).bottom + 48,
                        child: Center(
                          child: SizedBox.square(
                            dimension: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: const Color(0xFF0B53DE),
                              semanticsLabel: AppStrings.loading,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The video's soft light, carried on to the edges of the screen. Distances
/// are in halves of [side], the size the video would have on this screen.
class _Glow extends StatelessWidget {
  const _Glow({required this.side});

  final double side;

  static const double _reach = 2.4;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 300),
      builder: (context, v, child) => Opacity(opacity: v, child: child),
      child: LayoutBuilder(
        builder: (context, box) => DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              radius: _reach * side / 2 / box.biggest.shortestSide,
              colors: const [
                Color(0xFFF6FCFD),
                Color(0xFFF2F9FC),
                Color(0xFFEBF5FB),
                Color(0xFFE4F0FC),
                Color(0xFFD7E9FA),
                Color(0xFFCDE2F9),
              ],
              stops: const [
                0,
                0.4 / _reach,
                0.7 / _reach,
                1 / _reach,
                1.4 / _reach,
                1,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
