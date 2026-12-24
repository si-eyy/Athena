import 'package:athena/core/theme/athena_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The coloured header a [TopBarTint] continues behind the clock.
class TopBarHeader {
  const TopBarHeader({
    required this.left,
    required this.width,
    required this.bottom,
    required this.colors,
  });

  /// The header's place on the screen before any scrolling, in screen
  /// pixels, so the strip lines up with it exactly.
  final double left;
  final double width;
  final double bottom;

  /// Left to right, the same colours as the header.
  final List<Color> colors;
}

/// Colours the strip behind the phone's clock and battery to match what is
/// under it, as iPhone apps do: the [header]'s colours at first, then the
/// [page] colour once the header has scrolled away. The clock turns white or
/// dark to stay readable.
///
/// Wrap it around a screen's scroll view. Where there is no status bar the
/// strip has no height.
class TopBarTint extends StatefulWidget {
  const TopBarTint({
    required this.page,
    required this.child,
    super.key,
    this.header,
  });

  /// Page colour at the top of the screen.
  final Color page;

  /// Null when the page colour itself reaches the top.
  final TopBarHeader? header;
  final Widget child;

  /// White clock and battery, for blue headers.
  static const SystemUiOverlayStyle onHeader = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light, // Android
    statusBarBrightness: Brightness.dark, // iOS: the bar behind is dark
  );

  /// Dark clock and battery, for light pages.
  static const SystemUiOverlayStyle onLight = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
  );

  /// Dark clock and battery on light pages, white ones in dark mode.
  static SystemUiOverlayStyle onPage(BuildContext context) =>
      context.isDark ? onHeader : onLight;

  @override
  State<TopBarTint> createState() => _TopBarTintState();
}

class _TopBarTintState extends State<TopBarTint> {
  double _offset = 0;

  bool _headerGone(double offset, double inset) {
    final header = widget.header;
    return header == null || offset >= header.bottom - inset;
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final inset = MediaQuery.paddingOf(context).top;
    final before = _headerGone(_offset, inset);
    _offset = n.metrics.pixels;
    if (_headerGone(_offset, inset) != before) setState(() {});
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).top;
    final gone = _headerGone(_offset, inset);
    final header = widget.header;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: gone ? TopBarTint.onPage(context) : TopBarTint.onHeader,
      child: Stack(
        children: [
          Positioned.fill(
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: widget.child,
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: inset,
            child: IgnorePointer(
              child: ColoredBox(
                color: widget.page,
                child: header == null
                    ? null
                    : AnimatedOpacity(
                        opacity: gone ? 0 : 1,
                        duration: const Duration(milliseconds: 200),
                        child: Stack(
                          children: [
                            Positioned(
                              left: header.left,
                              width: header.width,
                              top: 0,
                              bottom: 0,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: header.colors,
                                  ),
                                ),
                              ),
                            ),
                          ],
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
