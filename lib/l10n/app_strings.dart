import 'package:athena/core/engine/engine.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/auth/domain/auth_validation.dart';
import 'package:athena/features/household/domain/household.dart';

/// User-facing strings used by shared components.
/// TODO: move to ARB files when l10n is set up.
abstract final class AppStrings {
  static String status(BudgetStatus s) {
    switch (s) {
      case BudgetStatus.noBudget:
        return 'No budget';
      case BudgetStatus.onTrack:
        return 'On track';
      case BudgetStatus.gettingClose:
        return 'Getting close';
      case BudgetStatus.overspending:
        return 'Overspending';
    }
  }

  static const String keypadDot = 'Decimal point';
  static const String keypadClear = 'Clear amount';
  static const String keypadBackspace = 'Delete';
  static const String keypadBackspaceHint = 'Hold to clear';
  static const String keypadPlus = 'Plus';
  static const String keypadMinus = 'Minus';
  static const String keypadTimes = 'Times';
  static const String keypadDivide = 'Divided by';
  static const String loading = 'Loading';
  static const String loadFailedTitle = "Your budget didn't load";

  static const String distribution = 'Distribution';
  static const String thisMonth = 'This Month';
  static const String totalSpentThisMonth = 'Total Spent This Month';
  static const String total = 'TOTAL';

  // Navigation and screens (placeholders until Phase 6)
  static const String navHome = 'Home';
  static const String navWallet = 'Wallet';
  static const String navStatistics = 'Statistics';
  static const String navProfile = 'Profile';
  static const String helloThere = 'Hello!';
  static const String totalBalance = 'TOTAL BALANCE';
  static const String balanceDetails = 'Balance Details';
  static const String monthlySpending = 'Monthly Spending';
  static const String recentTransactions = 'Recent Transactions';
  static const String toPay = 'To Pay';
  static const String savingsGoal = 'Savings Goal';
  static const String nothingYet = 'Nothing here yet.';

  // Home (Figma "Home/Landing Page Private").
  static String helloName(String name) => 'Hello, $name!';
  static const String incomeLabel = 'INCOME';
  static const String expensesLabel = 'EXPENSES';
  static const String balanceLabel = 'BALANCE';
  static const String savings = 'Savings';
  static const String viewYourGoals = 'Tap to view your goals';
  static const String paymentDue = 'Payment Due';
  static const String nothingDue = 'All paid';
  static const String viewBill = 'View Bill';
  static const String addBill = 'Add Bill';
  static const String overdue = 'Overdue';
  static const String expand = 'Expand';
  static const String showLess = 'Show less';
  static const String addEntry = 'Add income or expense';
  static const String yourPartner = 'Your partner';
  static const List<String> monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// "26 August", the Payment Due date.
  static String dayMonth(CalendarDate d) =>
      '${d.day} ${monthNames[d.month - 1]}';

  /// "21 September 2026".
  static String longDate(CalendarDate d) =>
      '${d.day} ${monthNames[d.month - 1]} ${d.year}';

  /// "9am", "12pm", "4:30pm".
  static String clockTime(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute == 0 ? '' : ':${t.minute.toString().padLeft(2, '0')}';
    return '$h$m${t.hour < 12 ? 'am' : 'pm'}';
  }

  /// "24 Dec", for small spaces.
  static String shortDate(CalendarDate d) =>
      '${d.day} ${monthNames[d.month - 1].substring(0, 3)}';

  static const List<String> _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static String weekday(CalendarDate d) => _weekdays[d.weekday - 1];

  /// "Thursday, 24 December".
  static String weekdayDate(CalendarDate d) => '${weekday(d)}, ${dayMonth(d)}';

  /// The date over the calendar: a day, "21 – 27 December" or a month.
  static String periodName(Period p) => switch (p.type) {
    PeriodType.daily => weekdayDate(p.start),
    PeriodType.weekly when p.start.month == p.endInclusive.month =>
      '${p.start.day} – ${dayMonth(p.endInclusive)}',
    PeriodType.weekly => '${shortDate(p.start)} – ${shortDate(p.endInclusive)}',
    PeriodType.monthly => '${monthNames[p.start.month - 1]} ${p.start.year}',
  };

  /// The time an entry was added, when that was on its own date. One added
  /// later for an earlier day has no real time.
  static String? entryTime(LedgerEntry e) {
    final at = e.createdAt?.toLocal();
    if (at == null || CalendarDate.fromDateTime(at) != e.date) return null;
    return clockTime(at);
  }

  // The line under each figure on Home.
  static String periodEnds(Period p) => p.type == PeriodType.daily
      ? 'Ends today'
      : 'Ends ${shortDate(p.endInclusive)}';
  static String lastExpense(LedgerEntry? e, CalendarDate today) {
    if (e == null) return 'None yet';
    final day = e.date == today ? 'today' : shortDate(e.date);
    final time = entryTime(e);
    return time == null ? 'Last $day' : 'Last $day, $time';
  }

  // Balance: what is left of the budget.
  static const String setBudget = 'Set Budget';
  static const String noBudgetYet = 'No budget yet';
  static const String changeBudget = 'Sets or changes your budget';
  static String ofBudget(String budget, PeriodType p) => switch (p) {
    PeriodType.daily => 'of $budget today',
    PeriodType.weekly => 'of $budget a week',
    PeriodType.monthly => 'of $budget a month',
  };

  // Total balance: the savings, and what joins them next.
  static String savedLastMonth(Money saved, Currency currency) =>
      saved.isNegative
      ? 'Overspent ${(-saved).format(currency, showFraction: false)} '
            'last month'
      : 'Saved ${saved.format(currency, showFraction: false)} last month';
  static String joinsSavings(Money amount, Period p, Currency currency) =>
      '+${amount.format(currency, showFraction: false)} joins '
      '${p.type == PeriodType.daily ? 'tomorrow' : 'on '
                '${shortDate(p.endInclusive.addDays(1))}'}';

  // The calendar strip.
  static const String dailySnapshot = 'Daily Snapshot';
  static const String dailySnapshotHint = 'Tap a day to see where it went';
  static const String backToToday = 'Back to today';
  static const String pickDate = 'Pick a date';
  static String dayAmounts(String day, String? spent, String? received) => [
    day,
    if (spent != null) 'spent $spent',
    if (received != null) 'received $received',
    if (spent == null && received == null) 'nothing recorded',
  ].join(', ');
  static const String transactions = 'Transactions';
  static String entryCount(int n) => n == 1 ? '1 entry' : '$n entries';
  static String showAll(int n) => 'Show all $n';
  static const String nothingToday = 'Nothing recorded today yet.';
  static const String nothingThen = 'Nothing recorded then.';
  static const String addOne = 'Add one';

  /// "9am · 21 September 2026", or just the date without a time.
  static String transactionWhen(CalendarDate date, DateTime? at) =>
      at == null ? longDate(date) : '${clockTime(at)} · ${longDate(date)}';
  static const String daily = 'Daily';
  static const String weekly = 'Weekly';
  static const String monthly = 'Monthly';
  static const String dailySpending = 'Daily Spending';
  static const String weeklySpending = 'Weekly Spending';
  static const String monthlySpendingTitle = 'Monthly Spending';
  static const String createAccount = 'Create an account';
  static const String signUpSubtitle =
      'Enter your email to sign up for this app';
  static const String emailHint = 'email@domain.com';
  static const String continueLabel = 'Continue';

  // Auth (Phase 4)
  static const String appLogo = 'Athena BT';
  static const String skipOpening = 'skip';
  static const String passwordHint = 'Password';
  static const String newPasswordHint = 'New password';
  static const String createPasswordSubtitle =
      'Create a password for your account';
  static const String showPassword = 'Show password';
  static const String hidePassword = 'Hide password';
  static const String createAccountButton = 'Create account';
  static const String changeEmail = 'Use a different email';
  static const String haveAccount = 'Already have an account?';
  static const String or = 'or';
  static const String continueWithGoogle = 'Continue with Google';
  static const String continueWithApple = 'Continue with Apple';
  static const String logIn = 'Log in';
  static const String welcomeBack = 'Welcome back';
  static const String logInSubtitle = 'Log in with your email and password';
  static const String forgotPassword = 'Forgot password?';
  static const String newHere = 'New here?';
  static const String signUpLink = 'Create an account';
  static const String termsPrefix = 'By tapping Continue, you agree to our ';
  static const String termsOfService = 'Terms of Service';
  static const String termsAnd = ' and ';
  static const String privacyPolicy = 'Privacy Policy';
  static const String checkEmail = 'Check your email';
  static String codeSentTo(String email) =>
      'We sent a code to $email. Enter it below to confirm your account.';
  static const String codeHint = 'Code from the email';
  static const String verify = 'Verify';
  static const String resendCode = 'Resend code';
  static String resendIn(int seconds) => 'Resend code in ${seconds}s';
  static const String codeResent = 'A new code is on its way.';
  static const String verifyHelp =
      'Got a link instead of a code? Tap it, then come back and log in. '
      'Already have an account? Log in instead.';
  static const String backToLogIn = 'Back to log in';
  static const String resetPassword = 'Reset your password';
  static const String resetSubtitle =
      "Enter your email and we'll send you a reset code.";
  static const String sendCode = 'Send code';
  static String resetCodeSentTo(String email) =>
      'If $email has an account, a reset code is on its way. Enter it with '
      'your new password.';
  static const String setNewPassword = 'Set new password';
  static const String signOut = 'Sign out';
  static const String signOutQuestion = 'Sign out?';
  static const String signOutBody =
      'Your budget stays saved in your account. To see it again, log in with '
      'your email and password.';

  // Household (Phase 5). Sheet copy from Figma "Profile Tuts Partner 6".
  static const String partner = 'Partner';
  static const String addPartner = 'Add partner';
  static const String yourHousehold = 'Your household';
  static const String createHousehold = 'Create a household';
  static const String joinWithCode = 'Join with code';
  static const String yourInviteCode = 'Your invitation code';
  static const String shareCode = 'Share this with your partner to join.';
  static const String createJoinHousehold = 'Create / join household';
  static const String inviteCodeHint = "Partner's code";
  static const String join = 'Join';
  static const String copyCode = 'Copy code';
  static const String codeCopied = 'Code copied';
  static const String newCode = 'Make a new code';
  static const String newCodeDone =
      'New code ready. The old one no longer works.';
  static const String joinNote =
      'Joining brings your entries with you. Private ones stay private.';
  static const String addBuddy =
      "Let's add your financial buddy. Tap + to add partner.";
  static const String partnerJoined = 'You are now with your partner!';
  static const String waitingForPartner =
      'Waiting for your partner to join with your code.';
  static const String you = 'You';
  static const String everyone = 'All';
  static String showOnly(String name) => 'Show only $name';
  static const String owner = 'Owner';
  static const String leaveHousehold = 'Leave household';
  static const String leaveTitle = 'Leave this household?';
  static const String leaveBody =
      "Your entries stay with this household: your partner keeps seeing the "
      "shared ones, and you won't see any of them unless you join again with "
      "the code. You'll start a new household of your own.";
  static const String cancel = 'Cancel';
  static const String leave = 'Leave';
  static const String mySpending = 'My spending';
  static const String ourSpending = 'Our spending';
  static const String householdLoadFailed =
      "Couldn't load your household. Pull down to try again.";
  static const String retry = 'Try again';

  static String householdError(HouseholdFailureKind kind) {
    switch (kind) {
      case HouseholdFailureKind.alreadyInHousehold:
        return 'You already share a household with a partner. Leave it first.';
      case HouseholdFailureKind.householdFull:
        return 'That household already has two people. A household is '
            'just you and your partner.';
      case HouseholdFailureKind.invalidCode:
        return "That code doesn't match any household. Check it and try again.";
      case HouseholdFailureKind.notOwner:
        return 'Only the person who created the household can do this.';
      case HouseholdFailureKind.network:
        return "Can't reach the server. Check your connection.";
      case HouseholdFailureKind.unknown:
        return 'Something went wrong. Please try again.';
    }
  }

  static const String invalidEmail = 'Enter a valid email address.';
  static String passwordTooShort() =>
      'Use at least ${AuthValidation.minPasswordLength} characters.';
  static const String invalidCodeFormat = 'Enter the code from the email.';

  static String authError(AuthFailureKind kind) {
    switch (kind) {
      case AuthFailureKind.invalidCredentials:
        return 'Wrong email or password.';
      case AuthFailureKind.emailNotConfirmed:
        return 'Please confirm your email first.';
      case AuthFailureKind.emailTaken:
        return 'This email already has an account. Log in instead.';
      case AuthFailureKind.weakPassword:
        return 'That password is too easy to guess. Try a longer one.';
      case AuthFailureKind.invalidCode:
        return 'That code is wrong or has expired. Ask for a new one.';
      case AuthFailureKind.rateLimited:
        return 'Too many tries. Please wait a minute and try again.';
      case AuthFailureKind.emailNotSent:
        return "We couldn't send the email right now. Please try again later.";
      case AuthFailureKind.server:
        return 'The server had a problem. Please try again in a minute.';
      case AuthFailureKind.network:
        return "Can't reach the server. Check your connection.";
      case AuthFailureKind.unknown:
        return 'Something went wrong. Please try again.';
    }
  }

  static const String letsGetStarted = "Let's Get Started";
  static const String profileTitle = 'Profile';
  static const String userInfo = 'User Info';
  static const String preferences = 'Preferences';
  static const String darkMode = 'Dark Mode';
  static const String displayName = 'Display Name';
  static const String emailAddress = 'Email Address';
  static const String password = 'Password';
  static const String save = 'Save';
  static const String changePhoto = 'Change profile picture';
  static const String cropTitle = 'Move and zoom';
  static const String cropHint = 'Fit your photo inside the circle.';
  static const String cropUse = 'Use photo';
  static String cropZoom(int percent) => 'Zoom $percent%';
  static const String photoSaved = 'Profile picture updated.';
  static const String photoFailed =
      "Couldn't upload the picture. Check your connection and try again.";
  static const String photoNotInBuild =
      "Choosing a photo isn't available on this device.";
  static const String photoWrongType = 'Choose a JPEG, PNG or WebP photo.';
  static const String partnerPhoto = 'Your partner. Open household';
  static const String editName = 'Change display name';
  static const String nameEmpty = 'Enter a name.';
  static const String nameSaved = 'Name saved.';
  static const String changePassword = 'Change password';
  static const String currentPassword = 'Current password';
  static const String passwordChanged = 'Password changed.';
  static const String wrongCurrentPassword = 'Your current password is wrong.';
  static const String saveFailed =
      "Couldn't save. Check your connection and try again.";
  static const String saveSignInExpired =
      "Couldn't save. Your sign-in has expired, so please sign in again.";
  static const String loadFailed = 'Check your connection and try again.';
  static String loadRefused(String code) =>
      'The server turned it down (code $code). Try again.';
  static String saveRefused(String code) =>
      "Couldn't save. The server turned it down (code $code). Try again.";

  // Onboarding copy, word for word from the Figma frames.
  static const String athenaIntro =
      'Hi, I’m Athena I’ll help you track expenses, set savings goals, and be financial master.';
  static const String tapToNext = 'Tap to next';
  static const String tourBudget =
      'I’ll show you your budget overview — a clear snapshot of how much you’ve spent and what’s left.';
  static const String tourReports =
      'Need to share your progress? I’ll help you export and send reports so you can keep records or share with others';

  /// Figma frame 3 repeats frame 2's text under the coin art.
  static const String tourAdd = tourReports;
  static const String tourStats =
      'I’ll break down your expenses into categories and show charts so you can see where your money goes, neatly organized for easy review.';
  static const String tourAlert =
      'And don’t worry — if an expense risks breaking your budget, I’ll warn you right away. I’ve got your back';
  static const String whatToCallYou = 'Welcome! What should I call you?';
  static const String enterNameHint = 'Enter your name here';
  static const String next = 'Next';
  static String welcomeName(String name) => 'Hi $name, welcome to Athena BT!';
  static const String spendWithPurpose = 'Athena helps you spend with purpose.';
  static const String selectCurrency = 'Select currency';
  static const String startBudgeting = 'Start Budgeting';
  static String currencyLabel(String code) => switch (code) {
    'PHP' => 'PHP (₱) · Philippine peso',
    'USD' => r'USD ($) · US dollar',
    'EUR' => 'EUR (€) · Euro',
    'GBP' => 'GBP (£) · British pound',
    'SGD' => r'SGD (S$) · Singapore dollar',
    'JPY' => 'JPY (¥) · Japanese yen',
    'KRW' => 'KRW (₩) · South Korean won',
    _ => code,
  };
  static const String personal = 'Personal';

  /// The end of the bar under Monthly Spending.
  static String barEnd(String amount, ProgressSource source) =>
      switch (source) {
        ProgressSource.budget => '$amount budget',
        ProgressSource.income => '$amount income',
        ProgressSource.none => '$amount total',
      };

  static const String skipTour = 'Skip Tour';

  // Athena's tour of the app. What she says is in TourCopy.
  static String tourStep(int step, int total) => '$step of $total';
  static const String tourBack = 'Back';
  static const String tourLater = 'Later';
  static const String tourSkipped =
      "No problem! You'll find the tour in your Profile.";
  static const String tourExampleCode = 'Example code';
  static const String tourMine = 'Only what is yours';
  static const String tourOurs = 'What you both share';
  static const String takeTour = 'Take the Tour';
  static String stepOf(int step, int total) => 'Step $step of $total';

  static String dueOn(String date) => 'Due $date';
  static String progressOf(String current, String target) =>
      '$current of $target';
  // Wallet (Figma "Wallet/Landing Page Private" and the Add sheets).
  static const String personalTag = '(Personal)';
  static const String sharedTag = '(Shared)';
  static const String toPayNote = 'Paid bills come off your balance.';
  static const String goalNote = 'Savings come off your total balance.';
  static const String addToPay = 'Add To Pay';
  static const String addNewGoal = 'Add New Goal';
  static const String sortedByDate = 'Sorted by Date';
  static const String sortedOldest = 'Oldest first';
  static const String paid = 'Paid';
  static const String nothingToPay = 'No bills yet. Add one to get reminded.';
  static const String noGoals = 'No goals yet. Start saving for something.';

  static const String dueLabel = 'Due:';
  static const String goalLabel = 'Goal:';

  static const String expensesTab = 'Expenses';
  static const String incomeTab = 'Income';
  static const String addExpenseTitle = 'ADD EXPENSE';
  static const String addIncomeTitle = 'ADD INCOME';
  static const String addBudgetTitle = 'ADD BUDGET';
  static const String shareWithPartner = 'SHARE WITH PARTNER';
  static const String amountLabel = 'AMOUNT';
  static const String expenseFieldLabel = 'EXPENSE';
  static const String incomeFieldLabel = 'INCOME';
  static const String budgetFieldLabel = 'BUDGET';
  static const String categoryLabel = 'SELECT CATEGORY';
  static const String categoryHint = 'Pick a category';
  static const String periodLabel = 'SELECT BUDGET PERIOD';
  static const String periodHint = 'Pick a period';
  static const String addExpenseButton = 'ADD EXPENSE';
  static const String addIncomeBudgetButton = 'ADD INCOME/BUDGET';
  static const String addToPayTitle = 'ADD TO PAY';
  static const String nameLabel = 'INPUT NAME';
  static const String nameHint = 'Enter a name';
  static const String dueDateLabel = 'SELECT DUE DATE';
  static const String dueDateHint = 'Pick a date';

  // What a sheet says when a field was left empty.
  static const String needAmount = 'Enter an amount.';
  static const String needCategory = 'Pick a category.';
  static const String needPeriod = 'Pick a budget period.';
  static const String needBillName = 'Enter a name for the bill.';
  static const String needGoalName = 'Enter a name for the goal.';
  static const String needDueDate = 'Pick a due date.';
  static const String needTarget = 'Enter a target amount.';
  static const String addNewGoalTitle = 'ADD NEW GOAL';
  static const String firstSavingLabel = 'AMOUNT TO SAVE NOW';
  static const String targetLabel = 'TARGET AMOUNT';
  static const String addGoalButton = 'ADD GOAL';
  static const String addSavingsTitle = 'ADD SAVINGS';
  static const String addSavingsButton = 'ADD SAVINGS';
  static const String deleteGoal = 'Delete goal';
  // A bill, opened from Wallet or from Home.
  static const String openBillHint = 'Opens the bill';
  static const String openGoalHint = 'Opens the goal';
  static const String editBill = 'Edit Bill';
  static const String paidBill = 'Paid Bill';
  static const String billLabel = 'BILL';
  static const String billNameLabel = 'NAME';
  static const String billDueLabel = 'DUE DATE';
  static const String markPaid = 'Mark as paid';
  static const String markUnpaidButton = 'MARK AS NOT PAID';
  static String billPaid(String name) => '"$name" is paid.';
  static String billNotPaid(String name) => '"$name" is not paid.';
  static String billDeleted(String name) => '"$name" is deleted.';
  static const String billPaidNote =
      'To change a paid bill, mark it as not paid first.';
  // Changing an expense or income.
  static const String editEntryHint = 'Opens it to change or delete';
  static const String editExpense = 'Edit Expense';
  static const String editIncome = 'Edit Income';
  static const String saveChanges = 'SAVE CHANGES';
  static const String changesSaved = 'Changes saved.';
  static const String expenseDeleted = 'Expense deleted.';
  static const String incomeDeleted = 'Income deleted.';
  static const String undo = 'Undo';
  static String paidThisBill(String name) =>
      'This paid "$name". Deleting it marks the bill as not paid.';
  static String billUnpaidAgain(String name) =>
      'Expense deleted. "$name" is marked as not paid.';
  static const String closeNotice = 'Close notification';
  static String readAgain(String title) => '$title. Read it again';
  static const String delete = 'Delete';
  static String deleteGoalQuestion(String name) => 'Delete "$name"?';
  static const String deleteGoalBody =
      'Its savings go back to your balance. This cannot be undone.';
  static String deleteBillQuestion(String name) => 'Delete "$name"?';
  static const String deleteBillBody =
      'It is removed from To Pay for both of you. A payment already made '
      'stays in the transactions.';
  static String savedOf(String current, String target) =>
      'Saved $current of $target';
  static const String moneyOffline =
      "You're offline. Check your connection and try again.";
  static const String savedOnPhone =
      "It's saved on this phone and will sync when you're back online.";
  static const String waitingToSync = 'Waiting to sync';
  static const String syncNowHint = 'Tries again now';
  static String _changes(int n) => n == 1 ? '1 change' : '$n changes';
  static String changesSynced(int n) =>
      n == 1 ? 'Your change is synced now.' : 'Your $n changes are synced now.';
  static String changesRefused(int n) =>
      "Couldn't sync ${_changes(n)} from when you were offline. Please check "
      'your Wallet.';
  static const String billAlreadyPaid =
      "That bill was already paid, so it wasn't counted twice.";
  static String syncStatus({
    required bool offline,
    required bool asking,
    required int changes,
  }) {
    if (asking) {
      return changes == 0
          ? 'Updating your numbers…'
          : 'Syncing ${_changes(changes)}…';
    }
    return switch ((offline, changes)) {
      (true, 0) => 'Offline. These are your last saved numbers.',
      (true, _) => 'Offline. ${_changes(changes)} waiting to sync.',
      (false, 0) => "Couldn't refresh. These are your last saved numbers.",
      (false, _) => '${_changes(changes)} waiting to sync.',
    };
  }

  static String signOutWaiting(int n) =>
      '${_changes(n)} from when you were offline ${n == 1 ? 'is' : 'are'} not '
      'synced yet. ${n == 1 ? 'It stays' : 'They stay'} on this phone and '
      'will sync the next time you log in here.';
  static const String moneyNotAllowed = "You can't change this one.";
  static const String moneyUnknown = 'Something went wrong. Please try again.';
  // Statistics (Figma "Statistics Daily Solo" 155:577 / "Shared" 155:411).
  static String separateBudget(String name) => 'Separate budget · $name';
  static String sharedBudget(String a, String b) => 'Shared budget · $a + $b';
  static const String sharedBadge = 'Shared';
  static String ofPeriodBudget(String pct) => '$pct of period budget';
  static const String noPeriodBudget = 'No budget for this period';
  static String budgetOf(String amount) => 'BUDGET $amount';
  static const String noBudgetCaps = 'NO BUDGET';
  static const String spentCaps = 'SPENT';
  static String usedPct(String pct) => '$pct used';
  static String overBy(String amount) => '$amount over';
  static String leftToSpend(String amount) => '$amount left';
  static const String topSpending = 'TOP SPENDING';
  static const String nothingSpent = 'Nothing spent yet';
  static const String combinedSnapshot = 'Combined snapshot';
  static const String yourSnapshot = 'Your snapshot';
  static const String planned = 'Planned';
  static const String spentLabel = 'Spent';
  static const String remaining = 'Remaining';
  static String statusTitle(String name, BudgetStatus s) =>
      '$name · ${status(s)}';
  static String planUsed(
    String pct,
    String period,
    String spent,
    String budget,
  ) => '$pct of $period plan used · $spent of $budget';
  static const String switchBudgetView = 'Switch between separate and shared';
  // Athena AI chat.
  static const String askAthena = 'Ask Athena';
  static const String chatTitle = 'Athena AI';
  static String chatHello(String name) =>
      name.isEmpty ? 'Hello there' : 'Hello, $name';
  static const String chatHelpQuestion = 'How can I help you?';
  static const String chatPlanTitle = 'Plan My Budget';
  static const String chatPlanBody =
      'Split your income into needs, wants and savings';
  static const String chatPlanPrompt =
      'Help me plan a budget for my income this month.';
  static const String chatSaveTitle = 'Saving Tips';
  static const String chatSaveBody = 'Simple ways to spend less and save more';
  static const String chatSavePrompt =
      'Give me saving tips based on my spending.';
  static const List<String> chatIdeas = [
    'Where did most of my money go this month?',
    'How much can I safely spend today?',
    'How can I reach my savings goal faster?',
    'Is my budget realistic for my income?',
  ];
  static const String chatPlaceholder = 'Ask anything about your budget...';
  static const String chatNewChat = 'New chat';
  static const String chatAbout = 'About Athena AI';
  static const String chatAboutNumbers = 'Uses your own numbers';
  static const String chatAboutNumbersBody =
      "This month's totals for income, spending, bills and goals, and what "
      'you tell me about you or your partner.';
  static const String chatAboutPrivate = 'Only for you';
  static const String chatAboutPrivateBody =
      'I think on your phone. Your chats and what I know are saved in your '
      "Athena BT account, where your partner can't see them.";
  static const String chatAboutTips = 'General tips only';
  static const String chatAboutTipsBody =
      'Her advice is not professional financial advice.';
  static const String chatOk = 'OK';
  static const String chatSend = 'Send';
  static const String chatIdea = 'Suggest a question';
  static const String chatAddEntry = 'Add an expense or income';
  static const String chatCopy = 'Copy';
  static const String chatCopied = 'Copied.';
  static const String chatLike = 'Helpful';
  static const String chatDislike = 'Not helpful';
  static const String chatRetry = 'Try again';
  static const String chatBack = 'Back';
  static const String chatMore = 'More';
  static const String chatTyping = 'Athena is typing';
  static String moodWorried(String left) =>
      "Only $left left. Let's skip the extras for now.";
  static const String moodEmpty =
      "We're out of money. Let's plan the next few days.";
  static String moodShort(String amount) =>
      "We're $amount short. Let's plan the next few days.";
  static String moodBudgetClose(String left, PeriodType p) =>
      "Only $left left ${switch (p) {
        PeriodType.daily => 'for today',
        PeriodType.weekly => 'for this week',
        PeriodType.monthly => 'for this month',
      }}. Let's skip the extras for now.";
  static String moodBudgetUsed(PeriodType p) =>
      "${_budgetOf(p)} is used up. Let's skip the extras for now.";
  static String moodBudgetOver(String over, PeriodType p) =>
      "${_budgetOf(p)} is over by $over. Let's slow down.";
  static String _budgetOf(PeriodType p) => switch (p) {
    PeriodType.daily => "Today's budget",
    PeriodType.weekly => "This week's budget",
    PeriodType.monthly => "This month's budget",
  };
  static String goalReached(String goal) => 'You did it! $goal is complete.';
  static const String chatRemembered = "Got it! I'll remember that.";
  static const String chatRemembersThis = 'Athena will remember this';
  static const String chatUnanswered =
      "I didn't get to answer this one. Tap try again and I will.";
  static const String chatOpening = 'Opening your last chat';
  static const String chatContinue = 'Continue your last chat';
  static const String chatHistory = 'Chat history';
  static const String chatHistoryEmpty = 'No chats yet';
  static const String chatHistoryEmptyBody =
      'Ask Athena something and it will be saved here.';
  static const String chatHistoryStart = 'Start a chat';
  static const String chatHistoryFailed = "Couldn't load your chats";
  static const String chatHistoryOpen = 'Open now';
  static const String chatHistoryDelete = 'Delete chat';
  static const String chatHistoryDeleteBody =
      "This deletes the whole chat for good. It can't be undone.";
  static const String chatHistoryDeleteAll = 'Delete all chats';
  static const String chatHistoryDeleteAllBody =
      'This deletes every chat for good. What Athena knows about you stays. '
      "It can't be undone.";
  static const String today = 'Today';
  static const String yesterday = 'Yesterday';
  static const String earlier = 'Earlier';
  static const String knowsTitle = 'What Athena knows';
  static const String knowsIntro =
      "I use these notes to give you advice that fits. Your partner can't see "
      'them.';
  static const String knowsYou = 'About you';
  static String knowsPartner(String name) =>
      name.isEmpty ? 'About your partner' : 'About $name';
  static const String knowsYouEmpty =
      'Nothing yet. Try "Remember that my payday is the 15th" in the chat.';
  static const String knowsPartnerEmpty =
      'Nothing yet. Try "Remember that my partner loves coffee" in the chat.';
  static const String knowsAdd = 'Add a note';
  static const String knowsEdit = 'Edit note';
  static const String knowsForget = 'Forget this';
  static const String knowsHint = 'My payday is the 15th';
  static const String knowsPartnerHint = 'My partner loves coffee';
  static const String knowsSave = 'Save note';
  static const String knowsFailed = "Couldn't load my notes";
  static const String tryAgain = 'Try again';
  static const String chatDetails = 'Details';
  static const String chatDetailsTitle = "Why Athena couldn't answer";
  static const String close = 'Close';
  static const String chatFailed =
      "I couldn't answer just now. Please try again.";
  static const String chatNotDownloaded =
      "I'm not on this phone yet. Tap \"Download Athena\" below to get me. "
      "It's a one-time download, then I'm free to chat, even offline.";

  // The note above the input box.
  static const String chatOnPhone = 'Free: Athena runs on this phone';
  static String chatGetAthena(int mb) => 'Download Athena to chat ($mb MB)';
  static String chatDownloading(int percent) =>
      'Downloading Athena... $percent%';
  static const String chatPhoneOnly = 'Athena chat works in the phone app';

  // Athena on this phone: the small AI model she runs on.
  static const String offlineTitle = 'Athena on this phone';
  static const String offlineMenu = 'Athena on this phone';
  static String offlineIntro(int mb) =>
      'Athena thinks on your phone, so chatting is free and works without '
      'internet. Your chats are saved in your own account, and your partner '
      "can't see them. "
      'She needs a one-time download of about $mb MB. Wi-Fi recommended.';
  static String offlineDownload(int mb) => 'Download Athena ($mb MB)';
  static const String offlineDownloading =
      'Downloading Athena. Keep the app open until it finishes.';
  static const String offlineStarting = 'Starting...';
  static const String offlineStop = 'Stop download';
  static const String offlineFailed =
      "The download didn't finish. Check your connection and try again.";
  static const String offlineReady =
      'Athena is on this phone and ready to chat, with or without internet. '
      'Removing her frees the space; you can download her again any time.';
  static String offlineRemove(int mb) => 'Remove ($mb MB)';
  static const String offlineChecking = 'Checking this phone...';
  static const String offlineUnsupported =
      'Athena chat works in the Android and iPhone apps.';
}
