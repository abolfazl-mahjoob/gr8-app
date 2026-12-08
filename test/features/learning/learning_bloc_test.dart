import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/learning/domain/learning.dart';
import 'package:gr8_app/features/learning/presentation/learning_bloc.dart';

import 'learning_fixture.dart';

void main() {
  test(
    'resume intent is durable before send and exact retry cannot mark complete',
    () async {
      final source = FixtureLearning();
      final bloc = LearningBloc(source, course, const [
        videoItem,
        assessmentItem,
        lockedItem,
      ]);
      addTearDown(bloc.close);
      await bloc.start();
      bloc.observe(video, const Duration(seconds: 40));
      source.loseResponse = true;
      await bloc.sync();
      expect(bloc.state.pending, isTrue);
      final stored = await source.journal.pending(source.binding);
      expect(stored.single.id, source.sent.single.id);
      expect(source.revision, 1);
      expect(source.position, const Duration(seconds: 40));
      await bloc.sync();
      expect(source.sent.length, 2);
      expect(source.sent.first, same(source.sent.last));
      expect(await source.journal.pending(source.binding), isEmpty);
      expect(source.revision, 1);
      expect(bloc.state.snapshot!.progress(video)!.completed, isFalse);
      expect(bloc.state.snapshot!.percent, 0);
    },
  );

  test(
    'stale device cannot rewind resume and must acknowledge server state',
    () async {
      final source = FixtureLearning();
      final bloc = LearningBloc(source, course, const [
        videoItem,
        assessmentItem,
      ]);
      addTearDown(bloc.close);
      await bloc.start();
      bloc.observe(video, const Duration(seconds: 10));
      source.revision = 2;
      source.position = const Duration(seconds: 120);
      await bloc.sync();
      expect(bloc.state.conflicts, contains(video));
      expect(
        bloc.state.snapshot!.progress(video)!.resume,
        const Duration(seconds: 120),
      );
      bloc.observe(video, const Duration(seconds: 15));
      await bloc.sync();
      expect(source.sent.length, 1);
      bloc.acknowledgeConflict(video);
      expect(bloc.state.conflicts, isEmpty);
      expect(bloc.state.suspended, contains(video));
      bloc.observe(video, const Duration(seconds: 20));
      await bloc.sync();
      expect(source.sent.length, 1);
      expect(source.position, const Duration(seconds: 120));
      bloc.reopenLesson(video);
      bloc.observe(video, const Duration(seconds: 130));
      await bloc.sync();
      expect(source.sent.length, 2);
      expect(source.position, const Duration(seconds: 130));
    },
  );

  test('invalidation clears progress and prevents further sends', () async {
    final source = FixtureLearning();
    final bloc = LearningBloc(source, course, const [
      videoItem,
      assessmentItem,
    ]);
    addTearDown(bloc.close);
    await bloc.start();
    final blocked = bloc.stream.firstWhere(
      (state) => state.stage == LearningStage.blocked,
    );
    source.events.add(LearningProblem.denied);
    expect((await blocked).snapshot, isNull);
    bloc.observe(video, const Duration(seconds: 20));
    await bloc.sync();
    expect(source.sent, isEmpty);
  });
}
