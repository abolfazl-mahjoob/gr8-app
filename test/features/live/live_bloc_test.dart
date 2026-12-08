import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/library/domain/library.dart';
import 'package:gr8_app/features/live/domain/live.dart';
import 'package:gr8_app/features/live/presentation/live_bloc.dart';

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
  int revision = 0;
  bool unsafe = false;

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
        canMicrophone: true,
        canRaiseHand: true,
        canChat: true,
        microphone: mic,
        primaryTrack: phase == LivePhase.connected ? 'teacher' : null,
      );

  @override
  Future<LiveSession> authorize(LessonRef lesson) async {
    authorizations++;
    return this;
  }

  @override
  Future<LiveSnapshot> read() async => snapshot(LivePhase.ready);

  @override
  Future<LiveSnapshot> joinMuted() async {
    joins++;
    return snapshot(LivePhase.connected, mic: unsafe);
  }

  @override
  Future<LiveSnapshot> perform(LiveCommand command) async {
    commands.add(command);
    return snapshot(LivePhase.connected);
  }

  @override
  Future<void> close() async {
    closes++;
    await events.close();
    await revoked.close();
  }
}

void main() {
  test('denied lesson never opens a room', () async {
    final room = FixtureRoom();
    final bloc = LiveBloc(LiveLibrary(denied: true), room, liveLesson);
    await bloc.start();
    expect(bloc.state.stage, LiveStage.blocked);
    expect(room.authorizations, 0);
    await bloc.close();
    await room.close();
  });

  test('muted admission, capability gating and revocation', () async {
    final room = FixtureRoom();
    final bloc = LiveBloc(LiveLibrary(), room, liveLesson);
    await bloc.start();
    expect(bloc.session, isNull);
    await bloc.join();
    expect(room.joins, 1);
    expect(bloc.state.snapshot?.microphone, isFalse);
    expect(bloc.session, same(room));
    await bloc.perform((kind: LiveCommandKind.camera, enabled: true, value: ''));
    expect(room.commands, isEmpty);
    await bloc.perform((kind: LiveCommandKind.hand, enabled: true, value: ''));
    expect(room.commands, hasLength(1));
    room.revoked.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.stage, LiveStage.blocked);
    expect(bloc.session, isNull);
    await bloc.close();
    expect(room.closes, 1);
  });

  test('unsafe admission is terminal', () async {
    final room = FixtureRoom()..unsafe = true;
    final bloc = LiveBloc(LiveLibrary(), room, liveLesson);
    await bloc.start();
    await bloc.join();
    expect(bloc.state.stage, LiveStage.blocked);
    expect(bloc.session, isNull);
    await bloc.close();
    expect(room.closes, 1);
  });

  test('mismatched room clears admitted media', () async {
    final room = FixtureRoom();
    final bloc = LiveBloc(LiveLibrary(), room, liveLesson);
    await bloc.start();
    await bloc.join();
    room.events.add(room.snapshot(LivePhase.connected, roomId: 'wrong'));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.stage, LiveStage.blocked);
    expect(bloc.session, isNull);
    await bloc.close();
  });
}
