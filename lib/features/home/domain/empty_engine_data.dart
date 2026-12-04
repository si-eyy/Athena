import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/transactions/domain/seed_categories.dart';

/// Engine input with no rows, for the placeholder screens. A fresh install
/// shows zero everywhere. TODO(Phase 6): replace with data from repositories.
EngineData emptyEngineData() => EngineData(
  currentUserId: 'me',
  anchor: CalendarDate.fromDateTime(DateTime.now()),
  categories: kSeedExpenseCategories,
);
