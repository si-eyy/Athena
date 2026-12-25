import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/theme/app_colors.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/assistant/presentation/chat_parts.dart';
import 'package:athena/features/assistant/presentation/offline_athena_sheet.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_avatar.dart';
import 'package:flutter/material.dart';

/// A page beside the chat (its history, what Athena knows): the chat's
/// background and top bar, with a list under it.
class ChatPage extends StatelessWidget {
  const ChatPage({
    required this.title,
    required this.onBack,
    required this.child,
    super.key,
  });

  final String title;
  final VoidCallback onBack;
  final Widget child;

  static EdgeInsets listPadding(BuildContext context) => EdgeInsets.fromLTRB(
    ChatSpec.margin,
    20,
    ChatSpec.margin,
    24 + MediaQuery.paddingOf(context).bottom,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ChatBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: ChatSpec.maxWidth),
            child: Column(
              children: [
                SizedBox(
                  height: MediaQuery.paddingOf(context).top + ChatSpec.barTop,
                ),
                ChatTopBar(title: title, onBack: onBack),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Athena, a line or two, and one thing to do: nothing here yet, or it
/// could not be loaded.
class ChatPageNotice extends StatelessWidget {
  const ChatPageNotice({
    required this.title,
    required this.body,
    required this.action,
    required this.onAction,
    super.key,
  });

  final String title;
  final String body;
  final String action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AthenaAvatar(
              notice: AthenaNotice.hello,
              size: 96,
              background: ChatSpec.planChip(context),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: ChatSpec.text(context, 18, weight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              textAlign: TextAlign.center,
              style: ChatSpec.text(
                context,
                14,
                color: ChatSpec.body(context),
                height: 20 / 14,
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(width: 200, child: ChatWideButton(action, onAction)),
          ],
        ),
      ),
    );
  }
}

class ChatPageLoading extends StatelessWidget {
  const ChatPageLoading({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) =>
      Center(child: ChatSpinner(label: label));
}

class ChatSpinner extends StatelessWidget {
  const ChatSpinner({super.key, this.size = 26, this.label});

  final double size;
  final String? label;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CircularProgressIndicator(
      strokeWidth: 2.5,
      color: ChatSpec.blueInk(context),
      semanticsLabel: label,
    ),
  );
}

/// "Today", "About you": the name of the card under it.
class ChatGroupLabel extends StatelessWidget {
  const ChatGroupLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: ChatSpec.text(context, 15, weight: FontWeight.w700),
      ),
    ),
  );
}

/// Rows on one card, with a hairline between them.
class ChatGroupCard extends StatelessWidget {
  const ChatGroupCard({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: ChatSpec.lift(0.06),
      ),
      child: Material(
        color: HomeSpec.card(context),
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: 16,
                  color: context.pick(
                    AppColors.neutralTint,
                    AppColors.darkBorder,
                  ),
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

class ChatGroupRow extends StatelessWidget {
  const ChatGroupRow({
    required this.title,
    required this.trailing,
    super.key,
    this.detail,
    this.onTap,
    this.highlight = false,
    this.maxLines = 1,
  });

  final String title;
  final String? detail;
  final Widget trailing;
  final VoidCallback? onTap;
  final bool highlight;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 6, 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: maxLines,
                    overflow: TextOverflow.ellipsis,
                    style: ChatSpec.text(
                      context,
                      14,
                      weight: FontWeight.w500,
                      height: 20 / 14,
                    ),
                  ),
                  if (detail != null)
                    Text(
                      detail!,
                      style: ChatSpec.text(
                        context,
                        12,
                        weight: highlight ? FontWeight.w600 : FontWeight.w400,
                        color: highlight
                            ? ChatSpec.blueInk(context)
                            : ChatSpec.body(context),
                        height: 18 / 12,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            trailing,
          ],
        ),
      ),
    );
  }
}

/// A plain 44 px icon at the end of a row.
class ChatRowButton extends StatelessWidget {
  const ChatRowButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onPressed,
    tooltip: label,
    constraints: const BoxConstraints.tightFor(width: 44, height: 44),
    icon: Icon(icon, size: 20, color: ChatSpec.soft(context)),
  );
}

/// Asks before something is deleted for good. True to go ahead.
Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  required String body,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: HomeSpec.card(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          title,
          style: ChatSpec.text(context, 18, weight: FontWeight.w700),
        ),
        content: Text(
          body,
          style: ChatSpec.text(
            context,
            14,
            color: ChatSpec.body(context),
            height: 20 / 14,
          ),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: ChatSpec.blueInk(context),
              minimumSize: const Size(64, 48),
            ),
            onPressed: () => Navigator.pop(context, false),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: ChatSpec.dangerInk(context),
              minimumSize: const Size(64, 48),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text(AppStrings.delete),
          ),
        ],
      ),
    ) ??
    false;
