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
  static const String viewYourGoals = 'Click to view your goals';
  static const String paymentDue = 'Payment Due';
  static const String nothingDue = 'All paid';
  static const String payNow = 'Pay Now';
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

  /// "21 September, 2026".
  static String longDate(CalendarDate d) =>
      '${d.day} ${monthNames[d.month - 1]}, ${d.year}';

  /// "9am", "12pm", "4:30pm".
  static String clockTime(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute == 0 ? '' : ':${t.minute.toString().padLeft(2, '0')}';
    return '$h$m${t.hour < 12 ? 'am' : 'pm'}';
  }

  /// "9am + 21 September, 2026" as in Figma, or just the date without a time.
  static String transactionWhen(CalendarDate date, DateTime? at) =>
      at == null ? longDate(date) : '${clockTime(at)} + ${longDate(date)}';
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
  static String socialNotReady(String provider) =>
      "$provider sign-in isn't ready yet. Please use your email for now.";
  static const String logIn = 'Log in';
  static const String welcomeBack = 'Welcome back';
  static const String logInSubtitle = 'Log in with your email and password';
  static const String forgotPassword = 'Forgot password?';
  static const String newHere = 'New here?';
  static const String signUpLink = 'Create an account';
  static const String termsPrefix = 'By clicking continue, you agree to our ';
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
  static const String notification = 'Notification';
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
  static String totalOf(String amount) => '$amount total';

  static const String skipTour = 'Skip Tour';
  static String stepOf(int step, int total) => 'Step $step of $total';

  static String dueOn(String date) => 'Due $date';
  static String progressOf(String current, String target) =>
      '$current of $target';
  // Wallet (Figma "Wallet/Landing Page Private" and the Add sheets).
  static const String personalTag = '(Personal)';
  static const String sharedTag = '(Shared)';
  static const String clickCheckToPay = '*Click check to pay';
  static const String clickToManage = '*Click to manage each';
  static const String addToPay = 'Add To Pay';
  static const String addNewGoal = 'Add New Goal';
  static const String sortedByDate = 'Sorted by Date';
  static const String sortedOldest = 'Oldest first';
  static const String paid = 'Paid';
  static const String toPayNote =
      'Note: This will automatically deduct to your balance if you check paid.';
  static const String goalNote =
      'Note: This will automatically deduct to your balance.';
  static const String nothingToPay = 'No bills yet. Add one to get reminded.';
  static const String noGoals = 'No goals yet. Start saving for something.';

  /// "August 26, 2026", as in the To Pay rows.
  static String monthDayYear(CalendarDate d) =>
      '${monthNames[d.month - 1]} ${d.day}, ${d.year}';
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
  static const String categoryHint = 'Please select in categories';
  static const String periodLabel = 'SELECT BUDGET PERIOD';
  static const String periodHint = 'Please select a period';
  static const String addExpenseButton = 'ADD EXPENSE';
  static const String addIncomeBudgetButton = 'ADD INCOME/BUDGET';
  static const String addToPayTitle = 'ADD TO PAY';
  static const String nameLabel = 'INPUT NAME';
  static const String nameHint = 'Enter a name';
  static const String dueDateLabel = 'SELECT DUE DATE';
  static const String dueDateHint = 'Enter a date';
  static const String addNewGoalTitle = 'ADD NEW GOAL';
  static const String firstSavingLabel = 'AMOUNT TO SAVE NOW';
  static const String targetLabel = 'TARGET AMOUNT';
  static const String addGoalButton = 'ADD GOAL';
  static const String addSavingsTitle = 'ADD SAVINGS';
  static const String addSavingsButton = 'ADD SAVINGS';
  static const String deleteGoal = 'Delete goal';
  static const String closeSheet = 'Close';
  static const String closeNotice = 'Close notification';
  static const String delete = 'Delete';
  static String deleteGoalQuestion(String name) => 'Delete "$name"?';
  static const String deleteGoalBody =
      'Its savings go back to your balance. This cannot be undone.';
  static String deleteBillQuestion(String name) => 'Delete "$name"?';
  static const String deleteBillBody =
      'The bill is removed from To Pay. A payment already made stays in '
      'your transactions.';
  static String savedOf(String current, String target) =>
      'Saved $current of $target';
  static const String moneyOffline =
      "You're offline. Check your connection and try again.";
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
  static const String chatVoice = 'Voice input';
  static const String chatVoiceSoon = 'Voice input is coming soon.';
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
