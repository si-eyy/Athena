import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/supabase/fresh_session.dart';
import 'package:athena/features/assistant/application/chat_controller.dart';
import 'package:athena/features/assistant/domain/athena_store.dart';
import 'package:athena/features/assistant/presentation/chat_page.dart';
import 'package:athena/features/assistant/presentation/chat_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_snack.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Every chat with Athena, newest first. Tap one to carry on with it.
class ChatHistoryScreen extends ConsumerStatefulWidget {
  const ChatHistoryScreen({super.key});

  @override
  ConsumerState<ChatHistoryScreen> createState() => _ChatHistoryScreenState();
}

class _ChatHistoryScreenState extends ConsumerState<ChatHistoryScreen> {
  /// The chat being opened.
  String? _opening;

  /// Deleted here: gone at once, while the database catches up.
  final _deleted = <String>{};

  void _back() =>
      context.canPop() ? context.pop() : context.go(AppRoutes.athena);

  Future<void> _open(ChatSummary chat) async {
    if (_opening != null) return;
    setState(() => _opening = chat.id);
    try {
      await ref.read(chatProvider.notifier).open(chat.id);
      if (mounted) _back();
    } on Object {
      if (!mounted) return;
      setState(() => _opening = null);
      showAthenaSnack(
        context,
        notice: AthenaNotice.offline,
        text: AppStrings.chatHistoryFailed,
      );
    }
  }

  Future<void> _delete(
    List<ChatSummary> chats,
    String title,
    String body,
  ) async {
    final sure = await confirmDelete(context, title: title, body: body);
    if (!sure || !mounted) return;
    final ids = [for (final c in chats) c.id];
    setState(() => _deleted.addAll(ids));
    await ref.read(chatProvider.notifier).delete(ids);
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(chatListProvider);
    final current = ref.watch(chatProvider.select((c) => c.chatId));
    final chats = [
      for (final c in list.value ?? const <ChatSummary>[])
        if (!_deleted.contains(c.id)) c,
    ];
    return ChatPage(
      title: AppStrings.chatHistory,
      onBack: _back,
      child: switch (list) {
        AsyncValue(hasValue: false, :final error?) => ChatPageNotice(
          title: AppStrings.chatHistoryFailed,
          body: loadErrorText(error),
          action: AppStrings.tryAgain,
          onAction: list.isLoading
              ? null
              : () => ref.invalidate(chatListProvider),
        ),
        AsyncValue(hasValue: false) => const ChatPageLoading(),
        _ when chats.isEmpty => ChatPageNotice(
          title: AppStrings.chatHistoryEmpty,
          body: AppStrings.chatHistoryEmptyBody,
          action: AppStrings.chatHistoryStart,
          onAction: _back,
        ),
        _ => ListView(
          padding: ChatPage.listPadding(context),
          children: [
            for (final (label, group) in _byDay(chats)) ...[
              ChatGroupLabel(label),
              ChatGroupCard(
                children: [
                  for (final c in group)
                    _ChatRow(
                      chat: c,
                      open: c.id == current,
                      loading: c.id == _opening,
                      onTap: () => c.id == current ? _back() : _open(c),
                      onDelete: () => _delete(
                        [c],
                        AppStrings.chatHistoryDelete,
                        AppStrings.chatHistoryDeleteBody,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
            ],
            Center(
              child: TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: ChatSpec.dangerInk(context),
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                ),
                onPressed: () => _delete(
                  chats,
                  AppStrings.chatHistoryDeleteAll,
                  AppStrings.chatHistoryDeleteAllBody,
                ),
                child: const Text(AppStrings.chatHistoryDeleteAll),
              ),
            ),
          ],
        ),
      },
    );
  }

  /// Today, Yesterday and Earlier, without the empty ones.
  static List<(String, List<ChatSummary>)> _byDay(List<ChatSummary> chats) {
    final groups = {
      AppStrings.today: <ChatSummary>[],
      AppStrings.yesterday: <ChatSummary>[],
      AppStrings.earlier: <ChatSummary>[],
    };
    for (final c in chats) {
      groups[switch (daysAgo(c.updatedAt)) {
            <= 0 => AppStrings.today,
            1 => AppStrings.yesterday,
            _ => AppStrings.earlier,
          }]!
          .add(c);
    }
    return [
      for (final MapEntry(:key, :value) in groups.entries)
        if (value.isNotEmpty) (key, value),
    ];
  }
}

/// Whole calendar days between [time] and today, on this phone's clock.
int daysAgo(DateTime time, {DateTime? now}) {
  final t = time.toLocal();
  final n = (now ?? DateTime.now()).toLocal();
  return DateTime.utc(
    n.year,
    n.month,
    n.day,
  ).difference(DateTime.utc(t.year, t.month, t.day)).inDays;
}

/// "3:24 PM" today and yesterday, "Dec 20" before that, with the year when
/// it is another one.
String chatTime(DateTime time, {DateTime? now}) {
  final t = time.toLocal();
  if (daysAgo(time, now: now) <= 1) {
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$hour:${t.minute.toString().padLeft(2, '0')} '
        '${t.hour < 12 ? 'AM' : 'PM'}';
  }
  final month = AppStrings.monthNames[t.month - 1].substring(0, 3);
  final year = (now ?? DateTime.now()).toLocal().year;
  return '$month ${t.day}${t.year == year ? '' : ', ${t.year}'}';
}

class _ChatRow extends StatelessWidget {
  const _ChatRow({
    required this.chat,
    required this.open,
    required this.loading,
    required this.onTap,
    required this.onDelete,
  });

  final ChatSummary chat;

  /// It is the chat on the screen behind this one.
  final bool open;
  final bool loading;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return ChatGroupRow(
      onTap: onTap,
      title: chat.title,
      detail: open
          ? '${AppStrings.chatHistoryOpen}, ${chatTime(chat.updatedAt)}'
          : chatTime(chat.updatedAt),
      highlight: open,
      trailing: loading
          ? const SizedBox(
              width: 44,
              height: 44,
              child: Center(child: ChatSpinner(size: 18)),
            )
          : ChatRowButton(
              icon: Icons.delete_outline_rounded,
              label: '${AppStrings.chatHistoryDelete}: ${chat.title}',
              onPressed: onDelete,
            ),
    );
  }
}
