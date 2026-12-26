import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:athena/shared/widgets/segmented_tabs.dart';
import 'package:flutter/material.dart';

/// The Partner sheet's code box in small, with a made-up code.
class InviteDemo extends StatelessWidget {
  const InviteDemo({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
    decoration: BoxDecoration(
      gradient: LinearGradient(colors: HomeSpec.header(context)),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppStrings.tourExampleCode,
          style: HomeSpec.text(
            context,
            11,
            weight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 5),
        Container(
          constraints: const BoxConstraints(minHeight: 32),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: HomeSpec.card(context).withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'HDCBEUY7',
                    style: HomeSpec.text(
                      context,
                      14,
                      weight: FontWeight.w600,
                    ).copyWith(letterSpacing: 2),
                  ),
                ),
              ),
              Icon(
                Icons.copy_rounded,
                size: 14,
                color: HomeSpec.muted(context),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// The My spending / Our spending switch, going back and forth by itself.
class SharingDemo extends StatefulWidget {
  const SharingDemo({super.key});

  @override
  State<SharingDemo> createState() => _SharingDemoState();
}

class _SharingDemoState extends State<SharingDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final run = Motion.loopsEnabled && !Motion.reduced(context);
    if (run && !_c.isAnimating) {
      _c.repeat();
    } else if (!run) {
      _c.value = 0.75; // Our spending
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) {
      final ours = _c.value >= 0.5;
      return Column(
        children: [
          IgnorePointer(
            child: SegmentedTabs(
              labels: const [AppStrings.mySpending, AppStrings.ourSpending],
              selectedIndex: ours ? 1 : 0,
              onChanged: (_) {},
            ),
          ),
          const SizedBox(height: 5),
          Text(
            ours ? AppStrings.tourOurs : AppStrings.tourMine,
            textAlign: TextAlign.center,
            style: HomeSpec.text(
              context,
              11.5,
              weight: FontWeight.w600,
              color: HomeSpec.link(context),
            ),
          ),
        ],
      );
    },
  );
}
