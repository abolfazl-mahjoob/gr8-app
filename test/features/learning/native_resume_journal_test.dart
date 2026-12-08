import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:gr8_app/core/network/api_origin.dart';
import 'package:gr8_app/features/learning/data/native_resume_journal.dart';
import 'package:gr8_app/features/learning/domain/learning.dart';

import 'learning_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test(
    'native journal serializes writes, rejects reuse, scopes and clears',
    () async {
      const binding = (
        account: 'fixture-account',
        device: 'fixture-device',
        course: course,
      );
      const foreign = (
        account: 'other-account',
        device: 'fixture-device',
        course: course,
      );
      final origin = ApiOrigin.parse('https://example.invalid');
      final journal = NativeResumeJournal(origin, binding);
      final first = ResumeIntent(
        id: 'event-one',
        lesson: video,
        expectedRevision: 0,
        position: const Duration(seconds: 30),
      );
      final next = ResumeIntent(
        id: 'event-two',
        lesson: video,
        expectedRevision: 1,
        position: const Duration(seconds: 45),
      );
      await Future.wait([
        journal.put(binding, first),
        journal.put(binding, next),
      ]);
      final reopened = NativeResumeJournal(origin, binding);
      final values = await reopened.pending(binding);
      expect(values.map((event) => event.id), ['event-one', 'event-two']);
      await journal.put(binding, first);
      expect((await journal.pending(binding)).length, 2);
      await expectLater(
        journal.put(
          binding,
          ResumeIntent(
            id: first.id,
            lesson: video,
            expectedRevision: 0,
            position: Duration.zero,
          ),
        ),
        throwsA(isA<LearningFailure>()),
      );
      await expectLater(
        journal.pending(foreign),
        throwsA(isA<LearningFailure>()),
      );
      expect(
        await NativeResumeJournal(origin, foreign).pending(foreign),
        isEmpty,
      );
      await journal.remove(binding, first.id);
      expect((await reopened.pending(binding)).single.id, next.id);
      await journal.lockAndClear();
      expect(await reopened.pending(binding), isEmpty);
      await expectLater(
        journal.put(binding, first),
        throwsA(isA<LearningFailure>()),
      );
    },
  );
}
