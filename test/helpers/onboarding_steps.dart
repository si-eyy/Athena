import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Goes through onboarding the short way: Skip Tour, a name, a currency,
/// Start Budgeting.
Future<void> finishOnboarding(
  WidgetTester tester, {
  String name = 'Andrea',
  String currency = 'PHP',
}) async {
  await tester.tap(find.text(AppStrings.skipTour));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), name);
  await tester.pumpAndSettle();
  await tester.tap(find.text(AppStrings.next));
  await tester.pumpAndSettle();
  await tester.tap(find.text(AppStrings.selectCurrency));
  await tester.pumpAndSettle();
  await tester.tap(find.text(AppStrings.currencyLabel(currency)).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(AppStrings.startBudgeting));
  await tester.pumpAndSettle();
}
