import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/shared/widgets/athena_banner.dart';
import 'package:flutter/material.dart';

/// Shows [text] as a snackbar in Athena's banner: her figure for [notice]
/// standing beside a speech bubble, on a strip coloured for the notice.
void showAthenaSnack(
  BuildContext context, {
  required AthenaNotice notice,
  required String text,
}) {
  final t = context.tokens;
  final color = switch (notice) {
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
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        // Her figure reaches above the strip.
        clipBehavior: Clip.none,
        content: AthenaBanner(
          notice: notice,
          color: color,
          message: text,
          artHeight: 88,
          artWidth: 80,
          minHeight: 64,
          overhang: 20,
        ),
      ),
    );
}
