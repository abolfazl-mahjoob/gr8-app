import 'dart:async';

import 'package:gr8_app/features/library/domain/library.dart';
import 'package:gr8_app/features/live/domain/live.dart';

import '../learning/learning_fixture.dart' show LearningLibrary, course;

const liveLesson = (course: course, lessonId: 'live');

final class LiveLibrary extends LearningLibraryBase {
  LiveLibrary({this.denied = false});

  final bool denied;

  @override
  Future<LibraryLessonDetail> readLesson(LessonRef ref) async =>
      LibraryLessonDetail(
        ref: ref,
        access: denied ? LibraryAccess.denied : LibraryAccess.allowed,
        lesson: denied
            ? null
            : LibraryLesson(
                ref: ref,
                title: 'کلاس زنده',
                kind: LessonKind.live,
                access: LibraryAccess.allowed,
              ),
      );
}

abstract class LearningLibraryBase implements LibrarySource {
  final _delegate = LearningLibrary();

  @override
  Future<LibraryCourseDetail> readCourse(CourseRef ref) =>
      _delegate.readCourse(ref);

  @override
  Future<LibraryPageData> readLibrary(LibraryQuery query, {String? cursor}) =>
      _delegate.readLibrary(query, cursor: cursor);

  @override
  Future<List<LibrarySubscription>> readSubscriptions() =>
      _delegate.readSubscriptions();
}

final class FixtureRoom implements LiveAccess, LiveSession {
  final events = StreamController<LiveSnapshot>.broadcast();
  final revoked = StreamController<void>.broadcast();
  final commands = <LiveCommand>[];
  int authorizations = 0;
  int joins = 0;
  int closes = 0;
  Completer<void>? closeGate;
  bool closeFinished = false;
  int revision = 0;
  bool unsafe = false;
  bool waiting = false;
  bool hand = false;
  bool audioOnly = false;
  DateTime? startedAt;

  @override
  LessonRef get lesson => liveLesson;
  @override
  String get room => 'room';
  @override
  DateTime get expiresAt => DateTime.now().add(const Duration(minutes: 5));
  @override
  Stream<LiveSnapshot> get changes => events.stream;
  @override
  Stream<void> get invalidations => revoked.stream;

  LiveSnapshot snapshot(LivePhase phase, {String? roomId, bool mic = false}) =>
      LiveSnapshot(
        lesson: lesson,
        room: roomId ?? room,
        revision: revision++,
        phase: phase,
        title: 'کلاس زنده',
        instructor: 'مدرس',
        startedAt: startedAt,
        canMicrophone: true,
        canRaiseHand: true,
        canChat: true,
        canAudioOnly: true,
        hand: hand,
        audioOnly: audioOnly,
        microphone: mic,
        primaryTrack: phase == LivePhase.connected ? 'teacher' : null,
      );

  @override
  Future<LiveSession> authorize(LessonRef lesson) async {
    authorizations++;
    return this;
  }

  @override
  Future<LiveSnapshot> read() async =>
      snapshot(waiting ? LivePhase.waiting : LivePhase.ready);

  @override
  Future<LiveSnapshot> joinMuted() async {
    joins++;
    return snapshot(LivePhase.connected, mic: unsafe);
  }

  @override
  Future<LiveSnapshot> perform(
    LiveCommand command, {
    required int expectedRevision,
  }) async {
    commands.add(command);
    if (command.kind == LiveCommandKind.hand) hand = command.enabled;
    if (command.kind == LiveCommandKind.audioOnly) audioOnly = command.enabled;
    return snapshot(LivePhase.connected);
  }

  @override
  Future<void> close() async {
    closes++;
    await closeGate?.future;
    await events.close();
    await revoked.close();
    closeFinished = true;
  }
}
