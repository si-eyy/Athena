/// Athena's pixel art. One entry per state.
///
/// stopHand and speechPointing reuse other files until dedicated art exists.
/// TODO(design): confirm the mapping, and add separate stop_hand and
/// speech_pointing art if you want them.
enum AthenaArt {
  wave('wave'),
  tablet('tablet'),
  pointingUi('pointing_ui'),
  coin('coin'),
  chartPaper('chart_paper'),
  alertWarning('alert_warning'),
  ideaPaper('idea_paper'),
  piggyHappy('piggy_happy'),
  trophyConfetti('trophy_confetti'),

  /// Fallback: same file as alertWarning (she holds up a hand).
  stopHand('alert_warning'),

  /// Fallback: same file as pointingUi.
  speechPointing('pointing_ui'),

  /// Small walking sprite for the onboarding progress bar.
  walk('walk'),

  /// Arms crossed with music notes. Not used by any screen yet.
  idle('idle');

  const AthenaArt(this.file);

  final String file;

  String get assetPath => 'assets/athena/$file.png';
}
