import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/core/theme/app_colors.dart';
import 'package:athena/core/supabase/fresh_session.dart';
import 'package:athena/core/engine/money.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/onboarding/presentation/onboarding_parts.dart';
import 'package:athena/features/tour/application/tour_controller.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/figma_canvas.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const String _artDir = 'assets/onboarding';

/// One "Tap to next" page of the tour (Figma frames 1-5).
class _Tour {
  const _Tour({
    required this.art,
    required this.box,
    required this.rule,
    required this.textCenter,
    required this.textY,
    required this.textWidth,
    required this.text,
    required this.tapCenter,
    this.artAlignment = Alignment.center,
  });

  final String art;
  final Rect box;
  final Offset rule;
  final double textCenter;
  final double textY;
  final double textWidth;
  final String text;
  final double tapCenter;
  final Alignment artAlignment;
}

/// Positions copied from Figma frames "1" to "5".
const List<_Tour> _tour = [
  _Tour(
    art: '$_artDir/bt_budget.png',
    box: Rect.fromLTWH(74, 245, 246, 246),
    rule: Offset(122, 512),
    textCenter: 199,
    textY: 567,
    textWidth: 272,
    text: AppStrings.tourBudget,
    tapCenter: 197,
  ),
  _Tour(
    art: '$_artDir/bt_report.png',
    box: Rect.fromLTWH(67, 237, 240, 253),
    rule: Offset(117, 513),
    textCenter: 192,
    textY: 568,
    textWidth: 272,
    text: AppStrings.tourReports,
    tapCenter: 195,
  ),
  _Tour(
    art: '$_artDir/bt_add.png',
    box: Rect.fromLTWH(69, 238, 252, 252),
    rule: Offset(120, 505),
    textCenter: 195,
    textY: 568,
    textWidth: 272,
    text: AppStrings.tourAdd,
    tapCenter: 195,
  ),
  _Tour(
    art: '$_artDir/bt_stats.png',
    box: Rect.fromLTWH(68, 236, 254, 254),
    rule: Offset(120, 504),
    textCenter: 198.5,
    textY: 569,
    textWidth: 267,
    text: AppStrings.tourStats,
    tapCenter: 195,
  ),
  _Tour(
    art: '$_artDir/bt_alert.png',
    box: Rect.fromLTWH(69, 238, 252, 246),
    artAlignment: Alignment.topCenter,
    rule: Offset(120, 503),
    textCenter: 194.5,
    textY: 569,
    textWidth: 267,
    text: AppStrings.tourAlert,
    tapCenter: 195,
  ),
];

const int _nameStep = 6;
const int _lastStep = 7;

/// The onboarding from Figma: "Starting Point", the five-page tour, the
/// name page and the currency page. Every element sits at its Figma
/// position on a 390 x 844 frame (see [FigmaCanvas]).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _name = TextEditingController();
  int _step = 0;
  String? _currency;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _go(int step) {
    FocusScope.of(context).unfocus();
    setState(() {
      _step = step.clamp(0, _lastStep);
      _error = null;
    });
  }

  Future<void> _finish() async {
    final name = _name.text.trim();
    final currency = _currency;
    if (name.isEmpty || currency == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    // Read now: this page is gone once onboarding is done.
    final tour = ref.read(tourProvider.notifier);
    try {
      await ref
          .read(sessionProvider.notifier)
          .completeOnboarding(name: name, currencyCode: currency);
      // Athena shows the new user around, this once.
      tour.start();
    } on Object catch (e) {
      if (mounted) setState(() => _error = saveErrorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    return Scaffold(
      backgroundColor: OnbSpec.page(context),
      // The page scrolls up for the keyboard instead of squeezing the frame.
      resizeToAvoidBottomInset: false,
      body: PopScope(
        canPop: _step == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _go(_step == _lastStep ? _nameStep : _step - 1);
        },
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: SizedBox(
              width: box.maxWidth,
              height: box.maxHeight,
              child: FigmaCanvas(
                children: [
                  Positioned.fill(
                    child: AnimatedSwitcher(
                      duration: reduced
                          ? Duration.zero
                          : const Duration(milliseconds: 260),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      child: KeyedSubtree(
                        key: ValueKey(_step),
                        child: _isTour(_step)
                            // Anywhere on a tour page moves on, as "Tap to
                            // next" says.
                            ? GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _go(_step + 1),
                                child: SizedBox.expand(
                                  child: Stack(children: _page(_step)),
                                ),
                              )
                            : SizedBox.expand(
                                child: Stack(children: _page(_step)),
                              ),
                      ),
                    ),
                  ),
                  // The bar stays put across pages so its fill can animate.
                  ...onbProgress(
                    filled: _step + 1,
                    offset: _step == 0 ? const Offset(3, 1) : Offset.zero,
                  ),
                  Positioned(
                    left: 61,
                    top: 146,
                    width: 270,
                    height: 11,
                    child: Semantics(
                      label: AppStrings.stepOf(_step + 1, _lastStep + 1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _page(int step) {
    if (step == 0) return _start();
    if (step == _nameStep) return _namePage();
    if (step == _lastStep) return _currencyPage();
    return _tourPage(_tour[step - 1]);
  }

  /// Art pops in with a little spring, then floats.
  Widget _art(String asset, Rect box, {Alignment align = Alignment.center}) =>
      onbArt(
        asset,
        x: box.left,
        y: box.top,
        w: box.width,
        h: box.height,
        alignment: align,
      ).withChild(
        (image) => EntranceMotion(
          fromScale: 0.88,
          offsetY: 18,
          curve: Motion.spring,
          child: FloatMotion.float(child: image),
        ),
      );

  Widget _text(
    String text, {
    required double centerX,
    required double y,
    required double w,
    required TextStyle style,
    Duration delay = const Duration(milliseconds: 260),
  }) => figmaCenteredText(
    centerX: centerX,
    y: y,
    w: w,
    child: EntranceMotion(
      delay: delay,
      child: Text(text, textAlign: TextAlign.center, style: style),
    ),
  );

  Widget _rule(Offset at) =>
      onbRule(at.dx, at.dy).withChild((line) => DrawLineMotion(child: line));

  List<Widget> _start() => [
    figmaBox(
      x: 49,
      y: 93,
      w: 54,
      h: 54,
      child: EntranceMotion(
        child: FloatMotion.float(
          amplitude: 2,
          child: Image.asset(
            '$_artDir/bt_sing.png',
            excludeFromSemantics: true,
          ),
        ),
      ),
    ),
    _text(
      AppStrings.athenaIntro,
      centerX: 197.5,
      y: 258,
      w: 267,
      style: OnbSpec.text(context, 20, 22, color: OnbSpec.intro(context)),
      delay: const Duration(milliseconds: 80),
    ),
    _art('$_artDir/bt_wave.png', const Rect.fromLTWH(17, 413, 268, 268)),
    figmaBox(
      x: 43,
      y: 674,
      w: 310,
      h: 48,
      child: EntranceMotion(
        delay: const Duration(milliseconds: 320),
        child: OnbGradientButton(
          label: AppStrings.letsGetStarted,
          width: 310,
          height: 48,
          angle: 74.19846470908169,
          labelStyle: OnbSpec.text(
            context,
            20,
            22,
            weight: FontWeight.w600,
            color: Colors.white,
          ),
          onPressed: () => _go(1),
        ),
      ),
    ),
    figmaBox(
      x: 43,
      y: 739.5,
      w: 310,
      h: 44,
      child: EntranceMotion(
        delay: const Duration(milliseconds: 400),
        child: OnbOutlineButton(
          label: AppStrings.skipTour,
          onPressed: () => _go(_nameStep),
        ),
      ),
    ),
  ];

  static bool _isTour(int step) => step >= 1 && step <= _tour.length;

  List<Widget> _tourPage(_Tour page) => [
    _art(page.art, page.box, align: page.artAlignment),
    _rule(page.rule),
    _text(
      page.text,
      centerX: page.textCenter,
      y: page.textY,
      w: page.textWidth,
      style: OnbSpec.body(context),
    ),
    figmaCenteredText(
      centerX: page.tapCenter,
      y: 716,
      w: 236,
      child: EntranceMotion(
        delay: const Duration(milliseconds: 520),
        child: FloatMotion.pulse(
          child: Semantics(
            button: true,
            child: GestureDetector(
              onTap: () => _go(_step + 1),
              child: Text(
                AppStrings.tapToNext,
                textAlign: TextAlign.center,
                style: OnbSpec.body(context),
              ),
            ),
          ),
        ),
      ),
    ),
  ];

  List<Widget> _namePage() => [
    _art('$_artDir/bt_name.png', const Rect.fromLTWH(78, 244, 240, 240)),
    _rule(const Offset(112, 502)),
    _text(
      AppStrings.whatToCallYou,
      centerX: 186.5,
      y: 568,
      w: 267,
      style: OnbSpec.body(context),
    ),
    figmaBox(
      x: 45,
      y: 607,
      w: 300,
      h: 32,
      child: EntranceMotion(
        delay: const Duration(milliseconds: 340),
        child: OnbNameField(
          controller: _name,
          onSubmitted: (_) {
            if (_name.text.trim().isNotEmpty) _go(_lastStep);
          },
        ),
      ),
    ),
    figmaBox(
      x: 103,
      y: 675.5,
      w: 182,
      h: OnbTapArea.size, // the button is 35
      child: EntranceMotion(
        delay: const Duration(milliseconds: 420),
        child: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _name,
          builder: (context, value, _) => OnbGradientButton(
            label: AppStrings.next,
            width: 182,
            height: 35,
            angle: 77.16368890042156,
            labelStyle: _smallButtonLabel,
            onPressed: value.text.trim().isEmpty ? null : () => _go(_lastStep),
          ),
        ),
      ),
    ),
  ];

  List<Widget> _currencyPage() => [
    figmaBox(
      x: 294,
      y: 106,
      w: 40,
      h: 40,
      child: EntranceMotion(
        fromScale: 0.6,
        curve: Motion.spring,
        child: FloatMotion.hop(
          child: Image.asset(
            '$_artDir/bt_jump.png',
            excludeFromSemantics: true,
          ),
        ),
      ),
    ),
    _text(
      AppStrings.welcomeName(_name.text.trim()),
      centerX: 194.5,
      y: 208,
      // Wider than Figma's 267 box so longer names stay on one line.
      w: 340,
      style: OnbSpec.text(context, 16, 15, weight: FontWeight.w800),
      delay: const Duration(milliseconds: 60),
    ),
    _art('$_artDir/bt_savings.png', const Rect.fromLTWH(83, 263, 224, 224)),
    _rule(const Offset(113, 501)),
    _text(
      AppStrings.spendWithPurpose,
      centerX: 194.5,
      y: 569,
      w: 267,
      style: OnbSpec.text(context, 13, 15, style: FontStyle.italic),
    ),
    figmaBox(
      x: 45,
      y: 597,
      w: 300,
      h: OnbTapArea.size, // the box is 28
      child: EntranceMotion(
        delay: const Duration(milliseconds: 340),
        child: OnbCurrencyField(
          codes: kCurrencies.keys.toList(),
          selected: _currency,
          onSelected: (c) => setState(() => _currency = c),
        ),
      ),
    ),
    figmaBox(
      x: 104,
      y: 672.5,
      w: 182,
      h: OnbTapArea.size, // the button is 35
      child: EntranceMotion(
        delay: const Duration(milliseconds: 420),
        child: OnbGradientButton(
          label: AppStrings.startBudgeting,
          width: 182,
          height: 35,
          angle: 77.16368890042156,
          labelStyle: _smallButtonLabel,
          busy: _busy,
          onPressed: _currency == null ? null : _finish,
        ),
      ),
    ),
    if (_error != null)
      figmaCenteredText(
        centerX: 195,
        y: 724,
        w: 300,
        child: Semantics(
          liveRegion: true,
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: OnbSpec.text(
              context,
              12,
              15,
              color: context.pick(
                const Color(0xFFB42318),
                AppColors.darkDanger,
              ),
            ),
          ),
        ),
      ),
  ];

  TextStyle get _smallButtonLabel => OnbSpec.text(
    context,
    14,
    22,
    weight: FontWeight.w600,
    color: Colors.white,
  );
}

extension on Positioned {
  /// The same box with its child wrapped.
  Positioned withChild(Widget Function(Widget child) wrap) => Positioned(
    left: left,
    top: top,
    width: width,
    height: height,
    child: wrap(child),
  );
}
