import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/design_system/components/gr8_icon.dart';
import 'package:gr8_app/design_system/layouts/gr8_lazy_rows.dart';
import 'package:gr8_app/design_system/layouts/gr8_workspace.dart';
import 'package:gr8_app/features/player/domain/video_playback.dart';

void main() {
  testWidgets('large catalog builds visible rows rather than all cards', (
    tester,
  ) async {
    final built = <int>{};
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Gr8Workspace.slivers(
          title: 'Catalog',
          slivers: [
            Gr8LazyRows(
              itemCount: 500,
              twoColumnsAt: 700,
              itemBuilder: (context, index) {
                built.add(index);
                return SizedBox(height: 100, child: Text('Course $index'));
              },
            ),
          ],
        ),
      ),
    );
    expect(built.length, lessThan(30));
    expect(find.text('Course 499'), findsNothing);
    tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position
        .jumpTo(1200);
    await tester.pumpAndSettle();
    expect(built.any((index) => index >= 10), isTrue);
    expect(built.length, lessThan(50));
    expect(tester.takeException(), isNull);
  });

  testWidgets('remote select activates an enabled navigation destination', (
    tester,
  ) async {
    var opened = 0;
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Gr8Workspace(
          title: 'Workspace',
          destinations: [
            Gr8Destination(
              label: 'Library',
              glyph: Gr8Glyph.bookOpen,
              onTap: () => opened++,
            ),
            const Gr8Destination(
              label: 'Unavailable',
              glyph: Gr8Glyph.lock,
              onTap: null,
            ),
          ],
          child: const Text('Content'),
        ),
      ),
    );
    Focus.of(tester.element(find.text('Library'))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pump();
    expect(opened, 1);
    expect(tester.takeException(), isNull);
  });

  test('duplicate native frames are distinguished from status changes', () {
    const frame = PlaybackFrame(position: Duration(seconds: 2), playing: true);
    expect(
      frame.sameValues(
        const PlaybackFrame(position: Duration(seconds: 2), playing: true),
      ),
      isTrue,
    );
    expect(
      frame.sameValues(
        const PlaybackFrame(
          position: Duration(seconds: 2),
          playing: true,
          buffering: true,
        ),
      ),
      isFalse,
    );
    expect(
      frame.sameValues(
        const PlaybackFrame(position: Duration(seconds: 3), playing: true),
      ),
      isFalse,
    );
  });
}
