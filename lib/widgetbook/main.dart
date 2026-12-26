// Widgetbook is a dev dependency: this entry point is not part of the app.
// ignore_for_file: depend_on_referenced_packages

import 'package:athena/core/athena/athena_art.dart';
import 'package:athena/core/athena/athena_copy.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_spacing.dart';
import 'package:athena/core/theme/app_text_styles.dart';
import 'package:athena/core/theme/app_theme.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/tour/application/tour_stops.dart';
import 'package:athena/features/tour/presentation/tour_guide.dart';
import 'package:athena/shared/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:widgetbook/widgetbook.dart';

void main() => runApp(const AthenaWidgetbook());

/// Backdrop for previews. Use [blue] for components that sit on the header.
class _Stage extends StatelessWidget {
  const _Stage({required this.child, this.blue = false});

  final Widget child;
  final bool blue;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: double.infinity,
      height: double.infinity,
      alignment: Alignment.topCenter,
      decoration: blue
          ? BoxDecoration(gradient: t.headerGradient)
          : BoxDecoration(color: t.pageBottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: child,
        ),
      ),
    );
  }
}

// Preview data only. Invented numbers, not from the Figma frames.
const _previewCats = [
  Category(id: 'food', name: 'Food & Dining', sortOrder: 0),
  Category(id: 'bills', name: 'Bills & Utilities', sortOrder: 1),
  Category(id: 'transport', name: 'Transportation', sortOrder: 2),
  Category(id: 'education', name: 'Education', sortOrder: 3),
  Category(id: 'leisure', name: 'Leisure', sortOrder: 4),
  Category(id: 'shopping', name: 'Shopping', sortOrder: 5),
  Category(id: 'health', name: 'Health', sortOrder: 6),
];

final Map<String, String> _previewNames = {
  for (final c in _previewCats) c.id: c.name,
};

LedgerEntry _entry(String id, int minor, String cat) => LedgerEntry(
  id: id,
  ownerId: 'me',
  categoryId: cat,
  amount: Money(minor),
  date: const CalendarDate(2026, 10, 12),
  visibility: RowVisibility.private,
);

List<CategoryTotal> _previewCategories() => categoryBreakdown([
  _entry('a', 31250, 'food'),
  _entry('b', 18000, 'bills'),
  _entry('c', 9500, 'transport'),
  _entry('d', 5000, 'leisure'),
  _entry('e', 1250, 'health'),
], _previewCats);

Widget _gap() => const SizedBox(height: AppSpacing.md);

class AthenaWidgetbook extends StatelessWidget {
  const AthenaWidgetbook({super.key});

  @override
  Widget build(BuildContext context) {
    return Widgetbook.material(
      addons: [
        MaterialThemeAddon(
          themes: [
            WidgetbookTheme(name: 'Light', data: AppTheme.light()),
            WidgetbookTheme(name: 'Dark', data: AppTheme.dark()),
          ],
        ),
      ],
      directories: [
        WidgetbookComponent(
          name: 'Buttons',
          useCases: [
            WidgetbookUseCase(
              name: 'All',
              builder: (context) => _Stage(
                child: Column(
                  children: [
                    PrimaryGradientButton(
                      label: "Let's Get Started",
                      onPressed: () {},
                    ),
                    _gap(),
                    const PrimaryGradientButton(
                      label: 'Disabled',
                      onPressed: null,
                    ),
                    _gap(),
                    PrimaryGradientButton(
                      label: 'Saving',
                      onPressed: () {},
                      loading: true,
                    ),
                    _gap(),
                    OutlineButton(label: 'Skip Tour', onPressed: () {}),
                    _gap(),
                    BlackButton(label: 'Continue', onPressed: () {}),
                    _gap(),
                    Align(
                      alignment: Alignment.centerRight,
                      child: BlackButton(
                        label: 'Pay Now',
                        onPressed: () {},
                        navy: true,
                        compact: true,
                        expand: false,
                      ),
                    ),
                    _gap(),
                    SocialButton(
                      label: 'Continue with Google',
                      icon: const Icon(Icons.g_mobiledata_rounded),
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        WidgetbookComponent(
          name: 'Cards and header',
          useCases: [
            WidgetbookUseCase(
              name: 'AppCard',
              builder: (context) => _Stage(
                child: AppCard(
                  child: Text(
                    'Monthly Spending',
                    style: AppTextStyles.cardTitle.copyWith(
                      color: context.tokens.onCard,
                    ),
                  ),
                ),
              ),
            ),
            WidgetbookUseCase(
              name: 'GlassCard on blue',
              builder: (context) => _Stage(
                blue: true,
                child: GlassCard(
                  child: Text(
                    'TOTAL BALANCE',
                    style: AppTextStyles.label.copyWith(
                      color: context.tokens.onGradient,
                    ),
                  ),
                ),
              ),
            ),
            WidgetbookUseCase(
              name: 'GradientHeader',
              builder: (context) => const SingleChildScrollView(
                child: GradientHeader(
                  title: 'Statistics',
                  child: SizedBox(height: 40),
                ),
              ),
            ),
          ],
        ),
        WidgetbookComponent(
          name: 'Inputs',
          useCases: [
            WidgetbookUseCase(
              name: 'Text fields',
              builder: (context) => const _Stage(
                child: Column(
                  children: [
                    AppTextField(hint: 'email@domain.com'),
                    SizedBox(height: AppSpacing.md),
                    AppTextField(
                      label: 'Display name',
                      hint: 'Enter your name here',
                    ),
                    SizedBox(height: AppSpacing.md),
                    AppTextField(hint: 'Enter your name here', outlined: true),
                    SizedBox(height: AppSpacing.md),
                    AppTextField(
                      label: 'Password',
                      obscureText: true,
                      errorText: 'Too short',
                    ),
                  ],
                ),
              ),
            ),
            WidgetbookUseCase(
              name: 'Dropdown',
              builder: (context) => _Stage(
                child: AppDropdown<String>(
                  label: 'Category',
                  hint: 'Please select a category',
                  onChanged: (_) {},
                  items: const [
                    DropdownMenuItem(
                      value: 'food',
                      child: Text('Food & Dining'),
                    ),
                    DropdownMenuItem(
                      value: 'bills',
                      child: Text('Bills & Utilities'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        WidgetbookComponent(
          name: 'Tabs',
          useCases: [
            WidgetbookUseCase(
              name: 'SegmentedTabs',
              builder: (context) => _Stage(blue: true, child: _SegmentedDemo()),
            ),
          ],
        ),
        WidgetbookComponent(
          name: 'Status and progress',
          useCases: [
            WidgetbookUseCase(
              name: 'StatusChip',
              builder: (context) => _Stage(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final s in BudgetStatus.values) ...[
                      StatusChip(status: s),
                      _gap(),
                      StatusChip(status: s, expand: true),
                      _gap(),
                    ],
                  ],
                ),
              ),
            ),
            WidgetbookUseCase(
              name: 'Progress bars',
              builder: (context) {
                final t = context.tokens;
                return _Stage(
                  child: Column(
                    children: [
                      LinearProgressBarThick(
                        fillBps: 0,
                        color: t.statusColor(BudgetStatus.noBudget),
                      ),
                      _gap(),
                      LinearProgressBarThick(
                        fillBps: 6500,
                        color: t.statusColor(BudgetStatus.onTrack),
                      ),
                      _gap(),
                      LinearProgressBarThick(
                        fillBps: 7765,
                        color: t.statusColor(BudgetStatus.gettingClose),
                      ),
                      _gap(),
                      LinearProgressBarThick(
                        fillBps: 10000,
                        color: t.statusColor(BudgetStatus.overspending),
                      ),
                      _gap(),
                      const LinearProgressBarThick(fillBps: 3000, height: 4),
                    ],
                  ),
                );
              },
            ),
            WidgetbookUseCase(
              name: 'LegendRow',
              builder: (context) => _Stage(
                child: AppCard(
                  child: Column(
                    children: [
                      for (var i = 0; i < 3; i++)
                        LegendRow(
                          color: context.tokens.categoryColor(i),
                          label: [
                            'Food & Dining',
                            'Bills & Utilities',
                            'Transportation',
                          ][i],
                          percentText: displayPercent([5000, 3000, 2000][i]),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        WidgetbookComponent(
          name: 'Charts and tiles',
          useCases: [
            WidgetbookUseCase(
              name: 'DonutChart',
              builder: (context) => _Stage(
                child: Column(
                  children: [
                    DonutChart(
                      categories: _previewCategories(),
                      centerValue: const Money(
                        65000,
                      ).format(kPhp, showFraction: false),
                      centerCaption: 'TOTAL',
                    ),
                    _gap(),
                    DonutChart(
                      categories: categoryBreakdown(const [], _previewCats),
                      centerValue: Money.zero.format(kPhp, showFraction: false),
                      centerCaption: 'TOTAL',
                    ),
                  ],
                ),
              ),
            ),
            WidgetbookUseCase(
              name: 'SpendSummaryCard',
              builder: (context) => _Stage(
                child: SpendSummaryCard(
                  title: 'Monthly Spending',
                  subtitle: 'Distribution',
                  badge: 'This Month',
                  categories: _previewCategories(),
                  categoryNames: _previewNames,
                  totalSpent: const Money(65000),
                  currency: kPhp,
                  centerCaption: 'Total Spent This Month',
                  footer: const LinearProgressBarThick(
                    fillBps: 4200,
                    height: 4,
                  ),
                ),
              ),
            ),
            WidgetbookUseCase(
              name: 'SpendSummaryCard (empty)',
              builder: (context) => _Stage(
                child: SpendSummaryCard(
                  title: 'Monthly Spending',
                  subtitle: 'Distribution',
                  badge: 'This Month',
                  categories: categoryBreakdown(const [], _previewCats),
                  categoryNames: _previewNames,
                  totalSpent: Money.zero,
                  currency: kPhp,
                  centerCaption: 'Total Spent This Month',
                  footer: const LinearProgressBarThick(fillBps: 0, height: 4),
                ),
              ),
            ),
            WidgetbookUseCase(
              name: 'TransactionTile',
              builder: (context) => _Stage(
                child: AppCard(
                  child: Column(
                    children: [
                      TransactionTile(
                        row: TransactionRow(
                          entry: _entry('x', 12345, 'food'),
                          isExpense: true,
                        ),
                        title: 'Food',
                        subtitle: 'Item \u2022 12 October, 2026',
                        currency: kPhp,
                        tinted: true,
                        showSign: true,
                      ),
                      _gap(),
                      TransactionTile(
                        row: TransactionRow(
                          entry: _entry('y', 50000, 'food'),
                          isExpense: false,
                        ),
                        title: 'Income',
                        subtitle: 'Item \u2022 12 October, 2026',
                        currency: kPhp,
                        tinted: true,
                        showSign: true,
                      ),
                      _gap(),
                      TransactionTile(
                        row: TransactionRow(
                          entry: _entry('z', 12345, 'food'),
                          isExpense: true,
                        ),
                        title: 'Food',
                        subtitle: 'Item \u2022 12 October, 2026',
                        currency: kPhp,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            WidgetbookUseCase(
              name: 'ToPayTile',
              builder: (context) => _Stage(child: AppCard(child: _ToPayDemo())),
            ),
            WidgetbookUseCase(
              name: 'GoalTile',
              builder: (context) => _Stage(
                child: AppCard(
                  child: Column(
                    children: [
                      GoalTile(
                        currency: kPhp,
                        progress: GoalProgress(
                          goal: const Goal(
                            id: 'g1',
                            ownerId: 'me',
                            name: 'New laptop',
                            target: Money(250000),
                            visibility: RowVisibility.private,
                          ),
                          current: const Money(100000),
                          remaining: const Money(150000),
                          progressBps: 4000,
                          completed: false,
                        ),
                      ),
                      GoalTile(
                        currency: kPhp,
                        progress: GoalProgress(
                          goal: const Goal(
                            id: 'g2',
                            ownerId: 'me',
                            name: 'Emergency fund',
                            target: Money(100000),
                            visibility: RowVisibility.private,
                          ),
                          current: const Money(100000),
                          remaining: Money.zero,
                          progressBps: 10000,
                          completed: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        WidgetbookComponent(
          name: 'Athena',
          useCases: [
            WidgetbookUseCase(
              name: 'Art gallery',
              builder: (context) => _Stage(
                child: Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: [
                    for (final a in AthenaArt.values)
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AthenaImage(art: a, width: 96, height: 96),
                          Text(
                            a.name,
                            style: AppTextStyles.caption.copyWith(
                              color: context.tokens.onCard,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            WidgetbookUseCase(
              name: 'AthenaBubble',
              builder: (context) => _Stage(
                blue: true,
                child: Column(
                  children: [
                    const AthenaBubble(
                      message:
                          "Hello Charles! Let's add your first balance. Tap + to add.",
                    ),
                    _gap(),
                    const AthenaBubble(message: 'No tail.', tailOnLeft: false),
                  ],
                ),
              ),
            ),
            WidgetbookUseCase(
              name: 'AthenaBanner (all statuses)',
              builder: (context) => _Stage(
                child: Column(
                  children: [
                    for (final r in _previewRefs()) ...[
                      AthenaBanner(
                        status: r.status,
                        message: AthenaCopy.render(
                          r,
                          name: 'Charles',
                          currency: kPhp,
                          period: 'daily',
                        ),
                      ),
                      _gap(),
                    ],
                  ],
                ),
              ),
            ),
            WidgetbookUseCase(
              name: 'ProgressSegmentsBar',
              builder: (context) => const _Stage(child: _StepDemo()),
            ),
            WidgetbookUseCase(
              name: 'TourGuide',
              builder: (context) => const _TutorialDemo(),
            ),
          ],
        ),
        WidgetbookComponent(
          name: 'Keypad and sheet',
          useCases: [
            WidgetbookUseCase(
              name: 'AmountKeypad',
              builder: (context) =>
                  const _Stage(blue: true, child: _KeypadDemo()),
            ),
            WidgetbookUseCase(
              name: 'AppBottomSheet',
              builder: (context) => _Stage(
                child: PrimaryGradientButton(
                  label: 'Open sheet',
                  onPressed: () => showAppBottomSheet<void>(
                    context,
                    builder: (_) => const SizedBox(height: 240),
                  ),
                ),
              ),
            ),
          ],
        ),
        WidgetbookComponent(
          name: 'Navigation',
          useCases: [
            WidgetbookUseCase(
              name: 'FloatingNavPill',
              builder: (context) => const _Stage(blue: true, child: _NavDemo()),
            ),
          ],
        ),
      ],
    );
  }
}

class _ToPayDemo extends StatefulWidget {
  @override
  State<_ToPayDemo> createState() => _ToPayDemoState();
}

class _ToPayDemoState extends State<_ToPayDemo> {
  var _paid = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ToPayTile(
          item: ToPayItem(
            id: 't1',
            ownerId: 'me',
            name: 'Electric bill',
            amount: const Money(120000),
            dueDate: const CalendarDate(2026, 10, 20),
            visibility: RowVisibility.private,
            paidAt: _paid ? DateTime.utc(2026, 10, 12) : null,
          ),
          currency: kPhp,
          checked: _paid,
          onChanged: (v) => setState(() => _paid = v),
        ),
        ToPayTile(
          item: const ToPayItem(
            id: 't2',
            ownerId: 'me',
            name: 'Dorm rent',
            amount: Money(500000),
            dueDate: CalendarDate(2026, 10, 1),
            visibility: RowVisibility.private,
          ),
          currency: kPhp,
          checked: false,
          isOverdue: true,
          onChanged: (_) {},
        ),
      ],
    );
  }
}

// Preview data only. Invented numbers.
AthenaMessageRef _ref(
  String key,
  BudgetStatus status,
  int pct,
  int spent,
  int budget,
) => AthenaMessageRef(
  key: key,
  memberId: 'me',
  status: status,
  pctBps: pct,
  spent: Money(spent),
  budget: Money(budget),
  left: budget > spent ? Money(budget - spent) : Money.zero,
  over: spent > budget ? Money(spent - budget) : Money.zero,
);

List<AthenaMessageRef> _previewRefs() => [
  _ref('athena.onTrack', BudgetStatus.onTrack, 4500, 18000, 40000),
  _ref('athena.gettingClose', BudgetStatus.gettingClose, 8250, 33000, 40000),
  _ref('athena.overspending', BudgetStatus.overspending, 11750, 47000, 40000),
  _ref('athena.noBudget', BudgetStatus.noBudget, 0, 0, 0),
];

class _StepDemo extends StatefulWidget {
  const _StepDemo();

  @override
  State<_StepDemo> createState() => _StepDemoState();
}

class _StepDemoState extends State<_StepDemo> {
  var _step = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ProgressSegmentsBar(filled: _step),
        _gap(),
        Row(
          children: [
            Expanded(
              child: OutlineButton(
                label: 'Back',
                onPressed: _step > 0 ? () => setState(() => _step--) : null,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: PrimaryGradientButton(
                label: 'Next',
                onPressed: _step < 8 ? () => setState(() => _step++) : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TutorialDemo extends StatefulWidget {
  const _TutorialDemo();

  @override
  State<_TutorialDemo> createState() => _TutorialDemoState();
}

class _TutorialDemoState extends State<_TutorialDemo> {
  TourTarget? _target;
  var _show = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _target = TourMark.find(TourSpot.add));
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Stack(
      children: [
        Positioned.fill(child: ColoredBox(color: t.pageBottom)),
        Align(
          alignment: Alignment.bottomRight,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: TourMark(
              TourSpot.add,
              radius: 28,
              child: SizedBox(
                width: 56,
                height: 56,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: t.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.add, color: t.onGradient),
                ),
              ),
            ),
          ),
        ),
        if (_show && _target != null)
          Positioned.fill(
            child: TourGuide(
              target: _target?.inflate(5),
              inside: true,
              art: AthenaArt.coin,
              part: TourPart.home.label,
              step: '1 of 19',
              message: TourCopy.add(const TourFacts(name: 'Charles')),
              onSkip: () => setState(() => _show = false),
              onTarget: () => setState(() => _show = false),
            ),
          ),
      ],
    );
  }
}

class _SegmentedDemo extends StatefulWidget {
  @override
  State<_SegmentedDemo> createState() => _SegmentedDemoState();
}

class _SegmentedDemoState extends State<_SegmentedDemo> {
  var _i = 0;
  var _j = 1;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SegmentedTabs(
          glass: true,
          labels: const ['Daily', 'Weekly', 'Monthly'],
          selectedIndex: _i,
          onChanged: (v) => setState(() => _i = v),
        ),
        _gap(),
        SegmentedTabs(
          labels: const ['Expenses', 'Income'],
          selectedIndex: _j,
          onChanged: (v) => setState(() => _j = v),
        ),
        _gap(),
        SheetTabs(
          labels: const ['Expenses', 'Income'],
          selectedIndex: _j,
          onChanged: (v) => setState(() => _j = v),
        ),
      ],
    );
  }
}

class _KeypadDemo extends StatefulWidget {
  const _KeypadDemo();

  @override
  State<_KeypadDemo> createState() => _KeypadDemoState();
}

class _KeypadDemoState extends State<_KeypadDemo> {
  var _state = const KeypadState();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      children: [
        Text(
          _state.display(kPhp),
          style: AppTextStyles.bigAmount.copyWith(color: t.onGradient),
        ),
        _gap(),
        AmountKeypad(
          onKey: (k) => setState(() => _state = keypadReduce(_state, k, kPhp)),
        ),
      ],
    );
  }
}

class _NavDemo extends StatefulWidget {
  const _NavDemo();

  @override
  State<_NavDemo> createState() => _NavDemoState();
}

class _NavDemoState extends State<_NavDemo> {
  var _i = 0;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FloatingNavPill(
        selectedIndex: _i,
        onChanged: (v) => setState(() => _i = v),
        items: const [
          NavPillItem(icon: Icons.home_outlined, label: 'Home'),
          NavPillItem(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Wallet',
          ),
          NavPillItem(icon: Icons.bar_chart_rounded, label: 'Statistics'),
          NavPillItem(icon: Icons.person_outline, label: 'Profile'),
        ],
      ),
    );
  }
}
