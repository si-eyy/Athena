import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/assistant/domain/athena_store.dart';
import 'package:athena/features/assistant/domain/chat_context.dart';
import 'package:flutter_test/flutter_test.dart';

import '../engine/helpers.dart';

const _names = {'food': 'Food & Dining', 'bills': 'Bills & Utilities'};

void main() {
  group('budget context', () {
    test('an empty month says so plainly', () {
      final text = chatBudgetContext(
        summary: homeSummary(data(), Scope.mine),
        currency: kPhp,
        categoryNames: _names,
        today: d('2026-10-18'),
      );
      expect(
        text,
        'Household: budgets alone\n'
        'Currency: PHP (₱)\n'
        'Today: 2026-10-18\n'
        'This month (October 2026): income ₱0, spent ₱0, left ₱0\n'
        'Monthly budget: not set',
      );
    });

    test('totals, budget, categories, next bill and goals', () {
      final engine = data(
        income: [entry('i', 5000000)],
        expenses: [
          entry('e1', 1200000),
          entry('e2', 300000, cat: 'bills'),
        ],
        budgets: [budget('b', 2000000, PeriodType.monthly)],
        toPay: [
          ToPayItem(
            id: 't',
            ownerId: 'me',
            name: 'Electricity',
            amount: const Money(250000),
            dueDate: d('2026-10-25'),
            visibility: RowVisibility.private,
          ),
        ],
        goals: [
          const Goal(
            id: 'g',
            ownerId: 'me',
            name: 'Trip',
            target: Money(1000000),
            visibility: RowVisibility.private,
          ),
        ],
      );
      final text = chatBudgetContext(
        summary: homeSummary(engine, Scope.mine),
        currency: kPhp,
        categoryNames: _names,
        today: d('2026-10-18'),
        name: ' Charles ',
        hasPartner: true,
      );
      expect(text, contains('Name: Charles\n'));
      expect(text, contains('Household: budgets together with a partner'));
      expect(text, contains('income ₱50,000, spent ₱15,000, left ₱35,000'));
      expect(text, contains('Monthly budget: ₱15,000 of ₱20,000 used (75%)'));
      expect(
        text,
        contains(
          'Spending by category this month: Food & Dining ₱12,000 (80%), '
          'Bills & Utilities ₱3,000 (20%)',
        ),
      );
      expect(text, contains('Next bill: Electricity ₱2,500 due 2026-10-25'));
      expect(text, contains('Unpaid bills in total: ₱2,500'));
      expect(text, contains('Savings goals: Trip ₱0 of ₱10,000 (0%)'));
      // Totals only: no single transaction ids or amounts beyond them.
      expect(text, isNot(contains('e1')));
    });

    test('the partner, what each spent together, and what she was told', () {
      AthenaMemory fact(int i, MemoryAbout about, String text) => AthenaMemory(
        id: '$i',
        about: about,
        text: text,
        createdAt: DateTime.utc(2026, 1, i),
      );
      String context(List<AthenaMemory> memories) => chatBudgetContext(
        summary: homeSummary(data(), Scope.ours),
        currency: kPhp,
        categoryNames: _names,
        today: d('2026-10-18'),
        name: 'Charles',
        hasPartner: true,
        partnerName: 'Andrea',
        together: const [
          (name: 'Charles', spent: Money(120000)),
          (name: 'Andrea', spent: Money(80000)),
        ],
        memories: memories,
      );
      final text = context([
        fact(1, MemoryAbout.me, 'My payday is the 15th'),
        fact(2, MemoryAbout.partner, 'Andrea loves coffee'),
        fact(3, MemoryAbout.me, "I'm saving for a car"),
      ]);
      expect(
        text,
        contains('Household: budgets together with a partner, Andrea\n'),
      );
      expect(
        text,
        endsWith(
          'Shared spending this month: Charles ₱1,200, Andrea ₱800\n'
          'The user told you about themself:\n'
          '- My payday is the 15th\n'
          "- I'm saving for a car\n"
          'The user told you about their partner:\n'
          '- Andrea loves coffee',
        ),
      );

      // More than fits: the newest ones stay, and the size is limited.
      final many = context([
        for (var i = 1; i <= 28; i++)
          fact(i, MemoryAbout.me, 'fact $i ${'x' * 150}'),
      ]);
      expect(many, contains('fact 28 '));
      expect(many, isNot(contains('fact 1 ')));
      expect(many.length, lessThan(kChatContextMemory + 500));
    });
  });
}
