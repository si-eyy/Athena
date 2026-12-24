import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/features/assistant/presentation/chat_parts.dart';
import 'package:athena/features/assistant/presentation/offline_athena_sheet.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_avatar.dart';
import 'package:flutter/material.dart';

/// Opens "About Athena AI" from the chat's menu.
Future<void> showAboutAthena(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => const AboutAthenaDialog(),
);

/// What Athena reads, where she runs, and what she is not: three short
/// points. Her face and the icons share one 40 px column, the title and the
/// text another, and the button spans both.
class AboutAthenaDialog extends StatelessWidget {
  const AboutAthenaDialog({super.key});

  static const double _column = 40;
  static const double _gap = 14;

  @override
  Widget build(BuildContext context) {
    Widget point(IconData icon, String title, String body) => Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: _column,
            height: _column,
            decoration: BoxDecoration(
              color: ChatSpec.planChip(context),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: ChatSpec.planIcon(context)),
          ),
          const SizedBox(width: _gap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: ChatSpec.text(context, 14, weight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: ChatSpec.text(
                    context,
                    13,
                    color: ChatSpec.body(context),
                    height: 18 / 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Dialog(
      backgroundColor: HomeSpec.card(context),
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  AthenaAvatar(
                    notice: AthenaNotice.hello,
                    size: _column,
                    background: ChatSpec.planChip(context),
                  ),
                  const SizedBox(width: _gap),
                  Expanded(
                    child: Text(
                      AppStrings.chatAbout,
                      style: ChatSpec.text(
                        context,
                        18,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              point(
                Icons.pie_chart_outline_rounded,
                AppStrings.chatAboutNumbers,
                AppStrings.chatAboutNumbersBody,
              ),
              point(
                Icons.lock_outline_rounded,
                AppStrings.chatAboutPrivate,
                AppStrings.chatAboutPrivateBody,
              ),
              point(
                Icons.lightbulb_outline_rounded,
                AppStrings.chatAboutTips,
                AppStrings.chatAboutTipsBody,
              ),
              const SizedBox(height: 22),
              ChatWideButton(AppStrings.chatOk, () => Navigator.pop(context)),
            ],
          ),
        ),
      ),
    );
  }
}
