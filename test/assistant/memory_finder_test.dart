import 'package:athena/core/new_id.dart';
import 'package:athena/features/assistant/domain/athena_store.dart';
import 'package:athena/features/assistant/domain/memory_finder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<String> found(String message, {String partner = 'Andrea'}) => [
    for (final f in findMemories(message, partnerName: partner).facts)
      '${f.about.name}: ${f.text}',
  ];

  test('keeps what it is asked to remember', () {
    expect(found('Remember that my payday is the 15th.'), [
      'me: My payday is the 15th',
    ]);
    expect(found('hi Athena, please remember we split rent equally'), [
      'me: We split rent equally',
    ]);
    expect(found("Don\u2019t forget that Andrea\u2019s birthday is May 5"), [
      "partner: Andrea's birthday is May 5",
    ]);
    expect(found('Tandaan mo na my asawa loves coffee'), [
      'partner: My asawa loves coffee',
    ]);
  });

  test('keeps plain facts about the user and the partner', () {
    for (final (message, fact) in [
      ('My salary is 30,000.50 a month', 'me: My salary is 30,000.50 a month'),
      ("I'm saving for a car!", "me: I'm saving for a car"),
      ('btw I work as a nurse', 'me: I work as a nurse'),
      ('We have two kids', 'me: We have two kids'),
      ('my favorite food is ramen', 'me: My favorite food is ramen'),
      ('My wife loves coffee', 'partner: My wife loves coffee'),
      (
        "My partner's payday is the 30th",
        "partner: My partner's payday is the 30th",
      ),
      ('Andrea works from home', 'partner: Andrea works from home'),
    ]) {
      expect(found(message), [fact], reason: message);
    }
  });

  test('leaves questions, reminders and small talk alone', () {
    for (final message in [
      'hi',
      'How much did I spend?',
      'Do you remember my payday?',
      'Remember when we saved 5,000?',
      'Remember to pay the rent',
      'remember it',
      'My salary is 30,000, how much can I save?',
      'I love it',
      'I like that idea',
      'I need help with my budget',
      'My budget is too small',
      'Can Andrea see this?',
      'Andrea and I went out',
      'My partner',
      '',
    ]) {
      expect(found(message), isEmpty, reason: message);
    }
    // Without a partner in the app, a name means nothing.
    expect(found('Andrea works from home', partner: ''), isEmpty);
  });

  test('a fact and a question in one message', () {
    final both = findMemories('My payday is the 15th. How much can I save?');
    expect(both.facts.single.text, 'My payday is the 15th');
    expect(both.onlyThat, isFalse);
    expect(findMemories('Remember my payday is the 15th').onlyThat, isTrue);
    // A plain statement still gets a real answer.
    expect(findMemories('My payday is the 15th').onlyThat, isFalse);
  });

  test('long facts are cut to fit the database', () {
    final fact = findMemories('Remember that ${'word ' * 100}').facts.single;
    expect(fact.text.length, lessThanOrEqualTo(AthenaMemory.maxLength));
  });

  test('the same subject is recognised', () {
    expect(memorySubject('My payday is the 15th'), 'my payday');
    expect(
      memorySubject('My payday is the 30th'),
      memorySubject('my payday is Friday'),
    );
    expect(memorySubject('We split rent equally'), isNull);
  });

  test('ids are version 4 UUIDs, and differ', () {
    final ids = {for (var i = 0; i < 200; i++) newId()};
    expect(ids, hasLength(200));
    final uuid = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    expect(ids.every(uuid.hasMatch), isTrue);
  });
}
