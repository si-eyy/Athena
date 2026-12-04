import 'package:athena/core/athena/athena_art.dart';
import 'package:athena/core/engine/engine.dart';

enum AthenaMood { intro, guiding, onTrack, gettingClose, overspending }

/// What Athena looks like and which message she uses for a status.
class AthenaPresentation {
  const AthenaPresentation({
    required this.mood,
    required this.art,
    required this.messageKey,
  });

  final AthenaMood mood;
  final AthenaArt art;

  /// Matches `AthenaMessageRef.key` from the engine.
  final String messageKey;
}

/// Maps the engine's budget status to Athena's mood, art and message key.
/// TODO(design): confirm the art for gettingClose and noBudget.
AthenaPresentation athenaFor(BudgetStatus status) {
  switch (status) {
    case BudgetStatus.noBudget:
      return const AthenaPresentation(
        mood: AthenaMood.guiding,
        art: AthenaArt.ideaPaper,
        messageKey: 'athena.noBudget',
      );
    case BudgetStatus.onTrack:
      return const AthenaPresentation(
        mood: AthenaMood.onTrack,
        art: AthenaArt.piggyHappy,
        messageKey: 'athena.onTrack',
      );
    case BudgetStatus.gettingClose:
      return const AthenaPresentation(
        mood: AthenaMood.gettingClose,
        art: AthenaArt.chartPaper,
        messageKey: 'athena.gettingClose',
      );
    case BudgetStatus.overspending:
      return const AthenaPresentation(
        mood: AthenaMood.overspending,
        art: AthenaArt.stopHand,
        messageKey: 'athena.overspending',
      );
  }
}
