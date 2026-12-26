import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/shared/widgets/athena_banner.dart';
import 'package:athena/shared/widgets/athena_notification.dart';
import 'package:flutter/material.dart';

/// Shows [text] in Athena's notification: her figure for [notice] standing
/// beside a speech bubble, on a strip coloured for the notice. With
/// [onAction] the bubble has a button such as Undo, and the message stays
/// longer so there is time to use it. [aboveNav] keeps it clear of the
/// floating nav pill on the four tabs; elsewhere [bottom] is its distance
/// from the bottom of the safe area.
void showAthenaSnack(
  BuildContext context, {
  required AthenaNotice notice,
  required String text,
  String? actionLabel,
  VoidCallback? onAction,
  bool aboveNav = false,
  double bottom = 16,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final screen = MediaQuery.sizeOf(context).width;
  final side = (screen - AthenaNotification.widthOn(screen)) / 2;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.fromLTRB(
          side,
          5,
          side,
          aboveNav ? AthenaNotification.aboveNav : bottom,
        ),
        duration: Duration(seconds: onAction == null ? 4 : 8),
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        // The shadow reaches past the strip.
        clipBehavior: Clip.none,
        content: AthenaNotification(
          onClose: messenger.hideCurrentSnackBar,
          banner: AthenaBanner(
            notice: notice,
            color: AthenaNotification.colorOf(context, notice),
            message: text,
            actionLabel: actionLabel,
            onAction: onAction == null
                ? null
                : () {
                    messenger.hideCurrentSnackBar();
                    onAction();
                  },
          ),
        ),
      ),
    );
}
