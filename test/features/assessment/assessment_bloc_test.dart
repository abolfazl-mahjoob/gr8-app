import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/assessment/domain/assessment.dart';
import 'package:gr8_app/features/assessment/presentation/assessment_bloc.dart';
import 'package:gr8_app/features/learning/domain/learning.dart';

import '../learning/learning_fixture.dart';

void main() {
  test(
    'ambiguous start and submit retry exact ids and answers; grade server-only',
    () async {
      final source = FixtureAssessment()..loseStart = true;
      final bloc = AssessmentBloc(LearningLibrary(), source, assessment);
      addTearDown(bloc.close);
      await bloc.start();
      expect(bloc.state.stage, AssessmentStage.overview);
      await bloc.begin();
      expect(bloc.state.problem, LearningProblem.unavailable);
      await bloc.begin();
      expect(source.starts.length, 2);
      expect(source.starts.first, source.starts.last);
      expect(bloc.state.attempt!.number, 1);
      bloc.answer(LearnerAnswer('q1', option: 'foreign'));
      expect(bloc.state.answers, isEmpty);
      bloc.answer(LearnerAnswer('q1', option: 'a'));
      bloc.answer(LearnerAnswer('q2', text: 'پاسخ'));
      source.loseSubmit = true;
      await bloc.submit();
      expect(bloc.state.frozen, isTrue);
      expect(bloc.state.attempt!.result, isNull);
      bloc.answer(LearnerAnswer('q1', option: 'b'));
      expect(bloc.state.answers['q1']!.option, 'a');
      await bloc.submit();
      expect(source.submissions.length, 2);
      expect(source.submissions.first, same(source.submissions.last));
      expect(bloc.state.stage, AssessmentStage.finished);
      expect(bloc.state.attempt!.result!.earned, 4);
      expect(bloc.state.attempt!.result!.passed, isTrue);
      expect(bloc.state.definition, isNull);
      expect(bloc.state.answers, isEmpty);
    },
  );

  test('essay is pending without invented marks', () async {
    final source = FixtureAssessment()..manual = true;
    final bloc = AssessmentBloc(LearningLibrary(), source, assessment);
    addTearDown(bloc.close);
    await bloc.start();
    await bloc.begin();
    bloc.answer(LearnerAnswer('q2', text: 'پاسخ تشریحی'));
    await bloc.submit();
    expect(bloc.state.attempt!.stage, AttemptStage.submitted);
    expect(bloc.state.attempt!.result, isNull);
  });

  test('denial and mismatched scope fail closed', () async {
    final deniedSource = FixtureAssessment();
    final library = LearningLibrary()..denied = true;
    final denied = AssessmentBloc(library, deniedSource, assessment);
    addTearDown(denied.close);
    addTearDown(deniedSource.close);
    await denied.start();
    expect(denied.state.problem, LearningProblem.denied);
    expect(deniedSource.starts, isEmpty);
    library.denied = false;
    final wrong = FixtureAssessment()..wrongScope = true;
    final bloc = AssessmentBloc(library, wrong, assessment);
    addTearDown(bloc.close);
    await bloc.start();
    expect(bloc.state.stage, AssessmentStage.blocked);
    expect(bloc.state.definition, isNull);
  });

  test('invalidation erases active questions and answers', () async {
    final source = FixtureAssessment();
    final bloc = AssessmentBloc(LearningLibrary(), source, assessment);
    addTearDown(bloc.close);
    await bloc.start();
    await bloc.begin();
    bloc.answer(LearnerAnswer('q1', option: 'a'));
    final blocked = bloc.stream.firstWhere(
      (state) => state.stage == AssessmentStage.blocked,
    );
    source.events.add(LearningProblem.denied);
    final state = await blocked;
    expect(state.answers, isEmpty);
    expect(state.definition, isNull);
    await bloc.submit();
    expect(source.submissions, isEmpty);
  });
}
