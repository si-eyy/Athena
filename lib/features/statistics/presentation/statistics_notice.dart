import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/statistics/presentation/statistics_parts.dart';
import 'package:athena/l10n/app_strings.dart';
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
class StatsPinnedNotice extends StatelessWidget {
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

  @override
  Widget build(BuildContext context) {
    final n = notice;
    final reduced = Motion.reduced(context);
    return _ReportHeight(
      onHeight: onHeight,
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
                key: ValueKey(n),
                width: 358 * scale,
                child: FittedBox(
                  fit: BoxFit.fitWidth,
                  child: _Notice(notice: n, onClose: onClose),
                ),
              ),
      ),
    );
  }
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
