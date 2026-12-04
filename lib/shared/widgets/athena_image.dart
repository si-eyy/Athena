import 'package:athena/core/athena/athena_art.dart';
import 'package:flutter/material.dart';

/// Athena's pixel art. Uses FilterQuality.none so the pixels stay crisp.
/// Decorative by default: pass [semanticLabel] to announce it.
class AthenaImage extends StatelessWidget {
  const AthenaImage({
    required this.art,
    super.key,
    this.width,
    this.height,
    this.semanticLabel,
    this.filterQuality = FilterQuality.none,
  });

  final AthenaArt art;
  final double? width;
  final double? height;
  final String? semanticLabel;
  final FilterQuality filterQuality;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      art.assetPath,
      width: width,
      height: height,
      fit: BoxFit.contain,
      filterQuality: filterQuality,
      semanticLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
      errorBuilder: (context, error, stackTrace) =>
          SizedBox(width: width, height: height),
    );
  }
}
