import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/transactions/application/money_controller.dart';
import 'package:athena/features/transactions/domain/seed_categories.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Engine input with no rows, for the placeholder screens. A fresh install
/// shows zero everywhere. TODO(Phase 6): replace with data from repositories.
EngineData emptyEngineData() => EngineData(
  currentUserId: 'me',
  anchor: CalendarDate.fromDateTime(DateTime.now()),
  categories: kSeedExpenseCategories,
);

/// What Home and Wallet read their figures from: the user's rows from
/// Supabase. Tests override it with sample data.
final engineDataProvider = Provider<EngineData>(
  (ref) => ref.watch(moneyEngineDataProvider),
);
