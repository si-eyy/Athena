import 'package:athena/features/transactions/domain/money_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Something Athena tells you about working without internet.
sealed class SyncNews {
  const SyncNews();
}

/// The first change that waits on this phone.
class SavedOnPhone extends SyncNews {
  const SavedOnPhone();
}

/// [count] changes that waited are on the server now.
class ChangesSynced extends SyncNews {
  const ChangesSynced(this.count);
  final int count;
}

/// Changes that waited could not be saved in the end.
class ChangesRefused extends SyncNews {
  const ChangesRefused(this.why);
  final List<MoneyRefusal> why;
}

/// The latest [SyncNews] nobody has seen yet. The tabs show it, then
/// [seen] clears it.
class SyncNewsNotifier extends Notifier<SyncNews?> {
  @override
  SyncNews? build() => null;

  void tell(SyncNews news) => state = news;

  void seen() => state = null;
}

final syncNewsProvider = NotifierProvider<SyncNewsNotifier, SyncNews?>(
  SyncNewsNotifier.new,
);
