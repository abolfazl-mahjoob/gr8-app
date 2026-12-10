import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/library/presentation/lesson_support.dart';

import '../learning/learning_fixture.dart' as fixture;

void main() {
  testWidgets('unavailable lesson mutations fail closed', (tester) async {
    final position = ValueNotifier<Duration?>(const Duration(seconds: 23));
    addTearDown(position.dispose);
    var paths = 0;
    var next = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LessonSupport(
              lesson: fixture.videoItem,
              learning: null,
              position: position,
              onPrevious: null,
              onNext: () => next++,
              onPath: () => paths++,
            ),
          ),
        ),
      ),
    );
    expect(find.text('00:23'), findsOneWidget);
    final previous = find.widgetWithText(OutlinedButton, 'درس قبلی');
    expect(tester.widget<OutlinedButton>(previous).onPressed, isNull);
    final complete = find.byKey(const Key('lesson-completion-action'));
    final save = find.byKey(const Key('lesson-note-save'));
    expect(tester.widget<FilledButton>(complete).onPressed, isNull);
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    final body = find.byKey(const Key('lesson-note-text'));
    expect(tester.widget<TextField>(body).enabled, isFalse);
    await tester.tap(find.text('مسیر یادگیری'));
    await tester.tap(find.text('بعدی'));
    expect(paths, 1);
    expect(next, 1);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });
}
