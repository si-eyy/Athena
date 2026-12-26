import 'dart:async';

import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/features/transactions/application/money_controller.dart';
import 'package:athena/features/transactions/application/sync_news.dart';
import 'package:athena/features/transactions/domain/money_repository.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:athena/shared/widgets/athena_snack.dart';
import 'package:athena/shared/widgets/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How the figures stand with the server.
final moneySyncProvider = Provider<MoneySync>(
  (ref) => ref.watch(
    moneyProvider.select((m) => m.value?.sync ?? const MoneySync()),
  ),
);

/// Lets Athena tell what became of changes made without internet, and tries
/// again when the app comes back to the front.
class SyncWatcher extends ConsumerStatefulWidget {
  const SyncWatcher({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<SyncWatcher> createState() => _SyncWatcherState();
}

class _SyncWatcherState extends ConsumerState<SyncWatcher> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(ref.read(moneyProvider.notifier).syncNow()),
    );
    ref.listenManual(syncNewsProvider, (_, news) {
      if (news == null) return;
      // Once this frame is done: it may come while the tabs are built.
      WidgetsBinding.instance
        ..addPostFrameCallback((_) => _tell(news))
        ..ensureVisualUpdate();
    }, fireImmediately: true);
  }

  void _tell(SyncNews news) {
    if (!mounted || ref.read(syncNewsProvider) != news) return;
    ref.read(syncNewsProvider.notifier).seen();
    final (notice, text) = switch (news) {
      SavedOnPhone() => (AthenaNotice.offline, AppStrings.savedOnPhone),
      ChangesSynced(:final count) => (
        AthenaNotice.hello,
        AppStrings.changesSynced(count),
      ),
      ChangesRefused(:final why) => (
        AthenaNotice.notAllowed,
        why.every((w) => w == MoneyRefusal.alreadyPaid)
            ? AppStrings.billAlreadyPaid
            : AppStrings.changesRefused(why.length),
      ),
    };
    showAthenaSnack(context, aboveNav: true, notice: notice, text: text);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Under the header of Home, Wallet and Statistics while the figures are
/// this phone's, or while changes wait to be sent. Tapping it tries again.
/// Takes no room the rest of the time.
class SyncStrip extends ConsumerStatefulWidget {
  const SyncStrip({required this.width, required this.padding, super.key});

  final double width;

  /// The room around it, there only when it is.
  final EdgeInsets padding;

  @override
  ConsumerState<SyncStrip> createState() => _SyncStripState();
}

class _SyncStripState extends ConsumerState<SyncStrip> {
  bool _trying = false;

  Future<void> _retry() async {
    setState(() => _trying = true);
    await ref.read(moneyProvider.notifier).syncNow();
    if (mounted) setState(() => _trying = false);
  }

  @override
  Widget build(BuildContext context) {
    final sync = ref.watch(moneySyncProvider);
    return GrowMotion(
      duration: const Duration(milliseconds: 280),
      child: sync.upToDate
          ? SizedBox(width: widget.width)
          : Padding(padding: widget.padding, child: _strip(context, sync)),
    );
  }

  Widget _strip(BuildContext context, MoneySync sync) {
    final offline = sync.behind == MoneyFailureKind.network;
    final busy = _trying || sync.asking;
    final text = AppStrings.syncStatus(
      offline: offline,
      asking: busy,
      changes: sync.changes,
    );
    final onTap = busy ? null : _retry;
    return Semantics(
      container: true,
      button: true,
      liveRegion: true,
      enabled: !busy,
      label: text,
      hint: busy ? null : AppStrings.syncNowHint,
      excludeSemantics: true,
      onTap: onTap,
      child: PressMotion(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            width: widget.width,
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
            decoration: BoxDecoration(
              color: HomeSpec.card(context),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: HomeSpec.cardBorder(context)),
            ),
            child: Row(
              children: [
                Icon(
                  offline && !busy
                      ? Icons.cloud_off_outlined
                      : Icons.cloud_upload_outlined,
                  size: 18,
                  color: HomeSpec.muted(context),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    text,
                    style: HomeSpec.text(context, 12, weight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox.square(
                  dimension: 20,
                  child: busy
                      ? Padding(
                          padding: const EdgeInsets.all(2),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: HomeSpec.link(context),
                          ),
                        )
                      : Icon(
                          Icons.refresh_rounded,
                          size: 20,
                          color: HomeSpec.link(context),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Waiting to sync", under a row that the server does not have yet.
/// Nothing for all the others.
class WaitingTag extends ConsumerWidget {
  const WaitingTag(this.id, {required this.color, super.key});

  /// The row's id.
  final String id;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waits = ref.watch(
      moneySyncProvider.select((s) => s.rows.contains(id)),
    );
    if (!waits) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text.rich(
        TextSpan(
          children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Icon(
                  Icons.cloud_upload_outlined,
                  size: 13,
                  color: color,
                ),
              ),
            ),
            const TextSpan(text: AppStrings.waitingToSync),
          ],
        ),
        style: HomeSpec.text(
          context,
          11,
          weight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
