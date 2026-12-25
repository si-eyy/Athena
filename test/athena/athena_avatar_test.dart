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

  testWidgets('every action has its frames, in order, at all sizes', (
    tester,
  ) async {
    await tester.runAsync(AthenaAvatars.load);
    const counts = {
      AthenaAction.wave: 8,
      AthenaAction.idle: 8,
      AthenaAction.think: 6,
      AthenaAction.talk: 4,
      AthenaAction.worried: 6,
      AthenaAction.sad: 6,
    };
    expect(counts.keys, containsAll(AthenaAction.values));
    for (final MapEntry(key: action, value: n) in counts.entries) {
      final frames = AthenaAvatars.framesFor(action);
      expect(frames, [
        for (var i = 1; i <= n; i++) 'assets/athena/chat_${action.name}_$i.png',
      ]);
      for (final f in frames) {
        final name = f.split('/').last;
        for (final dir in ['', '2.0x/', '3.0x/']) {
          expect(
            File('assets/athena/$dir$name').existsSync(),
            isTrue,
            reason: '$dir$name',
          );
        }
      }
    }
  });

  testWidgets('a sprite holds its first frame when loops are off', (
    tester,
  ) async {
    await tester.runAsync(AthenaAvatars.load);
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: AthenaSprite(
          action: AthenaAction.talk,
          then: AthenaAction.idle,
          times: 4,
          fallback: Text('still'),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('still'), findsNothing);
    final image = tester.widget<Image>(find.byType(Image));
    expect(
      (image.image as AssetImage).assetName,
      'assets/athena/chat_talk_1.png',
    );
  });
}
