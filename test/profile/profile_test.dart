import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:athena/app.dart';
import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/router/session.dart';
import 'package:athena/features/auth/domain/auth_repository.dart';
import 'package:athena/features/home/presentation/home_screen.dart';
import 'package:athena/features/household/presentation/partner_sheet.dart';
import 'package:athena/features/profile/application/profile_actions.dart';
import 'package:athena/features/profile/data/image_picker_photo_picker.dart';
import 'package:athena/features/profile/data/photo_picker.dart';
import 'package:athena/features/profile/presentation/crop_photo_screen.dart';
import 'package:athena/features/profile/presentation/profile_screen.dart';
import 'package:athena/features/statistics/presentation/statistics_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/fake_backend.dart';

const me = AuthUser(id: 'u1', email: 'andrea@test.ph');

/// A tall photo like a phone's: red above, blue below.
Future<Uint8List> _tallPhoto(WidgetTester tester) async {
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..drawRect(
        const Rect.fromLTWH(0, 0, 200, 200),
        Paint()..color = const Color(0xFFFF0000),
      )
      ..drawRect(
        const Rect.fromLTWH(0, 200, 200, 200),
        Paint()..color = const Color(0xFF0000FF),
      );
    final image = await recorder.endRecording().toImage(200, 400);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  });
  return bytes!;
}

/// The size of a saved picture, and the colour at its top and bottom.
Future<(Size, Color, Color)> _read(WidgetTester tester, Uint8List png) async {
  final result = await tester.runAsync(() async {
    final codec = await ui.instantiateImageCodec(png);
    final image = (await codec.getNextFrame()).image;
    final data = (await image.toByteData())!;
    Color at(int x, int y) {
      final i = (y * image.width + x) * 4;
      return Color.fromARGB(
        data.getUint8(i + 3),
        data.getUint8(i),
        data.getUint8(i + 1),
        data.getUint8(i + 2),
      );
    }

    final middle = image.width ~/ 2;
    return (
      Size(image.width.toDouble(), image.height.toDouble()),
      at(middle, 4),
      at(middle, image.height - 5),
    );
  });
  return result!;
}

/// Reading and saving pictures happens outside the test's own clock.
Future<void> _work(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await tester.pump(const Duration(milliseconds: 60));
  }
}

final _photos = find.byWidgetPredicate(
  (w) => w is Image && w.image is MemoryImage,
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

  testWidgets('a new picture is cropped, saved and shown everywhere at once', (
    tester,
  ) async {
    final photo = await _tallPhoto(tester);
    final s = await _pumpProfile(
      tester,
      photo: PickedPhoto(photo, 'image/png'),
    );
    await tester.tap(find.bySemanticsLabel(AppStrings.changePhoto));
    await _work(tester);
    expect(find.byType(CropPhotoScreen), findsOneWidget);
    expect(s.profiles.avatars, isEmpty);

    // Drag up: the lower, blue half moves into the circle.
    await tester.dragFrom(const Offset(195, 400), const Offset(0, -300));
    await tester.pump();
    await tester.tap(find.text(AppStrings.cropUse));
    await _work(tester);
    expect(find.byType(CropPhotoScreen), findsNothing);
    expect(s.profiles.avatars['u1'], 'u1/1.png');
    final (size, top, bottom) = await _read(
      tester,
      s.profiles.files['u1/1.png']!,
    );
    expect(size, const Size.square(384));
    expect(top, const Color(0xFF0000FF));
    expect(bottom, const Color(0xFF0000FF));
    expect(find.text(AppStrings.photoSaved), findsOneWidget);

    // It fills the ring: no gaps at the sides.
    expect(tester.getSize(_photos), const Size.square(71));

    // Statistics shows it too, without opening the app again.
    GoRouter.of(
      tester.element(find.byType(ProfileScreen)),
    ).go(AppRoutes.statistics);
    await _work(tester);
    expect(
      find.descendant(of: find.byType(StatsMemberCard), matching: _photos),
      findsOneWidget,
    );

    // A second upload replaces the first file.
    GoRouter.of(
      tester.element(find.byType(StatsMemberCard)),
    ).go(AppRoutes.profile);
    await _work(tester);
    await tester.tap(find.bySemanticsLabel(AppStrings.changePhoto));
    await _work(tester);
    await tester.tap(find.text(AppStrings.cropUse));
    await _work(tester);
    expect(s.profiles.files.keys, ['u1/2.png']);
    final (_, above, below) = await _read(
      tester,
      s.profiles.files['u1/2.png']!,
    );
    expect(above, const Color(0xFFFF0000)); // the middle of the photo
    expect(below, const Color(0xFF0000FF));
  });

  testWidgets('cancelling the crop keeps the old picture', (tester) async {
    final photo = await _tallPhoto(tester);
    final s = await _pumpProfile(
      tester,
      photo: PickedPhoto(photo, 'image/png'),
    );
    await tester.tap(find.bySemanticsLabel(AppStrings.changePhoto));
    await _work(tester);
    await tester.tap(find.text(AppStrings.cancel));
    await _work(tester);
    expect(find.byType(CropPhotoScreen), findsNothing);
    expect(s.profiles.avatars, isEmpty);
    expect(find.text(AppStrings.photoSaved), findsNothing);
  });

  testWidgets('a file that is not a picture gets a clear message', (
    tester,
  ) async {
    final s = await _pumpProfile(
      tester,
      photo: PickedPhoto(Uint8List.fromList([1, 2, 3]), 'image/jpeg'),
    );
    await tester.tap(find.bySemanticsLabel(AppStrings.changePhoto));
    await _work(tester);
    expect(find.text(AppStrings.photoWrongType), findsOneWidget);
    expect(s.profiles.avatars, isEmpty);
  });

  test('the photo always covers the circle, however it is moved', () {
    const start = PhotoCrop(photo: Size(3000, 4000), circle: 300);
    expect(start.source, const Rect.fromLTWH(0, 500, 3000, 3000));
    for (final crop in [
      start.change(by: const Offset(900, 900)),
      start.change(to: 3, anchor: const Offset(120, -80)),
      start.change(to: 99).change(by: const Offset(-9999, 40)),
      start.change(to: 4, by: const Offset(500, -500)).change(to: 0.2),
    ]) {
      final r = crop.source;
      expect(r.left, greaterThanOrEqualTo(-0.01));
      expect(r.top, greaterThanOrEqualTo(-0.01));
      expect(r.right, lessThanOrEqualTo(3000.01));
      expect(r.bottom, lessThanOrEqualTo(4000.01));
      expect(crop.zoom, inInclusiveRange(1, PhotoCrop.maxZoom));
    }

    // Pinching keeps the spot under the fingers where it is.
    const spot = Offset(40, -30);
    Offset under(PhotoCrop c) => c.source.center + spot / c.scale;
    final zoomed = start.change(to: 2, anchor: spot);
    expect((under(zoomed) - under(start)).distance, lessThan(0.01));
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

  testWidgets('Sign out asks first', (tester) async {
    final s = await _pumpProfile(tester);
    Future<void> tapSignOut() async {
      await tester.ensureVisible(find.text(AppStrings.signOut));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.signOut));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.signOutQuestion), findsOneWidget);
    }

    await tapSignOut();
    await tester.tap(find.text(AppStrings.cancel));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(s.auth.currentUser, isNotNull);

    await tapSignOut();
    await tester.tap(find.widgetWithText(TextButton, AppStrings.signOut));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsNothing);
    expect(s.auth.currentUser, isNull);
  });

  testWidgets('no Notification switch until there are reminders', (
    tester,
  ) async {
    final s = await _pumpProfile(tester);
    expect(find.text('Notification'), findsNothing);
    expect(find.text(AppStrings.darkMode), findsOneWidget);

    // Your account can still keep the choice.
    final c = ProviderScope.containerOf(
      tester.element(find.byType(ProfileScreen)),
    );
    await c.read(profileActionsProvider).setNotifications(on: false);
    expect(s.profiles.notificationsOff, {'u1'});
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
