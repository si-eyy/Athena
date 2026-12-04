import 'package:athena/core/engine/engine.dart';

/// Athena's message templates. Placeholders: {name} {pct} {spent} {budget}
/// {left} {over} {period}. Figures come from the engine's AthenaMessageRef.
/// TODO: move to ARB files when l10n is set up.
abstract final class AthenaCopy {
  static const Map<String, String> templates = {
    'athena.onTrack':
        "Great job! You've used {pct} of your {period} plan. "
        'Still {left} left to spend wisely.',
    'athena.overspending':
        "Careful, {name}! You've already spent {pct} of your {period} "
        "budget: {spent} out of {budget}. Let's slow down to stay on track.",
    // TODO(design): new copy, confirm.
    'athena.gettingClose':
        "Heads up, {name}! You've used {pct} of your {period} budget. "
        "Only {left} left, so let's pace ourselves.",
    // TODO(design): new copy, confirm.
    'athena.noBudget':
        "Let's set a budget, {name}! Add one and I'll help you stay on track.",
  };

  /// Fills a template from the engine's reference. [period] is the word for
  /// the period, such as `daily`, `weekly` or `monthly`.
  static String render(
    AthenaMessageRef ref, {
    required String name,
    required Currency currency,
    required String period,
  }) {
    final values = <String, String>{
      'name': name,
      'pct': displayPercent(ref.pctBps),
      'spent': ref.spent.format(currency, showFraction: false),
      'budget': ref.budget.format(currency, showFraction: false),
      'left': ref.left.format(currency, showFraction: false),
      'over': ref.over.format(currency, showFraction: false),
      'period': period,
    };
    var text = templates[ref.key] ?? '';
    values.forEach((k, v) => text = text.replaceAll('{$k}', v));
    return text;
  }

  // Tutorial copy from the spec. TODO(design): add the rest from the
  // Home Tutorial and Profile Tuts frames.
  static String addFirstBalance(String name) =>
      "Hello $name! Let's add your first balance. Click + to add.";

  static const String addPartner =
      "Let's add your financial buddy. Click + to add partner.";
}
