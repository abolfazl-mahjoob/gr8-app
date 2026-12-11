import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/library/domain/library.dart';
import 'package:gr8_app/features/player/data/hls_relay.dart';
import 'package:gr8_app/features/player/data/playback_driver.dart';
import 'package:gr8_app/features/player/domain/playback.dart';
import 'package:gr8_app/features/player/domain/video_playback.dart';
import 'package:gr8_app/features/player/presentation/playback_bloc.dart';

const ref = (course: (courseId: 'c', versionId: 'v'), lessonId: 'l');
const other = (course: (courseId: 'c', versionId: 'v'), lessonId: 'other');

class _Library implements LibrarySource {
  LibraryAccess access = LibraryAccess.allowed;
  int reads = 0;
  @override
  Future<LibraryLessonDetail> readLesson(LessonRef lesson) async {
    reads++;
    return LibraryLessonDetail(
      ref: lesson,
      access: access,
      lesson: access == LibraryAccess.allowed
          ? LibraryLesson(
              ref: lesson,
              title: 'Lesson',
              kind: LessonKind.video,
              access: access,
              durationSeconds: 100,
            )
          : null,
      resumePositionSeconds: access == LibraryAccess.allowed ? 17 : null,
    );
  }

  @override
  Future<LibraryPageData> readLibrary(LibraryQuery query, {String? cursor}) =>
      throw UnimplementedError();
  @override
  Future<LibraryCourseDetail> readCourse(CourseRef ref) =>
      throw UnimplementedError();
  @override
  Future<List<LibrarySubscription>> readSubscriptions() =>
      throw UnimplementedError();
}

class _Source implements AuthorizedPlaybackSource {
  final events = StreamController<PlaybackProblem>.broadcast();
  bool closed = false;
  int renewals = 0;
  bool qualityFixture = false;
  String watermarkValue = 'Synthetic viewer';
  @override
  DateTime expiresAt = DateTime.now().add(const Duration(minutes: 5));
  @override
  String get watermark => watermarkValue;
  @override
  Stream<PlaybackProblem> get invalidations => events.stream;
  @override
  Future<void> renew() async {
    renewals++;
    expiresAt = DateTime.now().add(const Duration(minutes: 5));
  }

  @override
  Stream<List<int>> read(String object, PlaybackObjectKind kind) async* {
    if (!qualityFixture || kind != PlaybackObjectKind.manifest) {
      throw const PlaybackFailure(PlaybackProblem.denied);
    }
    yield utf8.encode(
      '#EXTM3U\n'
      '#EXT-X-STREAM-INF:BANDWIDTH=400000\nlow/index.m3u8\n'
      '#EXT-X-STREAM-INF:BANDWIDTH=800000\nhigh/index.m3u8\n',
    );
  }

  @override
  Future<void> close() async {
    if (closed) return;
    closed = true;
    await events.close();
  }
}

class _Access implements VideoPlaybackAccess {
  final source = _Source();
  LessonRef responseRef = ref;
  int calls = 0;
  Completer<VideoPlaybackSession>? pending;

  @override
  Future<VideoPlaybackSession> authorize(LessonRef lesson) async {
    calls++;
    return pending == null
        ? VideoPlaybackSession(lesson: responseRef, source: source)
        : await pending!.future;
  }
}

class _Driver implements PlaybackDriver {
  final changes = StreamController<PlaybackFrame>.broadcast();
  final errors = StreamController<void>.broadcast();
  bool disposed = false;
  bool opened = false;
  bool played = false;
  Duration? sought;
  @override
  PlaybackFrame get frame =>
      const PlaybackFrame(duration: Duration(seconds: 100));
  @override
  Stream<PlaybackFrame> get frames => changes.stream;
  @override
  Stream<void> get failures => errors.stream;
  @override
  Future<void> open(HlsRelay relay) async {
    opened = relay.isOpen;
  }

  @override
  Future<void> play() async {
    played = true;
  }

  @override
  Future<void> pause() async {}
  @override
  Future<void> seek(Duration position) async {
    sought = position;
  }

  @override
  Future<void> setRate(double rate) async {}
  @override
  Future<void> setVolume(double volume) async {}
  @override
  Widget surface() => const SizedBox();
  @override
  Future<void> dispose() async {
    disposed = true;
    await changes.close();
    await errors.close();
  }
}

class _QualityDriver extends _Driver implements PlaybackQualityDriver {
  final selections = <int>[];

  @override
  Future<void> open(HlsRelay relay) async {
    await relay.prepare();
    await super.open(relay);
  }

  @override
  Future<void> selectRendition(HlsRelay relay, int id) async {
    relay.renditionEntry(id);
    selections.add(id);
  }
}

void main() {
  test(
    'duplicate presentation frames still check watermark validity',
    () async {
      final access = _Access();
      final driver = _Driver();
      final bloc = PlaybackBloc(
        library: _Library(),
        access: access,
        lesson: ref,
        driver: () => driver,
      );
      addTearDown(bloc.close);
      await bloc.start();
      final states = <PlaybackState>[];
      final subscription = bloc.stream.listen(states.add);
      addTearDown(subscription.cancel);
      driver.changes.add(driver.frame);
      driver.changes.add(driver.frame);
      await Future<void>.delayed(Duration.zero);
      expect(states, isEmpty);
      driver.changes.add(
        const PlaybackFrame(duration: Duration(seconds: 100), buffering: true),
      );
      await Future<void>.delayed(Duration.zero);
      expect(states.single.frame.buffering, isTrue);
      access.source.watermarkValue = '';
      final blocked = bloc.stream.firstWhere(
        (state) => state.stage == PlaybackStage.blocked,
      );
      driver.changes.add(states.single.frame);
      expect((await blocked).problem, PlaybackProblem.invalidMedia);
    },
  );

  test(
    'quality selection validates the manifest and manual override',
    () async {
      final access = _Access()..source.qualityFixture = true;
      final driver = _QualityDriver();
      final bloc = PlaybackBloc(
        library: _Library(),
        access: access,
        lesson: ref,
        driver: () => driver,
      );
      addTearDown(bloc.close);
      await bloc.start();
      expect(bloc.state.automaticQuality, isTrue);
      expect(bloc.state.selectedRendition, 0);
      expect(bloc.state.renditions.length, 2);
      await bloc.selectRendition(999);
      expect(driver.selections, isEmpty);
      expect(bloc.state.automaticQuality, isTrue);
      await bloc.selectRendition(1);
      expect(driver.selections, [1]);
      expect(bloc.state.selectedRendition, 1);
      expect(bloc.state.automaticQuality, isFalse);
      await bloc.selectRendition(null);
      expect(bloc.state.automaticQuality, isTrue);
      expect(driver.selections, [1]);
      await bloc.block(PlaybackProblem.denied);
      await bloc.selectRendition(0);
      expect(driver.selections, [1]);
      expect(driver.disposed, isTrue);
    },
  );

  test('denied metadata cannot issue a playback grant', () async {
    final library = _Library()..access = LibraryAccess.denied;
    final access = _Access();
    final driver = _Driver();
    final bloc = PlaybackBloc(
      library: library,
      access: access,
      lesson: ref,
      driver: () => driver,
    );
    addTearDown(bloc.close);
    addTearDown(access.source.close);
    addTearDown(driver.dispose);
    await bloc.start();
    expect(library.reads, 1);
    expect(access.calls, 0);
    expect(driver.opened, isFalse);
    expect(bloc.state.problem, PlaybackProblem.denied);
  });

  test('session scope mismatch fails before opening engine', () async {
    final access = _Access()..responseRef = other;
    final driver = _Driver();
    final bloc = PlaybackBloc(
      library: _Library(),
      access: access,
      lesson: ref,
      driver: () => driver,
    );
    addTearDown(bloc.close);
    addTearDown(driver.dispose);
    await bloc.start();
    expect(bloc.state.problem, PlaybackProblem.denied);
    expect(access.source.closed, isTrue);
    expect(driver.opened, isFalse);
  });

  test(
    'authorized session resumes and revocation immediately hides surface',
    () async {
      final access = _Access();
      final driver = _Driver();
      final bloc = PlaybackBloc(
        library: _Library(),
        access: access,
        lesson: ref,
        driver: () => driver,
      );
      addTearDown(bloc.close);
      await bloc.start();
      expect(bloc.state.stage, PlaybackStage.ready);
      expect(bloc.state.watermark, 'Synthetic viewer');
      expect(driver.opened, isTrue);
      await bloc.resume();
      expect(driver.sought, const Duration(seconds: 17));
      expect(driver.played, isTrue);
      final blocked = bloc.stream.firstWhere(
        (state) => state.stage == PlaybackStage.blocked,
      );
      access.source.events.add(PlaybackProblem.denied);
      await blocked;
      expect(bloc.driver, isNull);
      expect(bloc.state.watermark, isEmpty);
      await bloc.block(PlaybackProblem.denied);
      expect(driver.disposed, isTrue);
      expect(access.source.closed, isTrue);
    },
  );

  test('a grant returned after route close never opens a driver', () async {
    final access = _Access()..pending = Completer<VideoPlaybackSession>();
    final driver = _Driver();
    final bloc = PlaybackBloc(
      library: _Library(),
      access: access,
      lesson: ref,
      driver: () => driver,
    );
    addTearDown(driver.dispose);
    final start = bloc.start();
    await Future<void>.delayed(Duration.zero);
    expect(access.calls, 1);
    await bloc.close();
    access.pending!.complete(
      VideoPlaybackSession(lesson: ref, source: access.source),
    );
    await start;
    expect(access.source.closed, isTrue);
    expect(driver.opened, isFalse);
  });

  test('near-expiry lease renews without rebuilding the player', () async {
    final access = _Access();
    access.source.expiresAt = DateTime.now().add(const Duration(seconds: 25));
    final driver = _Driver();
    final bloc = PlaybackBloc(
      library: _Library(),
      access: access,
      lesson: ref,
      driver: () => driver,
    );
    addTearDown(bloc.close);
    await bloc.start();
    await Future<void>.delayed(const Duration(milliseconds: 1250));
    expect(access.source.renewals, 1);
    expect(bloc.state.stage, PlaybackStage.ready);
    expect(driver.disposed, isFalse);
  });

  test('expiry blocks the next command and releases the session', () async {
    final access = _Access();
    final driver = _Driver();
    final bloc = PlaybackBloc(
      library: _Library(),
      access: access,
      lesson: ref,
      driver: () => driver,
    );
    addTearDown(bloc.close);
    await bloc.start();
    access.source.expiresAt = DateTime.now().subtract(
      const Duration(seconds: 1),
    );
    await bloc.toggle();
    expect(bloc.state.problem, PlaybackProblem.expired);
    expect(driver.played, isFalse);
    expect(driver.disposed, isTrue);
  });
  test(
    'spoofing control characters in watermark block before engine creation',
    () async {
      final access = _Access()..source.watermarkValue = 'viewer\u202Ehidden';
      final driver = _Driver();
      final bloc = PlaybackBloc(
        library: _Library(),
        access: access,
        lesson: ref,
        driver: () => driver,
      );
      addTearDown(bloc.close);
      addTearDown(driver.dispose);
      await bloc.start();
      expect(bloc.state.problem, PlaybackProblem.invalidMedia);
      expect(driver.opened, isFalse);
      expect(access.source.closed, isTrue);
    },
  );

  test(
    'native frame stream failure hides the surface and disposes session',
    () async {
      final access = _Access();
      final driver = _Driver();
      final bloc = PlaybackBloc(
        library: _Library(),
        access: access,
        lesson: ref,
        driver: () => driver,
      );
      addTearDown(bloc.close);
      await bloc.start();
      final blocked = bloc.stream.firstWhere(
        (state) => state.stage == PlaybackStage.blocked,
      );
      driver.changes.addError(StateError('private native diagnostic'));
      expect((await blocked).problem, PlaybackProblem.unavailable);
      expect(bloc.driver, isNull);
      await bloc.block(PlaybackProblem.unavailable);
      expect(driver.disposed, isTrue);
      expect(access.source.closed, isTrue);
    },
  );
}
