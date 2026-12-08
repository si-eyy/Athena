import 'dart:io';

import 'package:athena/core/athena/athena_art.dart';
import 'package:athena/core/athena/athena_avatar.dart';
import 'package:athena/core/engine/engine.dart';
import 'package:athena/core/theme/app_theme.dart';
import 'package:athena/shared/widgets/athena_avatar.dart';
import 'package:athena/shared/widgets/athena_banner.dart';
import 'package:athena/shared/widgets/athena_sprite.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every notice has its own file and real fallback art', () {
    final files = AthenaNotice.values.map((n) => n.file).toSet();
    expect(files, hasLength(AthenaNotice.values.length));
    for (final n in AthenaNotice.values) {
      expect(n.assetPath, 'assets/athena/avatar_${n.file}.png');
      expect(File(n.fallback.assetPath).existsSync(), isTrue, reason: n.name);
      expect(n.faceX.abs() <= 1 && n.faceY.abs() <= 1, isTrue);
    }
  });

  test('each budget status has its own notice', () {
    final notices = BudgetStatus.values.map(AthenaNotice.forStatus).toSet();
    expect(notices, hasLength(BudgetStatus.values.length));
  });

  testWidgets('without its own file the avatar crops the scene art', (
    tester,
  ) async {
    await tester.runAsync(AthenaAvatars.load);
    await tester.pumpWidget(
      const Center(child: AthenaAvatar(notice: AthenaNotice.onTrack)),
    );
    await tester.pump();
    final image = tester.widget<Image>(find.byType(Image));
    expect(
      (image.image as AssetImage).assetName,
      AthenaNotice.onTrack.fallback.assetPath,
    );
    expect(tester.getSize(find.byType(AthenaAvatar)), const Size(36, 36));
  });

  testWidgets('the banner stands the notice art beside the bubble', (
    tester,
  ) async {
    await tester.runAsync(AthenaAvatars.load);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: AthenaBanner(
            notice: AthenaNotice.gettingClose,
            title: 'Charles · Getting close',
            message: 'You used 82% of your daily plan.',
          ),
        ),
      ),
    );
    await tester.pump();
    final image = tester.widget<Image>(
      find.descendant(
        of: find.byType(AthenaNoticeImage),
        matching: find.byType(Image),
      ),
    );
    expect(
      (image.image as AssetImage).assetName,
      AthenaArt.chartPaper.assetPath,
    );
    expect(find.text('Charles · Getting close'), findsOneWidget);
    expect(find.text('You used 82% of your daily plan.'), findsOneWidget);
  });

  testWidgets('an action with no frames yet shows the still art', (
    tester,
  ) async {
    await tester.runAsync(AthenaAvatars.load);
    for (final a in AthenaAction.values) {
      expect(AthenaAvatars.framesFor(a), isEmpty, reason: a.name);
    }
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: AthenaSprite(
          action: AthenaAction.wave,
          then: AthenaAction.idle,
          fallback: Text('still'),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('still'), findsOneWidget);
  });
}
