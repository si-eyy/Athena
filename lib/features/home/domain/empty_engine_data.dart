import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/transactions/domain/seed_categories.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Engine input with no rows, for the placeholder screens. A fresh install
/// shows zero everywhere. TODO(Phase 6): replace with data from repositories.
EngineData emptyEngineData() => EngineData(
  currentUserId: 'me',
  anchor: CalendarDate.fromDateTime(DateTime.now()),
  categories: kSeedExpenseCategories,
);

/// What Home reads its figures from. Empty until Phase 6 loads the user's
/// rows; tests override it with sample data.
final engineDataProvider = Provider<EngineData>((ref) => emptyEngineData());
