import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Lays children out at their Figma coordinates on a 390 x 844 frame, then
/// scales the whole frame evenly to fit the screen. On a 390 x 844 phone
/// every child lands on its exact Figma position; on other phones the design
/// keeps its proportions instead of drifting apart.
///
/// Children are [Positioned] widgets using Figma's x / y / width / height.
class FigmaCanvas extends StatelessWidget {
  const FigmaCanvas({
    required this.children,
    super.key,
    this.frameWidth = kFigmaFrameWidth,
    this.frameHeight = kFigmaFrameHeight,
    this.maxScale = 1.25,
  });

  final List<Widget> children;
  final double frameWidth;
  final double frameHeight;

  /// Keeps the design from blowing up on tablets and desktop windows.
  final double maxScale;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final scale = math.min(
          math.min(box.maxWidth / frameWidth, box.maxHeight / frameHeight),
          maxScale,
        );
        return Center(
          child: SizedBox(
            width: frameWidth * scale,
            height: frameHeight * scale,
            child: FittedBox(
              child: SizedBox(
                width: frameWidth,
                height: frameHeight,
                child: Stack(clipBehavior: Clip.none, children: children),
              ),
            ),
          ),
        );
      },
    );
  }
}

const double kFigmaFrameWidth = 390;
const double kFigmaFrameHeight = 844;

/// A box at Figma's x, y, width and height.
Positioned figmaBox({
  required double x,
  required double y,
  required double w,
  required double h,
  required Widget child,
}) => Positioned(left: x, top: y, width: w, height: h, child: child);

/// Figma text boxes set with a center x ("-translate-x-1/2 left-[cx]").
Positioned figmaCenteredText({
  required double centerX,
  required double y,
  required double w,
  required Widget child,
}) => Positioned(left: centerX - w / 2, top: y, width: w, child: child);

/// The gradient a CSS `linear-gradient(<deg>, ...)` draws on a box of
/// [size]. Flutter's LinearGradient runs corner to corner of the alignment
/// box, so the CSS gradient line is worked out here.
LinearGradient cssLinearGradient({
  required double degrees,
  required Size size,
  required List<Color> colors,
  required List<double> stops,
}) {
  final rad = degrees * math.pi / 180;
  final dx = math.sin(rad);
  final dy = -math.cos(rad);
  final length = (size.width * dx).abs() + (size.height * dy).abs();
  final half = length / 2;
  Alignment at(double sign) => Alignment(
    sign * dx * half / (size.width / 2),
    sign * dy * half / (size.height / 2),
  );
  return LinearGradient(
    begin: at(-1),
    end: at(1),
    colors: colors,
    stops: stops,
  );
}
