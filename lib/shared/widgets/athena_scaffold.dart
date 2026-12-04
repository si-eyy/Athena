import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:flutter/material.dart';

/// Page background: a vertical gradient from header blue into the page tint,
/// with an optional floating widget (the nav pill) pinned to the bottom.
class AthenaScaffold extends StatelessWidget {
  const AthenaScaffold({
    required this.body,
    super.key,
    this.floatingBottom,
    this.resizeToAvoidBottomInset = true,
  });

  final Widget body;
  final Widget? floatingBottom;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [t.pageTop, t.pageBottom],
          stops: const [0, 0.55],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        resizeToAvoidBottomInset: resizeToAvoidBottomInset,
        body: Stack(
          children: [
            Positioned.fill(child: body),
            if (floatingBottom != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: AppSpacing.md + bottomInset,
                child: Center(child: floatingBottom),
              ),
          ],
        ),
      ),
    );
  }
}
