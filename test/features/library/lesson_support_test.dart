import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/learning/presentation/learning_bloc.dart';
import 'package:gr8_app/features/library/presentation/lesson_support.dart';

import '../../demo_main.dart' show DemoLearning, DemoLibrary;
import '../learning/learning_fixture.dart' as fixture;

void main() {
  testWidgets('scoped demo completion and notes', (tester) async {
    final library = DemoLibrary();
    final detail = await library.readCourse(fixture.course);
    final access = DemoLearning();
    final lessons = detail.sections.expand((section) => section.lessons);
    final bloc = LearningBloc(access, fixture.course, lessons);
    await bloc.start();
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
    expect(
      tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'درس قبلی'),
      ).onPressed,
      isNull,
    );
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
    await tester.ensureVisible(body);
    await tester.enterText(body, 'متن نمونه');
    await tester.ensureVisible(find.byKey(const Key('lesson-note-save')));
    await tester.tap(find.byKey(const Key('lesson-note-save')));
    await tester.pumpAndSettle();
    final note = access.notes[fixture.video]!.single;
    expect(note.text, 'متن نمونه');
    expect(note.position, const Duration(seconds: 23));
    expect(access.notes.containsKey(fixture.assessment), isFalse);
    await tester.pumpWidget(const SizedBox());
    await bloc.close();
    expect(tester.takeException(), isNull);
  });
}
