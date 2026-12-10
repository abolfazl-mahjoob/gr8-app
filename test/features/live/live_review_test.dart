import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/design_system/theme/app_theme.dart';
import 'package:gr8_app/features/live/domain/live.dart';
import 'package:gr8_app/features/live/presentation/live_page.dart';

import '../../support/brand_review.dart';
import 'live_fixture.dart';

const capture = bool.fromEnvironment('GR8_CAPTURE_LIVE');
const surface = Key('live-review');

Future<void> save(WidgetTester tester, String name) => saveReview(
  tester,
  name,
  capture: capture,
  surface: surface,
  directoryName: 'live-review',
);

void main() {
  testWidgets('learner-only responsive class and terminal release', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await prepareReviewFonts(tester, capture: capture);
    final room = FixtureRoom()
      ..waiting = true
      ..startedAt = DateTime.now().subtract(const Duration(minutes: 2));
    var trackBuilds = 0;
    var focused = false;
    var left = false;
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    await tester.pumpWidget(
      RepaintBoundary(
        key: surface,
        child: MaterialApp(
          locale: const Locale('fa'),
          supportedLocales: const [Locale('fa')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: buildAppTheme(Brightness.dark),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => LivePage(
                library: LiveLibrary(),
                client: LiveClient(
                  access: room,
                  trackBuilder: (context, session, track) {
                    trackBuilds++;
                    return const Center(
                      child: Text(
                        'Synthetic instructor track',
                        style: TextStyle(color: Colors.white),
                      ),
                    );
                  },
                ),
                lesson: liveLesson,
                focused: focused,
                onFocus: () => setState(() => focused = !focused),
                onLeave: () => left = true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('live-join')), findsNothing);
    await save(tester, '01-live-waiting');
    room.waiting = false;
    await tester.tap(find.text('کلاس هنوز شروع نشده · بررسی دوباره'));
    await tester.pumpAndSettle();
    await save(tester, '02-live-prejoin');
    await tester.tap(find.byKey(const Key('live-join')));
    await tester.pumpAndSettle();
    expect(find.text('Synthetic instructor track'), findsOneWidget);
    final beforeClock = trackBuilds;
    await tester.pump(const Duration(seconds: 3));
    expect(trackBuilds, beforeClock);
    expect(find.byTooltip('روشن کردن دوربین'), findsNothing);
    expect(find.text('بازپخش'), findsNothing);
    expect(find.text('اشتراک‌گذاری صفحه'), findsNothing);
    await save(tester, '03-live-desktop');
    await tester.tap(find.byTooltip('بالا بردن دست'));
    await tester.pumpAndSettle();
    expect(room.commands.single.kind, LiveCommandKind.hand);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpAndSettle();
    expect(room.joins, 1);
    expect(find.byKey(const Key('live-chat')), findsOneWidget);
    await save(tester, '04-live-mobile');
    await tester.tap(find.byTooltip('حالت تمرکز'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('live-chat')), findsNothing);
    await tester.binding.setSurfaceSize(const Size(844, 390));
    await tester.pumpAndSettle();
    await save(tester, '05-live-focus');
    room.events.add(room.snapshot(LivePhase.reconnecting));
    await tester.pumpAndSettle();
    expect(find.text('Synthetic instructor track'), findsNothing);
    await save(tester, '06-live-reconnect');
    final closeGate = room.closeGate = Completer<void>();
    await tester.tap(find.byKey(const Key('live-leave')));
    await tester.pumpAndSettle();
    expect(left, isTrue);
    expect(room.closes, 1);
    expect(closeGate.isCompleted, isFalse);
    expect(find.text('Synthetic instructor track'), findsNothing);
    // Exercise the intentionally stalled transport through the entire
    // bounded cleanup deadline, not just the first settled UI frame.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    expect(closeGate.isCompleted, isFalse);
    expect(room.closes, 1);
    closeGate.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
