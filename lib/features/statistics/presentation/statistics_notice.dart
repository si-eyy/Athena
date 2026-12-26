import 'dart:async';

import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/statistics/presentation/statistics_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_avatar.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// What Athena has to say about the budget. Two with the same words are the
/// same news.
@immutable
class StatsNoticeData {
  const StatsNoticeData({
    required this.status,
    required this.title,
    required this.detail,
  });

  final BudgetStatus status;
  final String title;
  final String detail;

  @override
  bool operator ==(Object other) =>
      other is StatsNoticeData &&
      other.status == status &&
      other.title == title &&
      other.detail == detail;

  @override
  int get hashCode => Object.hash(status, title, detail);
}

/// Athena's notice, fixed above the bottom bar while the page scrolls under
/// it. It pops up when [notice] changes, and leaves when [notice] is null.
/// Once read it shrinks to a small Athena, out of the way of the page; a
/// tap on her opens it again.
class StatsPinnedNotice extends StatefulWidget {
  const StatsPinnedNotice({
    required this.notice,
    required this.scale,
    required this.onClose,
    required this.onHeight,
    super.key,
  });

  final StatsNoticeData? notice;

  /// Screen pixels per Figma pixel, as for the page behind it.
  final double scale;
  final VoidCallback onClose;

  /// Its height in screen pixels, so the page can leave room to scroll its
  /// last card clear of the notice.
  final ValueChanged<double> onHeight;

  /// How long the words stay up.
  static const Duration reading = Duration(seconds: 6);

  /// The small Athena, in Figma pixels.
  static const double small = 52;

  @override
  State<StatsPinnedNotice> createState() => _StatsPinnedNoticeState();
}

class _StatsPinnedNoticeState extends State<StatsPinnedNotice> {
  Timer? _reading;
  bool _small = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _time();
  }

  @override
  void didUpdateWidget(StatsPinnedNotice old) {
    super.didUpdateWidget(old);
    if (widget.notice == old.notice) return;
    _small = false;
    _time();
  }

  @override
  void dispose() {
    _reading?.cancel();
    super.dispose();
  }

  /// Counts only while Statistics is the open tab, and never for a screen
  /// reader, which needs its own time.
  void _time() {
    _reading?.cancel();
    if (_small ||
        widget.notice == null ||
        !TickerMode.valuesOf(context).enabled ||
        MediaQuery.accessibleNavigationOf(context)) {
      return;
    }
    _reading = Timer(StatsPinnedNotice.reading, () {
      setState(() => _small = true);
    });
  }

  void _open() {
    setState(() => _small = false);
    _time();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.notice;
    final scale = widget.scale;
    final reduced = Motion.reduced(context);
    return _ReportHeight(
      onHeight: widget.onHeight,
      child: AnimatedSwitcher(
        duration: reduced ? Duration.zero : const Duration(milliseconds: 420),
        reverseDuration: reduced
            ? Duration.zero
            : const Duration(milliseconds: 160),
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.bottomCenter,
          children: [...previous, ?current],
        ),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.4),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: animation, curve: Motion.spring)),
            child: child,
          ),
        ),
        child: n == null
            ? const SizedBox.shrink()
            : SizedBox(
                key: ValueKey((n, _small)),
                width: 358 * scale,
                child: _small
                    ? Align(
                        alignment: Alignment.centerRight,
                        heightFactor: 1,
                        child: _SmallAthena(
                          notice: n,
                          size: StatsPinnedNotice.small * scale,
                          onTap: _open,
                        ),
                      )
                    : FittedBox(
                        fit: BoxFit.fitWidth,
                        child: _Notice(notice: n, onClose: widget.onClose),
                      ),
              ),
      ),
    );
  }
}

/// Athena's face in the colour of the news, waiting to be asked again.
class _SmallAthena extends StatelessWidget {
  const _SmallAthena({
    required this.notice,
    required this.size,
    required this.onTap,
  });

  final StatsNoticeData notice;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: AppStrings.readAgain(notice.title),
    excludeSemantics: true,
    onTap: onTap,
    child: PressMotion(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [cssShadow(0, 4, 12, const Color(0x401D3557))],
          ),
          child: AthenaAvatar(
            notice: AthenaNotice.forStatus(notice.status),
            size: size,
            background: HomeSpec.card(context),
            ring: StatsSpec.status(context, notice.status).$1,
          ),
        ),
      ),
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.notice, required this.onClose});

  final StatsNoticeData notice;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // Swipe down to put it away, like a phone notification. Screen
      // readers use the close button.
      excludeFromSemantics: true,
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) > 200) onClose();
      },
      child: Stack(
        children: [
          Positioned.fill(
            top: AppSizes.bannerOverhang,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.card),
                boxShadow: [cssShadow(0, 6, 18, const Color(0x401D3557))],
              ),
            ),
          ),
          Semantics(
            container: true,
            liveRegion: true,
            child: StatsStatusBanner(
              status: notice.status,
              title: notice.title,
              detail: notice.detail,
            ),
          ),
          // A 44 px target around a 24 px circle on the strip's corner.
          Positioned(
            right: 0,
            top: 2,
            child: Semantics(
              container: true,
              button: true,
              label: AppStrings.closeNotice,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onClose,
                child: SizedBox.square(
                  dimension: 44,
                  child: Center(
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: HomeSpec.card(context),
                        shape: BoxShape.circle,
                        boxShadow: [
                          cssShadow(0, 2, 6, const Color(0x331D3557)),
                        ],
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 15,
                        color: StatsSpec.navy(context),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Calls [onHeight] after layout whenever the child's height changes.
class _ReportHeight extends SingleChildRenderObjectWidget {
  const _ReportHeight({required this.onHeight, super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderReportHeight(onHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderReportHeight renderObject,
  ) => renderObject.onHeight = onHeight;
}

class _RenderReportHeight extends RenderProxyBox {
  _RenderReportHeight(this.onHeight);

  ValueChanged<double> onHeight;
  double? _last;

  @override
  void performLayout() {
    super.performLayout();
    final height = size.height;
    if (height == _last) return;
    _last = height;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (attached) onHeight(height);
    });
  }
}
