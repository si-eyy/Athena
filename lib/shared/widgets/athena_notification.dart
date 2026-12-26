import 'dart:math' as math;

import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/theme/app_radius.dart';
import 'package:athena/core/theme/app_sizes.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';

/// The one look for every notification: [banner] with a soft shadow and,
/// with [onClose], a close button on its corner. Statistics' budget news,
/// the short messages of `showAthenaSnack` and "Your budget didn't load" all
/// use it, so they share one size, one set of margins and one place above
/// the bottom bar.
class AthenaNotification extends StatelessWidget {
  const AthenaNotification({required this.banner, super.key, this.onClose});

  /// An `AthenaBanner`, laid out [width] wide.
  final Widget banner;
  final VoidCallback? onClose;

  /// As wide as the cards on a 390 px screen: 16 px from both edges.
  static const double width = 358;

  /// From the bottom of the safe area to the notification: 10 px over the
  /// bottom bar.
  static const double aboveNav = 78;

  /// Its width on this phone, sized with the screen like the pages are.
  static double widthOn(double screen) => width * math.min(screen / 390, 1.25);

  /// The strip's colour for a [notice].
  static Color colorOf(BuildContext context, AthenaNotice notice) {
    final t = context.tokens;
    return switch (notice) {
      AthenaNotice.overspending || AthenaNotice.error => t.danger,
      AthenaNotice.gettingClose ||
      AthenaNotice.notAllowed ||
      AthenaNotice.billDue => t.warning,
      AthenaNotice.onTrack ||
      AthenaNotice.billPaid ||
      AthenaNotice.goalReached ||
      AthenaNotice.partnerJoined => t.success,
      AthenaNotice.noBudget ||
      AthenaNotice.hello ||
      AthenaNotice.offline => t.neutral,
    };
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return FittedBox(
      fit: BoxFit.fitWidth,
      child: SizedBox(
        width: width,
        child: Stack(
          children: [
            const Positioned.fill(
              top: AppSizes.bannerOverhang,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.all(
                    Radius.circular(AppRadius.card),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x401D3557),
                      offset: Offset(0, 6),
                      blurRadius: 14.7,
                    ),
                  ],
                ),
              ),
            ),
            banner,
            // A 44 px target around a 24 px circle on the strip's corner.
            if (onClose != null)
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
                            color: t.card,
                            shape: BoxShape.circle,
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x331D3557),
                                offset: Offset(0, 2),
                                blurRadius: 4.3,
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            size: 15,
                            color: t.onCard,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
