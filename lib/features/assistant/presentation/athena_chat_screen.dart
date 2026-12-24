import 'package:athena/features/home/presentation/home_parts.dart';
import 'dart:math' as math;

import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/features/assistant/application/chat_controller.dart';
import 'package:athena/features/assistant/application/offline_model_controller.dart';
import 'package:athena/features/assistant/domain/chat_message.dart';
import 'package:athena/features/assistant/domain/offline_model.dart';
import 'package:athena/features/assistant/presentation/about_athena_dialog.dart';
import 'package:athena/features/assistant/presentation/chat_parts.dart';
import 'package:athena/features/assistant/presentation/offline_athena_sheet.dart';
import 'package:athena/features/profile/application/my_profile.dart';
import 'package:athena/features/wallet/presentation/money_sheets.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_snack.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Chat with Athena: a greeting with two suggestions, then the
/// conversation, with the composer pinned at the bottom.
class AthenaChatScreen extends ConsumerStatefulWidget {
  const AthenaChatScreen({super.key});

  /// Content width; wider screens centre it.
  static const double frameWidth = 390;

  @override
  ConsumerState<AthenaChatScreen> createState() => _AthenaChatScreenState();
}

class _AthenaChatScreenState extends ConsumerState<AthenaChatScreen> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  var _idea = 0;

  @override
  void initState() {
    super.initState();
    _input.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send([String? text]) {
    final message = text ?? _input.text;
    if (message.trim().isEmpty) return;
    if (!_athenaHere) {
      // Keep the question; ask for the download first.
      if (text != null) _input.text = text;
      showOfflineAthenaSheet(context);
      return;
    }
    _input.clear();
    ref.read(chatProvider.notifier).send(message);
  }

  /// Athena is on this phone (or still being looked for).
  bool get _athenaHere => switch (ref.read(offlineModelProvider).stage) {
    OfflineModelStage.ready || OfflineModelStage.checking => true,
    _ => false,
  };

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: Motion.reduced(context)
            ? Duration.zero
            : const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  void _snack(String text) =>
      showAthenaSnack(context, notice: AthenaNotice.hello, text: text);

  @override
  Widget build(BuildContext context) {
    ref.listen(chatProvider, (before, now) {
      if (before?.messages.length != now.messages.length ||
          before?.typing != now.typing) {
        _toBottom();
      }
    });
    final chat = ref.watch(chatProvider);
    final name = ref.watch(myProfileProvider).value?.displayName.trim() ?? '';
    final insets = MediaQuery.paddingOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final empty = chat.messages.isEmpty && !chat.typing;
    final canSend = _input.text.trim().isNotEmpty && !chat.typing;
    final model = ref.watch(offlineModelProvider);
    final megabytes = (ref.read(offlineModelServiceProvider).sizeBytes / 1e6)
        .round();
    final note = switch (model.stage) {
      OfflineModelStage.ready ||
      OfflineModelStage.checking => AppStrings.chatOnPhone,
      OfflineModelStage.unsupported => AppStrings.chatPhoneOnly,
      OfflineModelStage.downloading => AppStrings.chatDownloading(
        ((model.fraction ?? 0) * 100).floor(),
      ),
      OfflineModelStage.notInstalled ||
      OfflineModelStage.failed => AppStrings.chatGetAthena(megabytes),
    };

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ChatBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AthenaChatScreen.frameWidth * 1.25,
            ),
            child: Column(
              children: [
                SizedBox(height: insets.top + ChatSpec.barTop),
                ChatTopBar(onBack: _back, menu: _menu(chat)),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: Motion.reduced(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 320),
                    child: empty
                        ? _Welcome(
                            key: const ValueKey('welcome'),
                            name: name,
                            onAsk: _send,
                          )
                        : _Conversation(
                            key: const ValueKey('chat'),
                            chat: chat,
                            name: name,
                            scroll: _scroll,
                            onCopy: (m) {
                              Clipboard.setData(ClipboardData(text: m.text));
                              _snack(AppStrings.chatCopied);
                            },
                          ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    ChatSpec.margin,
                    0,
                    ChatSpec.margin,
                    // The sample keeps the panel 15 px off the screen edge, over the
                    // home indicator.
                    keyboard ? 10 : math.max(15, insets.bottom - 19),
                  ),
                  child: ChatComposer(
                    controller: _input,
                    focusNode: _focus,
                    note: note,
                    onNote: _athenaHere
                        ? null
                        : () => showOfflineAthenaSheet(context),
                    canSend: canSend,
                    onSend: _send,
                    onIdea: () {
                      _input.text = AppStrings
                          .chatIdeas[_idea++ % AppStrings.chatIdeas.length];
                      _focus.requestFocus();
                    },
                    onAdd: () => showAddEntrySheet(context),
                    onVoice: () => _snack(AppStrings.chatVoiceSoon),
                    onNewChat: chat.messages.isEmpty || chat.typing
                        ? null
                        : ref.read(chatProvider.notifier).clear,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _menu(ChatState chat) {
    // One icon column and one text column, 16 px in from both sides.
    PopupMenuItem<String> item(
      String value,
      IconData icon,
      String label, {
      bool enabled = true,
    }) {
      final color = enabled ? ChatSpec.ink(context) : ChatSpec.muted(context);
      return PopupMenuItem(
        value: value,
        enabled: enabled,
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: enabled ? ChatSpec.blueInk(context) : color,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ChatSpec.text(
                  context,
                  14,
                  weight: FontWeight.w500,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return PopupMenuButton<String>(
      tooltip: AppStrings.chatMore,
      color: HomeSpec.card(context),
      elevation: 8,
      shadowColor: const Color(0x66000000),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: HomeSpec.cardBorder(context)),
      ),
      // Right edges line up with the button, 8 px under it.
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      constraints: const BoxConstraints.tightFor(width: 224),
      onSelected: (v) {
        if (v == 'new') {
          ref.read(chatProvider.notifier).clear();
        } else if (v == 'offline') {
          showOfflineAthenaSheet(context);
        } else {
          showAboutAthena(context);
        }
      },
      itemBuilder: (context) => [
        item(
          'new',
          Icons.add_comment_outlined,
          AppStrings.chatNewChat,
          enabled: chat.messages.isNotEmpty && !chat.typing,
        ),
        item('offline', Icons.phone_android_rounded, AppStrings.offlineMenu),
        item('about', Icons.info_outline_rounded, AppStrings.chatAbout),
      ],
      child: const ChatCircleButton(
        icon: Icons.more_vert_rounded,
        label: AppStrings.chatMore,
        onPressed: null,
      ),
    );
  }
}

/// Athena, the greeting and two suggestions. In the 844 px sample the orb
/// starts 55 px under the bar and the cards end 25 px above the composer.
class _Welcome extends StatelessWidget {
  const _Welcome({required this.name, required this.onAsk, super.key});

  final String name;
  final ValueChanged<String> onAsk;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: ChatSpec.margin),
      child: Column(
        children: [
          Expanded(
            child: Align(
              alignment: const Alignment(0, -0.076),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const EntranceMotion(
                      fromScale: 0.85,
                      curve: Motion.spring,
                      offsetY: 0,
                      child: ChatMascot(),
                    ),
                    const SizedBox(height: 28),
                    EntranceMotion(
                      delay: const Duration(milliseconds: 120),
                      offsetY: 8,
                      child: Text(
                        AppStrings.chatHello(name),
                        style: ChatSpec.text(
                          context,
                          19,
                          weight: FontWeight.w500,
                          color: ChatSpec.soft(context),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    EntranceMotion(
                      delay: const Duration(milliseconds: 180),
                      offsetY: 8,
                      child: Text(
                        AppStrings.chatHelpQuestion,
                        style: ChatSpec.text(
                          context,
                          21,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          EntranceMotion(
            delay: const Duration(milliseconds: 240),
            offsetY: 12,
            child: Row(
              children: [
                Expanded(
                  child: ChatSuggestionCard(
                    icon: Icons.account_balance_wallet_outlined,
                    chip: ChatSpec.planChip(context),
                    iconColor: ChatSpec.planIcon(context),
                    title: AppStrings.chatPlanTitle,
                    body: AppStrings.chatPlanBody,
                    onTap: () => onAsk(AppStrings.chatPlanPrompt),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: ChatSuggestionCard(
                    icon: Icons.savings_outlined,
                    chip: ChatSpec.saveChip(context),
                    iconColor: ChatSpec.saveIcon(context),
                    title: AppStrings.chatSaveTitle,
                    body: AppStrings.chatSaveBody,
                    onTap: () => onAsk(AppStrings.chatSavePrompt),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 25),
        ],
      ),
    );
  }
}

/// The messages, newest at the bottom, then Athena typing.
class _Conversation extends ConsumerWidget {
  const _Conversation({
    required this.chat,
    required this.name,
    required this.scroll,
    required this.onCopy,
    super.key,
  });

  final ChatState chat;
  final String name;
  final ScrollController scroll;
  final ValueChanged<ChatMessage> onCopy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(chatProvider.notifier);
    final items = <Widget>[];
    for (var i = 0; i < chat.messages.length; i++) {
      final m = chat.messages[i];
      if (i > 0) {
        // 20 px under Athena's action row, 18 px under a user bubble.
        items.add(SizedBox(height: chat.messages[i - 1].fromAthena ? 20 : 18));
      }
      items.add(
        EntranceMotion(
          key: ValueKey(m.id),
          duration: const Duration(milliseconds: 360),
          offsetY: 10,
          child: m.fromAthena
              ? ChatAthenaMessage(
                  text: m.text,
                  feedback: m.feedback,
                  onCopy: () => onCopy(m),
                  onRate: (v) => controller.rate(m.id, v),
                  onRetry: chat.typing ? null : () => controller.retry(m.id),
                  talking: i == chat.messages.length - 1 && !chat.typing,
                )
              : ChatUserMessage(text: m.text, name: name),
        ),
      );
    }
    if (chat.typing) {
      if (items.isNotEmpty) items.add(const SizedBox(height: 18));
      items.add(
        const EntranceMotion(
          key: ValueKey('typing'),
          duration: Duration(milliseconds: 280),
          offsetY: 8,
          child: ChatTyping(),
        ),
      );
    }
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.only(top: 21, bottom: 16),
      children: items,
    );
  }
}
