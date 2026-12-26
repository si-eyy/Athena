import 'package:athena/features/home/presentation/home_parts.dart';
import 'dart:math' as math;

import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/features/assistant/application/chat_controller.dart';
import 'package:athena/features/assistant/application/offline_model_controller.dart';
import 'package:athena/features/assistant/domain/athena_store.dart';
import 'package:athena/features/assistant/domain/chat_message.dart';
import 'package:athena/features/assistant/domain/offline_model.dart';
import 'package:athena/features/assistant/presentation/about_athena_dialog.dart';
import 'package:athena/features/assistant/presentation/chat_page.dart';
import 'package:athena/features/assistant/presentation/chat_parts.dart';
import 'package:athena/features/assistant/presentation/offline_athena_sheet.dart';
import 'package:athena/features/home/application/money_mood.dart';
import 'package:athena/features/household/application/household_controller.dart';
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

  void _history() => context.push(AppRoutes.athenaHistory);

  void _snack(String text, {AthenaNotice notice = AthenaNotice.hello}) =>
      showAthenaSnack(context, notice: notice, text: text, bottom: _overInput);

  final _composer = GlobalKey();

  /// Just over the input panel, so a message never covers what you type.
  double get _overInput {
    final page = context.findRenderObject() as RenderBox?;
    final panel = _composer.currentContext?.findRenderObject() as RenderBox?;
    if (page == null || panel == null) return 16;
    final top = panel.localToGlobal(Offset.zero, ancestor: page).dy;
    // Messages are placed from the safe area, or from the keyboard.
    final media = MediaQuery.of(context);
    final base = math.max(media.viewInsets.bottom, media.viewPadding.bottom);
    return math.max(10, page.size.height - top - base + 10);
  }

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
            constraints: const BoxConstraints(maxWidth: ChatSpec.maxWidth),
            child: Column(
              children: [
                SizedBox(height: insets.top + ChatSpec.barTop),
                ChatTopBar(
                  onBack: _back,
                  actions: [
                    ChatCircleButton(
                      icon: Icons.history_rounded,
                      iconSize: 22,
                      label: AppStrings.chatHistory,
                      onPressed: chat.typing ? null : _history,
                    ),
                    _menu(chat),
                  ],
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: Motion.reduced(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 320),
                    child: chat.opening
                        ? const ChatPageLoading(
                            key: ValueKey('opening'),
                            label: AppStrings.chatOpening,
                          )
                        : empty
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
                    key: _composer,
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
        } else if (v == 'knows') {
          context.push(AppRoutes.athenaKnows);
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
        item('knows', Icons.bookmark_border_rounded, AppStrings.knowsTitle),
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
class _Welcome extends ConsumerWidget {
  const _Welcome({required this.name, required this.onAsk, super.key});

  final String name;
  final ValueChanged<String> onAsk;

  /// Height it takes to show the last chat too. With less (the keyboard is
  /// open, or a small phone with large text) it waits in the history.
  static const double _roomForLast = 340;

  /// Height it takes to show the cards' words in full with larger text.
  static const double _roomForWords = 205;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final last = ref.watch(chatListProvider).value?.firstOrNull;
    final mood = ref.watch(moneyMoodProvider);
    final room = MediaQuery.textScalerOf(context).scale(_roomForLast);
    return LayoutBuilder(
      builder: (context, box) => _content(
        context,
        mood,
        box.maxHeight < room ? null : last,
        whole:
            box.maxHeight >=
            MediaQuery.textScalerOf(context).scale(_roomForWords),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    MoneyMood mood,
    ChatSummary? last, {
    required bool whole,
  }) {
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
                    EntranceMotion(
                      fromScale: 0.85,
                      curve: Motion.spring,
                      offsetY: 0,
                      child: ChatMascot(rest: mood.rest),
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
          if (last != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _ContinueCard(chat: last),
            ),
          EntranceMotion(
            delay: const Duration(milliseconds: 240),
            offsetY: 12,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ChatSuggestionCard(
                      icon: Icons.account_balance_wallet_outlined,
                      chip: ChatSpec.planChip(context),
                      iconColor: ChatSpec.planIcon(context),
                      title: AppStrings.chatPlanTitle,
                      body: AppStrings.chatPlanBody,
                      whole: whole,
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
                      whole: whole,
                      onTap: () => onAsk(AppStrings.chatSavePrompt),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 25),
        ],
      ),
    );
  }
}

/// The newest chat in the history, one tap away after "New chat".
class _ContinueCard extends ConsumerStatefulWidget {
  const _ContinueCard({required this.chat});

  final ChatSummary chat;

  @override
  ConsumerState<_ContinueCard> createState() => _ContinueCardState();
}

class _ContinueCardState extends ConsumerState<_ContinueCard> {
  var _opening = false;

  Future<void> _open() async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      await ref.read(chatProvider.notifier).open(widget.chat.id);
    } on Object {
      if (!mounted) return;
      setState(() => _opening = false);
      context.findAncestorStateOfType<_AthenaChatScreenState>()?._snack(
        AppStrings.chatHistoryFailed,
        notice: AthenaNotice.offline,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return EntranceMotion(
      offsetY: 12,
      child: Semantics(
        button: true,
        child: ChatGroupCard(
          children: [
            ChatGroupRow(
              title: widget.chat.title,
              detail: AppStrings.chatContinue,
              onTap: _open,
              trailing: SizedBox(
                width: 44,
                height: 44,
                child: Center(
                  child: _opening
                      ? const ChatSpinner(size: 18)
                      : Icon(
                          Icons.chevron_right_rounded,
                          color: ChatSpec.soft(context),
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

/// The phone's own error, to read or copy to whoever can fix it.
Future<void> _showDetails(BuildContext context, ChatMessage message) =>
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.chatDetailsTitle),
        content: SingleChildScrollView(child: SelectableText(message.detail!)),
        actions: [
          TextButton(
            onPressed: () =>
                Clipboard.setData(ClipboardData(text: message.detail!)),
            child: const Text(AppStrings.chatCopy),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(AppStrings.close),
          ),
        ],
      ),
    );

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
    final me = ref.watch(currentUserIdProvider);
    // Without a display name, the letter comes from the email address.
    final label = name.isNotEmpty || me == null
        ? name
        : ref.watch(householdProvider).value?.memberFor(me)?.label ?? '';
    final mood = ref.watch(moneyMoodProvider);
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
                  onRetry: chat.typing || i < chat.messages.length - 1
                      ? null
                      : () => controller.retry(m.id),
                  failed: m.failed,
                  onDetails: m.detail == null
                      ? null
                      : () => _showDetails(context, m),
                  talking: i == chat.messages.length - 1 && !chat.typing,
                  rest: mood.rest,
                )
              : ChatUserMessage(
                  text: m.text,
                  name: label,
                  userId: me,
                  onRemembered: m.remembered
                      ? () => context.push(AppRoutes.athenaKnows)
                      : null,
                ),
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
