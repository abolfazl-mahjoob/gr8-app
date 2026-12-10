import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/learning/presentation/learning_bloc.dart';
import 'package:gr8_app/features/library/presentation/lesson_support.dart';

import '../../demo_main.dart' show DemoLearning, DemoLibrary;
import '../learning/learning_fixture.dart' as fixture;

void main() {
  testWidgets('scoped demo completion and notes', (tester) async {
    final access = DemoLearning();
    final detail = await DemoLibrary().readCourse(fixture.course);
    final lessons = detail.sections.expand((section) => section.lessons);
    final bloc = (await tester.runAsync(() async {
      final owner = LearningBloc(access, fixture.course, lessons);
      await owner.start();
      return owner;
    }))!;
    addTearDown(() async {
      if (!bloc.isClosed) {
        await bloc.close().timeout(const Duration(seconds: 5));
      }
    });
    final lesson = lessons.firstWhere((item) => item.ref == fixture.video);
    final position = ValueNotifier<Duration?>(const Duration(seconds: 23));
    addTearDown(position.dispose);
    var paths = 0;
    var next = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: StreamBuilder<LearningState>(
              stream: bloc.stream,
              builder: (context, snapshot) => LessonSupport(
                lesson: lesson,
                learning: bloc,
                position: position,
                onPrevious: null,
                onNext: () => next++,
                onPath: () => paths++,
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('00:23'), findsOneWidget);
    final previous = find.widgetWithText(OutlinedButton, 'درس قبلی');
    expect(tester.widget<OutlinedButton>(previous).onPressed, isNull);
    await tester.tap(find.text('مسیر یادگیری'));
    await tester.tap(find.text('بعدی'));
    expect(paths, 1);
    expect(next, 1);
    await tester.tap(find.byKey(const Key('lesson-completion-action')));
    await tester.pumpAndSettle();
    expect(bloc.state.snapshot?.progress(fixture.video)?.completed, isTrue);
    expect(await bloc.completeDemoLesson(fixture.locked), isFalse);
    final title = find.byKey(const Key('lesson-note-title'));
    final body = find.byKey(const Key('lesson-note-text'));
    await tester.ensureVisible(title);
    await tester.enterText(title, 'عنوان نمونه');
    await tester.pump();
    await tester.ensureVisible(body);
    await tester.pump();
    final save = find.byKey(const Key('lesson-note-save'));
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tester.enterText(body, 'متن نمونه');
    // Apply the onChanged rebuild before testing or tapping the enabled CTA.
    await tester.pump();
    expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
    await tester.ensureVisible(save);
    await tester.pump();
    await tester.tap(save);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('یادداشت نمونه در همین اجرا ذخیره شد.'), findsOneWidget);
    final notes = access.notes[fixture.video];
    expect(notes, hasLength(1));
    final note = notes!.single;
    expect(note.text, 'متن نمونه');
    expect(note.position, const Duration(seconds: 23));
    expect(access.notes.containsKey(fixture.assessment), isFalse);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.runAsync(() async {
      await bloc.close().timeout(const Duration(seconds: 5));
    });
    expect(bloc.isClosed, isTrue, reason: 'lesson session must close');
    expect(tester.takeException(), isNull);
  });
}
