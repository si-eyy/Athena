import 'package:athena/core/engine/engine.dart';

/// The seven expense categories seeded in the database, in sort order.
/// TODO(Phase 6): load from Supabase. The ids will become real UUIDs.
const List<Category> kSeedExpenseCategories = [
  Category(id: 'food', name: 'Food & Dining', sortOrder: 0),
  Category(id: 'bills', name: 'Bills & Utilities', sortOrder: 1),
  Category(id: 'transport', name: 'Transportation', sortOrder: 2),
  Category(id: 'education', name: 'Education', sortOrder: 3),
  Category(id: 'leisure', name: 'Leisure', sortOrder: 4),
  Category(id: 'shopping', name: 'Shopping', sortOrder: 5),
  Category(id: 'health', name: 'Health', sortOrder: 6),
];

final Map<String, String> kSeedCategoryNames = {
  for (final c in kSeedExpenseCategories) c.id: c.name,
};
