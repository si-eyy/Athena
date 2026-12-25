import 'package:athena/features/assistant/domain/athena_store.dart';

/// What a message tells Athena about the user or their partner.
class FoundMemories {
  const FoundMemories(this.facts, {this.onlyThat = false});

  final List<({MemoryAbout about, String text})> facts;

  /// The whole message was "remember that...": there is nothing to answer.
  final bool onlyThat;
}

/// Finds facts worth keeping in [message]: anything after "remember that",
/// and a few plain statements such as "my payday is the 15th", "I'm saving
/// for a car" or "my wife loves coffee". Fixed patterns rather than the AI,
/// which is too small to do this reliably. Questions are never kept.
FoundMemories findMemories(String message, {String partnerName = ''}) {
  final partner = _partnerPattern(partnerName);
  final facts = <({MemoryAbout about, String text})>[];
  var rest = false;
  for (final part in message.replaceAll('\u2019', "'").split(_sentenceEnd)) {
    final sentence = part
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .replaceFirst(_opening, '');
    if (sentence.isEmpty) continue;
    final asked = _remember.firstMatch(sentence);
    final fact = _tidy(asked == null ? sentence : asked.group(1)!);
    final keep =
        !sentence.endsWith('?') &&
        fact.length >= 3 &&
        (asked != null ||
            _aboutMe.any((p) => p.hasMatch(fact)) ||
            _isAboutPartner(fact, partner));
    if (!keep) {
      rest = true;
      continue;
    }
    if (asked == null) rest = true;
    facts.add((
      about: partner.hasMatch(fact) ? MemoryAbout.partner : MemoryAbout.me,
      text: fact,
    ));
  }
  return FoundMemories(facts, onlyThat: facts.isNotEmpty && !rest);
}

/// "My payday is the 15th" replaces "My payday is the 30th": both are about
/// the same thing. Null when a fact has no such subject.
String? memorySubject(String fact) =>
    _subject.firstMatch(fact.toLowerCase())?.group(1);

final _sentenceEnd = RegExp(r'(?<=[.!?])\s+|\n+');

/// "Hi Athena, by the way..."
final _opening = RegExp(
  r"^(?:(?:hi|hey|hello|ok|okay|athena|by the way|btw|fyi|also|and|so|please|"
  r'pls)\b[,!:]?\s*)+',
  caseSensitive: false,
);

/// "Remember that..." but not "remember to pay the rent" (a reminder) or
/// "remember when".
final _remember = RegExp(
  r"^(?:remember|don't forget|keep in mind|take note|note that|tandaan mo)"
  r'(?: that| na)?[,:]?\s+'
  r'(?!(?:to|when|how|what|where|why|who|me|this|it|that)\b)(.+)$',
  caseSensitive: false,
);

final _subject = RegExp(r"^(my [\w' ]{2,40}?) (?:is|are|falls|comes)\b");

const _partnerWords =
    r'partner|wife|husband|hubby|spouse|girlfriend|boyfriend|gf|bf|'
    r'fianc(?:e|ee|\u00e9|\u00e9e)|asawa|jowa';

RegExp _partnerPattern(String name) {
  final first = name.trim().split(' ').first;
  final named = first.length < 2 ? '' : '|${RegExp.escape(first)}';
  return RegExp(
    "^(?:my (?:$_partnerWords)$named)(?:'s)?(?= |\$)",
    caseSensitive: false,
  );
}

/// The partner, then something that is so: "my wife loves coffee", "my
/// partner's birthday is in May".
bool _isAboutPartner(String fact, RegExp partner) {
  final who = partner.firstMatch(fact);
  if (who == null) return false;
  return _partnerSays.hasMatch(fact.substring(who.end));
}

final _partnerSays = RegExp(
  r"^(?: [\w']+){0,3} (?:is|are|works|earns|gets paid|likes|loves|hates|"
  r'dislikes|prefers|enjoys|wants|has|lives|studies)\b',
  caseSensitive: false,
);

final _aboutMe = [
  for (final p in [
    // Whatever "my ..." is that matters for a budget.
    r'my (?:\w+ )?(?:name|nickname|birthday|age|job|work|salary|sweldo|pay|'
        r'payday|income|allowance|rent|goal|dream|hobby|hobbies|priority) '
        r'(?:is|are|falls|comes)\b',
    r'my favou?rite (?:\w+ ){1,3}(?:is|are)\b',
    'call me \\w+',
    r'i (?:work|live|study) (?:as|at|in|for|from|with)\b',
    r'i (?:get paid|earn)\b',
    r"(?:i'm|i am|we're|we are) (?:saving|paying off|married|engaged|"
        r'a student|a freelancer|self-employed|unemployed|between jobs)\b',
    r'i (?:really )?(?:like|love|hate|dislike|prefer|enjoy) '
        r'(?!(?:it|that|this|these|those|you|your|how|when|the idea)\b)',
    r'(?:i|we) have (?:a|an|one|two|three|four|five|\d+) (?:kid|child|'
        r'children|baby|son|daughter|dog|cat|car|loan)',
  ])
    RegExp('^(?:$p)', caseSensitive: false),
];

/// Starts with a capital, without the full stop, and not too long.
String _tidy(String fact) {
  var text = fact.trim().replaceFirst(RegExp(r'[.!\s]+$'), '');
  if (text.length > AthenaMemory.maxLength) {
    text = text.substring(0, AthenaMemory.maxLength).trimRight();
  }
  return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}
