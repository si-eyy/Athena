import 'package:athena/core/athena/athena_art.dart';
import 'package:athena/shared/widgets/tour_mark.dart';
import 'package:flutter/foundation.dart';

/// What Athena needs to know to say the right thing.
@immutable
class TourFacts {
  const TourFacts({
    this.name = '',
    this.hasPartner = false,
    this.hasMoney = false,
    this.added = false,
  });

  final String name;
  final bool hasPartner;

  /// There is income already: a tour taken again from Profile.
  final bool hasMoney;

  /// Something was added with + during this tour.
  final bool added;
}

/// The parts of the tour, shown above what Athena says.
enum TourPart {
  home('Home'),
  wallet('Wallet'),
  statistics('Statistics'),
  partner('Partner'),
  profile('Profile'),
  athena('Athena AI');

  const TourPart(this.label);

  final String label;
}

/// What tapping the sharp part does. Everything but [next] is the real thing:
/// the tour waits, and goes on when you come back.
enum TourAction { next, add, openProfile, partner, chat }

/// A small example inside the bubble, for what a new user cannot see yet.
enum TourDemo { invite, sharing }

@immutable
class TourStop {
  const TourStop({
    required this.part,
    required this.art,
    required this.say,
    this.tab,
    this.spot,
    this.inside = false,
    this.action = TourAction.next,
    this.demo,
    this.soloOnly = false,
  });

  final TourPart part;

  /// The tab it is on: Home, Wallet, Statistics, Profile. Null stays put.
  final int? tab;

  /// What stays sharp; null for only Athena.
  final TourSpot? spot;

  /// A button shown inside Athena's frame, as in the Figma tutorial. Others
  /// are cards, with Athena under or above them.
  final bool inside;

  final AthenaArt art;
  final String Function(TourFacts) say;
  final TourAction action;
  final TourDemo? demo;

  /// Left out once you have a partner.
  final bool soloOnly;
}

/// Athena's words. The first, "financial buddy" and "+ to add a partner"
/// lines are the ones in the Figma tutorial frames.
abstract final class TourCopy {
  static String _hello(TourFacts f) =>
      f.name.isEmpty ? 'Hello!' : 'Hello ${f.name}!';

  static String add(TourFacts f) => f.hasMoney
      ? '${_hello(f)} Tap + to add income, an expense or a budget.'
      : "${_hello(f)} Let's add your first balance. Tap + to add.";

  static String balance(TourFacts f) =>
      "${f.added ? "Nice, it's saved! " : ''}Your total balance is your "
      "savings. What you don't spend joins it when the day, week or month "
      'ends.';

  static String figures(TourFacts f) =>
      "What came in, what went out, and Balance: what's left of your budget. "
      "Tap it to set one. If it runs low, you'll see it on my face.";

  static String days(TourFacts f) =>
      'Each day shows what you spent. Tap a day to see where it went.';

  static String shortcuts(TourFacts f) =>
      'Savings opens your goals. Beside it is the next bill you need to pay.';

  static String spending(TourFacts f) =>
      'Here you see where your money goes this month, by category.';

  static String recent(TourFacts f) =>
      'Your latest entries. Tap one to change or delete it.';

  static String toPay(TourFacts f) =>
      'This is your Wallet. Put your bills under To Pay, and tick Paid when '
      "one's done.";

  static String goals(TourFacts f) =>
      'Saving for something? Add a goal here, then tap it to put money in.';

  static String periods(TourFacts f) =>
      'In Statistics you see your spending by day, by week or by month.';

  static String calendar(TourFacts f) =>
      'Want to look back? Tap any day and everything below follows it.';

  static String breakdown(TourFacts f) =>
      "This sets your spending against your budget. Get close to it and I'll "
      'warn you right away.';

  static String profileTab(TourFacts f) => f.hasPartner
      ? 'Now, your financial buddy. Tap Profile to see your partner.'
      : "Nice! Now, let's add your financial buddy. Tap Profile to add your "
            'partner.';

  static String partner(TourFacts f) => f.hasPartner
      ? "Here's your financial buddy. Tap the picture to see your household."
      : "Let's add your financial buddy. Tap + to add a partner.";

  static String invite(TourFacts f) =>
      'You have an invitation code. Send it to your partner. They tap Join '
      'with code and type it in.';

  static String sharing(TourFacts f) =>
      "${f.hasPartner ? 'Tick' : 'Once they join, tick'} Share with partner "
      'on anything for both of you. Our spending adds it all up.';

  static String account(TourFacts f) =>
      'This part is you. Tap your picture, name or password to change it.';

  static String preferences(TourFacts f) =>
      'Dark Mode is here. Forgot something? Take this tour again any time.';

  static String athenaAi(TourFacts f) =>
      "And this is me! Tap here to ask about your money. I'll remember our "
      'chats.';

  static String done(TourFacts f) =>
      "That's everything${f.name.isEmpty ? '' : ', ${f.name}'}! I'm right here "
      'when you need me.';
}

/// Every stop, in order. The last one closes the tour and has no number.
const List<TourStop> tourStops = [
  TourStop(
    part: TourPart.home,
    tab: 0,
    spot: TourSpot.add,
    inside: true,
    art: AthenaArt.coin,
    say: TourCopy.add,
    action: TourAction.add,
  ),
  TourStop(
    part: TourPart.home,
    tab: 0,
    spot: TourSpot.balance,
    art: AthenaArt.tablet,
    say: TourCopy.balance,
  ),
  TourStop(
    part: TourPart.home,
    tab: 0,
    spot: TourSpot.figures,
    art: AthenaArt.chartPaper,
    say: TourCopy.figures,
  ),
  TourStop(
    part: TourPart.home,
    tab: 0,
    spot: TourSpot.days,
    art: AthenaArt.wave,
    say: TourCopy.days,
  ),
  TourStop(
    part: TourPart.home,
    tab: 0,
    spot: TourSpot.shortcuts,
    art: AthenaArt.piggyHappy,
    say: TourCopy.shortcuts,
  ),
  TourStop(
    part: TourPart.home,
    tab: 0,
    spot: TourSpot.spending,
    art: AthenaArt.chartPaper,
    say: TourCopy.spending,
  ),
  TourStop(
    part: TourPart.home,
    tab: 0,
    spot: TourSpot.recent,
    art: AthenaArt.ideaPaper,
    say: TourCopy.recent,
  ),
  TourStop(
    part: TourPart.wallet,
    tab: 1,
    spot: TourSpot.toPay,
    art: AthenaArt.coin,
    say: TourCopy.toPay,
  ),
  TourStop(
    part: TourPart.wallet,
    tab: 1,
    spot: TourSpot.goals,
    art: AthenaArt.piggyHappy,
    say: TourCopy.goals,
  ),
  TourStop(
    part: TourPart.statistics,
    tab: 2,
    spot: TourSpot.periods,
    art: AthenaArt.tablet,
    say: TourCopy.periods,
  ),
  TourStop(
    part: TourPart.statistics,
    tab: 2,
    spot: TourSpot.calendar,
    art: AthenaArt.ideaPaper,
    say: TourCopy.calendar,
  ),
  TourStop(
    part: TourPart.statistics,
    tab: 2,
    spot: TourSpot.breakdown,
    art: AthenaArt.alertWarning,
    say: TourCopy.breakdown,
  ),
  TourStop(
    part: TourPart.partner,
    tab: 2,
    spot: TourSpot.profileTab,
    inside: true,
    art: AthenaArt.piggyHappy,
    say: TourCopy.profileTab,
    action: TourAction.openProfile,
  ),
  TourStop(
    part: TourPart.partner,
    tab: 3,
    spot: TourSpot.partner,
    inside: true,
    art: AthenaArt.trophyConfetti,
    say: TourCopy.partner,
    action: TourAction.partner,
  ),
  TourStop(
    part: TourPart.partner,
    tab: 3,
    art: AthenaArt.tablet,
    say: TourCopy.invite,
    demo: TourDemo.invite,
    soloOnly: true,
  ),
  TourStop(
    part: TourPart.partner,
    tab: 3,
    art: AthenaArt.piggyHappy,
    say: TourCopy.sharing,
    demo: TourDemo.sharing,
  ),
  TourStop(
    part: TourPart.profile,
    tab: 3,
    spot: TourSpot.account,
    art: AthenaArt.tablet,
    say: TourCopy.account,
  ),
  TourStop(
    part: TourPart.profile,
    tab: 3,
    spot: TourSpot.preferences,
    art: AthenaArt.ideaPaper,
    say: TourCopy.preferences,
  ),
  TourStop(
    part: TourPart.athena,
    tab: 3,
    spot: TourSpot.athenaAi,
    inside: true,
    art: AthenaArt.wave,
    say: TourCopy.athenaAi,
    action: TourAction.chat,
  ),
  TourStop(
    part: TourPart.athena,
    tab: 0,
    art: AthenaArt.trophyConfetti,
    say: TourCopy.done,
  ),
];
