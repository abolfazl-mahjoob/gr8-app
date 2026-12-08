import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/design_system/theme/app_theme.dart';
import 'package:gr8_app/features/player/domain/playback.dart';
import 'package:gr8_app/features/player/domain/video_playback.dart';
import 'package:gr8_app/features/player/presentation/playback_bloc.dart';
import 'package:gr8_app/features/player/presentation/player_page.dart';

import '../../support/brand_review.dart';

const _capture = bool.fromEnvironment('GR8_CAPTURE_PLAYER');
const _surface = Key('player-review-surface');

void main() {
  testWidgets('immersive controls retain watermark and adapt to viewports', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await prepareReviewFonts(tester, capture: _capture);
    Future<void> show(PlaybackState state) async {
      await tester.pumpWidget(
        RepaintBoundary(
          key: _surface,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(Brightness.dark),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: PlayerExperience(
                state: state,
                surface: const _ReviewFrame(),
                onToggle: () {},
                onSeek: (_) {},
                onRate: (_) {},
                onVolume: (_) {},
                onResume: () {},
                onRetry: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    Future<void> save(String name) => saveReview(
      tester,
      name,
      capture: _capture,
      surface: _surface,
      directoryName: 'player-review',
    );

    const ready = PlaybackState(
      PlaybackStage.ready,
      title: 'مبانی طراحی تجربه کاربری',
      watermark: 'GR8 · REVIEW-ONLY',
      frame: PlaybackFrame(
        position: Duration(seconds: 22),
        duration: Duration(minutes: 8),
        buffer: Duration(minutes: 3),
        rate: 1.25,
      ),
      resume: Duration(seconds: 22),
    );
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await show(ready);
    expect(find.text(ready.watermark), findsOneWidget);
    final title = tester.widget<Text>(find.text(ready.title));
    expect(title.style?.fontWeight, FontWeight.w400);
    expect(title.style?.fontSize, 16);
    expect(title.textAlign, TextAlign.start);
    expect(find.byTooltip('حالت تمرکز'), findsOneWidget);
    final stage = find.byKey(const Key('player-video-stage'));
    final viewport = find.byKey(const Key('player-content-viewport'));
    expect(
      tester.getCenter(stage).dy,
      closeTo(tester.getCenter(viewport).dy, 1),
    );
    await save('01-mobile');
    await tester.tap(find.byTooltip('حالت تمرکز'));
    await tester.pumpAndSettle();
    expect(find.text(ready.watermark), findsOneWidget);
    expect(find.byTooltip('خروج از حالت تمرکز'), findsOneWidget);
    await save('02-mobile-focus');
    await tester.tap(find.byTooltip('خروج از حالت تمرکز'));
    await tester.pumpAndSettle();

    await tester.binding.setSurfaceSize(const Size(1440, 900));
    await tester.pumpAndSettle();
    await save('03-desktop');
    await tester.tap(find.byTooltip('تنظیمات پخش'));
    await tester.pumpAndSettle();
    await save('07-settings');
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.binding.setSurfaceSize(const Size(844, 390));
    await tester.pumpAndSettle();
    await save('04-landscape');
    await tester.binding.setSurfaceSize(const Size(1920, 1080));
    await tester.pumpAndSettle();
    await save('05-tv-layout');

    await show(
      const PlaybackState(
        PlaybackStage.blocked,
        problem: PlaybackProblem.expired,
      ),
    );
    expect(find.text(ready.watermark), findsNothing);
    expect(find.text('مجوز پخش منقضی شده است'), findsOneWidget);
    expect(find.byTooltip('پخش'), findsNothing);
    await save('06-expired');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('idle transport fades without moving video or watermark', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: PlayerExperience(
          state: const PlaybackState(
            PlaybackStage.ready,
            watermark: 'REVIEW',
            frame: PlaybackFrame(
              duration: Duration(minutes: 8),
              playing: true,
            ),
          ),
          surface: const ColoredBox(color: Colors.black),
          onToggle: () {},
          onSeek: (_) {},
          onRate: (_) {},
          onVolume: (_) {},
          onResume: () {},
          onRetry: () {},
        ),
      ),
    );
    final stage = find.byKey(const Key('player-video-stage'));
    final opacity = find.byKey(const Key('player-controls-opacity'));
    final rect = tester.getRect(stage);
    expect(tester.widget<AnimatedOpacity>(opacity).opacity, 1);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.widget<AnimatedOpacity>(opacity).opacity, 0);
    expect(tester.getRect(stage), rect);
    expect(find.text('REVIEW'), findsOneWidget);
    await tester.tapAt(rect.center);
    await tester.pump(const Duration(milliseconds: 350));
    expect(tester.widget<AnimatedOpacity>(opacity).opacity, 1);
    expect(tester.getRect(stage), rect);
    await tester.pumpWidget(const SizedBox());
  });
}

/// Synthetic slide for visual review only, not a decoded video or thumbnail.
class _ReviewFrame extends StatelessWidget {
  const _ReviewFrame();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: Color(0xFF1D2D48),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DESIGN SYSTEMS / 04',
                  style: TextStyle(
                    color: Color(0xFFA9BFFF),
                    fontSize: 12,
                    letterSpacing: 2,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Structure before style.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 8),
                SizedBox(
                  width: 44,
                  height: 3,
                  child: ColoredBox(color: Color(0xFF0047FF)),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
