import 'dart:convert';

import 'package:athena/app.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/home/presentation/home_screen.dart';
import 'package:athena/features/household/presentation/partner_sheet.dart';
import 'package:athena/features/profile/data/image_picker_photo_picker.dart';
import 'package:athena/features/profile/data/photo_picker.dart';
import 'package:athena/features/profile/presentation/profile_screen.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/fake_backend.dart';

const me = AuthUser(id: 'u1', email: 'andrea@test.ph');

/// A real 1 x 1 PNG.
final png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

typedef _Setup = ({
  FakeAuthRepository auth,
  FakeProfileRepository profiles,
  FakePhotoPicker photos,
});

Future<_Setup> _pumpProfile(
  WidgetTester tester, {
  bool partner = false,
  PickedPhoto? photo,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  final auth = FakeAuthRepository(signedIn: me)
    ..addAccount(me.email!, 'old-password');
  final profiles = FakeProfileRepository()
    ..onboarded.add('u1')
    ..names['u1'] = 'Andrea';
  final households = FakeHouseholdStore();
  if (partner) {
    final h = households.create('u1', 'Home');
    households.addMember(h, 'u2', email: 'charles@test.ph');
  }
  final photos = FakePhotoPicker(photo);
  await tester.pumpWidget(
    ProviderScope(
      overrides: fakeBackend(
        auth: auth,
        profiles: profiles,
        households: households,
        initial: AppSession.ready,
        photos: photos,
      ),
      child: const AthenaApp(),
    ),
  );
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(HomeScreen))).go(AppRoutes.profile);
  await tester.pumpAndSettle();
  expect(find.byType(ProfileScreen), findsOneWidget);
  return (auth: auth, profiles: profiles, photos: photos);
}

Future<void> _tapLabel(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(label));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the Figma cards with your name and email', (tester) async {
    await _pumpProfile(tester);
    expect(
      find.descendant(
        of: find.byType(ProfileScreen),
        matching: find.text(AppStrings.profileTitle),
      ),
      findsOneWidget,
    );
    expect(find.text('Andrea'), findsNWidgets(2)); // card and field
    expect(find.text('andrea@test.ph'), findsNWidgets(2));
    expect(find.text(AppStrings.userInfo), findsOneWidget);
    expect(find.text(AppStrings.preferences), findsOneWidget);
    expect(find.bySemanticsLabel(AppStrings.addPartner), findsOneWidget);
    expect(find.text(AppStrings.signOut), findsOneWidget);
  });

  testWidgets('the upload button stores a new profile picture', (tester) async {
    final s = await _pumpProfile(tester, photo: PickedPhoto(png, 'image/png'));
    await _tapLabel(tester, AppStrings.changePhoto);
    expect(s.photos.picks, 1);
    expect(s.profiles.avatars['u1'], 'u1/1.png');
    expect(s.profiles.files['u1/1.png'], png);
    expect(find.text(AppStrings.photoSaved), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is Image && w.image is MemoryImage),
      findsOneWidget,
    );

    // A second upload replaces the first file.
    await _tapLabel(tester, AppStrings.changePhoto);
    expect(s.profiles.avatars['u1'], 'u1/2.png');
    expect(s.profiles.files.keys, ['u1/2.png']);
  });

  testWidgets('backing out of the picker uploads nothing', (tester) async {
    final s = await _pumpProfile(tester);
    await _tapLabel(tester, AppStrings.changePhoto);
    expect(s.photos.picks, 1);
    expect(s.profiles.avatars, isEmpty);
    expect(find.text(AppStrings.photoSaved), findsNothing);
  });

  testWidgets('tapping Display Name renames you', (tester) async {
    final s = await _pumpProfile(tester);
    await _tapLabel(tester, '${AppStrings.editName}: Andrea');
    await tester.enterText(find.byType(TextField), '  Andy  ');
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();
    expect(s.profiles.names['u1'], 'Andy');
    expect(find.text('Andy'), findsNWidgets(2));
    expect(find.text(AppStrings.nameSaved), findsOneWidget);
  });

  testWidgets('changing the password checks the current one first', (
    tester,
  ) async {
    final s = await _pumpProfile(tester);
    await _tapLabel(tester, AppStrings.changePassword);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'wrong-password');
    await tester.enterText(fields.at(1), 'new-password');
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.wrongCurrentPassword), findsOneWidget);
    expect(s.auth.accounts[me.email]!.password, 'old-password');

    await tester.enterText(fields.at(0), 'old-password');
    await tester.enterText(fields.at(1), 'short');
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.passwordTooShort()), findsWidgets);

    await tester.enterText(fields.at(1), 'new-password');
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();
    expect(s.auth.accounts[me.email]!.password, 'new-password');
    expect(find.text(AppStrings.passwordChanged), findsOneWidget);
  });

  testWidgets('the Notification switch saves to your account', (tester) async {
    final s = await _pumpProfile(tester);
    await _tapLabel(tester, AppStrings.notification);
    expect(s.profiles.notificationsOff, {'u1'});
    await _tapLabel(tester, AppStrings.notification);
    expect(s.profiles.notificationsOff, isEmpty);

    await _tapLabel(tester, AppStrings.darkMode);
    expect(find.text(AppStrings.darkModeSoon), findsOneWidget);
  });

  testWidgets('with a partner, their picture replaces the + button', (
    tester,
  ) async {
    await _pumpProfile(tester, partner: true);
    expect(find.bySemanticsLabel(AppStrings.addPartner), findsNothing);
    expect(find.text('C'), findsOneWidget); // charles, no photo yet
    await _tapLabel(tester, AppStrings.partnerPhoto);
    expect(find.byType(PartnerSheet), findsOneWidget);
  });

  testWidgets('a photo of another type gets a clear message', (tester) async {
    final s = await _pumpProfile(tester);
    s.photos.error = const UnsupportedPhoto('me.heic');
    await _tapLabel(tester, AppStrings.changePhoto);
    expect(find.text(AppStrings.photoWrongType), findsOneWidget);
    expect(s.profiles.avatars, isEmpty);
  });
}
