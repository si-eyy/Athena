import 'package:athena/core/athena/athena_art.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:flutter/services.dart';

/// Every notification Athena speaks in. Each one has its own avatar file,
/// `assets/athena/avatar_<file>.png`, with 2.0x and 3.0x versions in
/// `assets/athena/2.0x/` and `assets/athena/3.0x/` like the other art.
///
/// The file is a scene like the other art: her figure on a transparent
/// background, standing in the notice banner. Until it is added, [fallback],
/// one of the existing scene images, stands in. Drop the PNG into assets/athena and it is used
/// on the next run: no code change needed.
enum AthenaNotice {
  // Statistics status banner, one per budget status.
  overspending('overspending', AthenaArt.alertWarning, 0.2, -0.5),
  gettingClose('getting_close', AthenaArt.chartPaper, -0.05, -0.45),
  onTrack('on_track', AthenaArt.piggyHappy, 0, -0.55),
  noBudget('no_budget', AthenaArt.ideaPaper, -0.15, -0.45),

  // Home greeting.
  hello('hello', AthenaArt.wave, 0, -0.5),
  partnerJoined('partner_joined', AthenaArt.trophyConfetti, 0, -0.45),

  // Wallet messages.
  billPaid('bill_paid', AthenaArt.coin, 0, -0.5),
  billDue('bill_due', AthenaArt.tablet, 0, -0.5),
  goalReached('goal_reached', AthenaArt.trophyConfetti, 0, -0.45),
  offline('offline', AthenaArt.idle, 0, -0.5),
  notAllowed('not_allowed', AthenaArt.stopHand, 0.2, -0.5),
  error('error', AthenaArt.alertWarning, 0.2, -0.5);

  const AthenaNotice(this.file, this.fallback, this.faceX, this.faceY);

  /// File name without the extension.
  final String file;

  /// Scene image used while [file] does not exist.
  final AthenaArt fallback;

  /// Where her face sits in [fallback], as an [Alignment] (-1 to 1), for
  /// the small round avatar.
  final double faceX;
  final double faceY;

  String get assetPath => 'assets/athena/avatar_$file.png';

  /// The notice for a budget status.
  static AthenaNotice forStatus(BudgetStatus status) => switch (status) {
    BudgetStatus.overspending => overspending,
    BudgetStatus.gettingClose => gettingClose,
    BudgetStatus.onTrack => onTrack,
    BudgetStatus.noBudget => noBudget,
  };
}

/// Athena's moving actions in the chat and on Home. Each is a set of frames,
/// `assets/athena/chat_<action>_<n>.png`, played in order at [fps].
enum AthenaAction {
  /// Standing, breathing, blinking: loops while nothing happens. Slow, so
  /// she blinks about every three seconds.
  idle(3),

  /// Hello: plays once when the chat opens.
  wave(8),

  /// Speaking: plays a few times when her answer appears.
  talk(8),

  /// Pondering: loops while she works on an answer; the dots appear one
  /// by one, then the lightbulb.
  think(4),

  /// Little money left: a hand on her chin and a drop of sweat.
  worried(3),

  /// No money left: her head low, and a tear.
  sad(2);

  const AthenaAction(this.fps);

  /// Frames a second.
  final int fps;
}

/// Which avatar files are bundled, read once from the asset manifest so a
/// missing file never causes a failed load.
abstract final class AthenaAvatars {
  static Set<String>? _bundled;
  static Future<void>? _loading;

  static final _actionFrame = RegExp(
    r'^assets/athena/chat_(idle|wave|talk|think|worried|sad)_(\d+)\.png$',
  );

  static Map<AthenaAction, List<String>> _frames = const {};

  /// An action's animation frames in order, such as
  /// `assets/athena/chat_wave_1.png`, `chat_wave_2.png`. Empty until they
  /// are added; Athena then shows still art instead.
  static List<String> framesFor(AthenaAction action) =>
      _frames[action] ?? const [];

  /// The avatar files found so far; empty until [load] completes.
  static bool has(AthenaNotice notice) =>
      _bundled?.contains(notice.assetPath) ?? false;

  /// The notice's own file when bundled, otherwise its stand-in art.
  static String pathFor(AthenaNotice notice) =>
      has(notice) ? notice.assetPath : notice.fallback.assetPath;

  /// Reads the manifest. Safe to call more than once.
  static Future<void> load([AssetBundle? bundle]) {
    return _loading ??= () async {
      try {
        final manifest = await AssetManifest.loadFromAssetBundle(
          bundle ?? rootBundle,
        );
        final assets = manifest.listAssets();
        _bundled = assets
            .where((a) => a.startsWith('assets/athena/avatar_'))
            .toSet();
        final found = <AthenaAction, Map<int, String>>{};
        for (final a in assets) {
          final m = _actionFrame.firstMatch(a);
          if (m == null) continue;
          final action = AthenaAction.values.byName(m.group(1)!);
          (found[action] ??= {})[int.parse(m.group(2)!)] = a;
        }
        _frames = {
          for (final e in found.entries)
            e.key: [for (final n in e.value.keys.toList()..sort()) e.value[n]!],
        };
      } on Object {
        _bundled = const {};
      }
    }();
  }
}
