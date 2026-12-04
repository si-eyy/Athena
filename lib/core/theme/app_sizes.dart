/// Component dimensions. Nothing in a screen should hard-code these.
abstract final class AppSizes {
  static const double buttonHeight = 48;
  static const double buttonHeightCompact = 40;
  static const double fieldHeight = 48;
  static const double keypadKeyHeight = 48;
  static const double segmentHeight = 36;
  static const double navItem = 44;
  static const double progressThick = 10;
  static const double progressThin = 4;
  static const double dragHandleWidth = 40;
  static const double dragHandleHeight = 4;
  static const double glassBlur = 12;
  static const double dot = 8;
  static const double outlineWidth = 1.5;
  static const double disabledOpacity = 0.5;
  static const double donutSize = 160;
  static const double donutThickness = 22;

  /// Cards narrower than this stack the donut above its legend.
  static const double compactCardWidth = 340;

  // Athena components
  static const double progressSprite = 32;
  static const double segmentBar = 6;
  static const double bannerArtHeight = 120;
  static const double bannerOverhang = 24;
  static const double bannerMinHeight = 96;
  static const double bannerArtWidth = 100;
  static const double bubbleTail = 10;
  static const double tutorialArt = 88;

  /// Bottom space so scrolling content clears the floating nav pill.
  static const double navClearance = 104;

  static const double splashIcon = 96;
}
