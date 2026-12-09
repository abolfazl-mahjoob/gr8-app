// Local demo composition root; never imported by lib/main.dart.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gr8_app/app/app.dart';
import 'package:gr8_app/app/bootstrap/dependencies.dart';
import 'package:gr8_app/features/auth/data/identity_repository.dart';
import 'package:gr8_app/features/auth/domain/identity.dart';
import 'package:gr8_app/features/communication/domain/activity.dart';
import 'package:gr8_app/features/library/domain/library.dart';
import 'package:gr8_app/features/learning/domain/learning.dart';
import 'package:gr8_app/features/assessment/domain/assessment.dart';
import 'package:gr8_app/features/live/domain/live.dart';
import 'package:gr8_app/features/live/presentation/live_page.dart';
import 'package:gr8_app/features/player/domain/playback.dart';
import 'package:gr8_app/features/player/domain/video_playback.dart';
import 'package:gr8_app/features/settings/data/theme_preferences.dart';

import 'features/auth/support/test_identity.dart';
import 'features/communication/activity_fixture.dart';
import 'features/discovery/support/review_source.dart';
import 'features/documents/document_fixture.dart' as reader;
import 'features/learning/learning_fixture.dart' as study;
import 'features/library/support/review_library_source.dart' as catalog;
import 'features/live/live_fixture.dart' as live;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // No environment-supplied API origin, secure storage or real account.
  final gateway = DemoGateway();
  final vault = TestVault()..token = List.filled(43, 'a').join();
  final documents = reader.FixtureDocumentAccess(
    await reader.createReaderFixture(),
  );
  configureDependencies(
    apiOrigin: '',
    identity: IdentityRepository(gateway: gateway, vault: vault),
    discovery: ReviewDiscoverySource(),
    library: DemoLibrary(),
    playback: const DemoMedia(),
    audio: const DemoMedia(audio: true),
    documents: documents,
    learning: DemoLearning(),
    assessment: DemoAssessment(),
    live: LiveClient(
      access: DemoLive(),
      trackBuilder: (_, _, _) => const ColoredBox(
        color: Color(0xFF18233E),
        child: Center(
          child: Text(
            'GR8 Academy · Demo class',
            style: TextStyle(color: Colors.white),
          ),
        ),
      ),
    ),
    activity: DemoActivity(),
    themePreferences: DemoTheme(),
  );
  runApp(const Gr8App());
}

class DemoGateway implements IdentityGateway {
  final identity = SessionIdentity(
    accountId: 'demo-account',
    sessionId: 'demo-session',
    deviceId: 'demo-device',
    expiresAt: DateTime.now().add(const Duration(days: 1)),
  );
  int serial = 0;

  SessionCredentials _credentials() {
    serial++;
    return SessionCredentials(
      identity: identity,
      accessToken: 'demo-only-$serial',
      refreshToken: serial.toString().padLeft(43, '0'),
      accessExpiresAt: identity.expiresAt,
    );
  }

  @override
  Future<SessionCredentials> refresh(String refreshToken) async =>
      _credentials();

  @override
  Future<SessionIdentity> current(String accessToken) async => identity;

  @override
  Future<ChallengeTicket> requestChallenge(AuthIntent intent) async =>
      ChallengeTicket(
        id: 'demo-challenge',
        intent: intent,
        expiresAt: DateTime.now().add(const Duration(minutes: 5)),
      );

  @override
  Future<SessionCredentials> verifyChallenge(
    ChallengeTicket ticket,
    String code,
  ) async {
    if (code != '123456') {
      throw const IdentityFailure(IdentityError.invalidInput);
    }
    return _credentials();
  }

  @override
  Future<DeviceSessions> listSessions(String accessToken) async =>
      DeviceSessions(
        sessions: [
          DeviceSession(
            sessionId: identity.sessionId,
            deviceId: identity.deviceId,
            label: 'GR8 · Demo',
            createdAt: DateTime.now(),
            expiresAt: identity.expiresAt,
            current: true,
          ),
        ],
        truncated: false,
      );

  @override
  Future<void> revoke(
    String accessToken,
    RevocationMode mode, {
    String? target,
  }) async {}
}

class DemoTheme implements ThemePreferences {
  ThemeMode? mode;
  @override
  Future<ThemeMode?> load() async => mode;
  @override
  Future<bool> save(ThemeMode value) async {
    mode = value;
    return true;
  }
}

const demoVideo = LibraryLesson(
  ref: catalog.lessonRef,
  title: 'ویدیوی نمونه · ۳ دقیقه',
  kind: LessonKind.video,
  access: LibraryAccess.allowed,
  durationSeconds: 180,
);

LibraryLesson _mediaDuration(LibraryLesson item) =>
    item.kind == LessonKind.video || item.kind == LessonKind.audio
    ? LibraryLesson(
        ref: item.ref,
        title: item.title,
        kind: item.kind,
        access: item.access,
        durationSeconds: 180,
        completed: item.completed,
      )
    : item;

class DemoLibrary implements LibrarySource {
  final _reader = reader.ReaderLibrary();
  final _study = study.LearningLibrary();

  Future<List<LibraryCourseDetail>> _courses() async {
    final book = await _reader.readCourse(reader.readerCourse);
    final exam = await _study.readCourse(study.course);
    return [
      LibraryCourseDetail(
        course: catalog.sampleCourse,
        sections: [
          LibrarySection(
            id: 'demo-intro',
            title: 'فصل اول — شروع یادگیری',
            lessons: const [
              demoVideo,
              LibraryLesson(
                ref: catalog.lockedLessonRef,
                title: 'درس قفل‌شده',
                kind: LessonKind.document,
                access: LibraryAccess.denied,
              ),
            ],
          ),
        ],
        resume: demoVideo.ref,
      ),
      LibraryCourseDetail(
        course: book.course,
        sections: [
          for (final section in book.sections)
            LibrarySection(
              id: section.id,
              title: section.title,
              lessons: section.lessons.map(_mediaDuration),
            ),
        ],
        resume: reader.readerLesson,
      ),
      LibraryCourseDetail(
        course: exam.course,
        sections: [
          for (final section in exam.sections)
            LibrarySection(
              id: section.id,
              title: section.title,
              lessons: [
                ...section.lessons.map(_mediaDuration),
                const LibraryLesson(
                  ref: live.liveLesson,
                  title: 'کلاس زنده آزمایشی',
                  kind: LessonKind.live,
                  access: LibraryAccess.allowed,
                ),
              ],
            ),
        ],
        resume: study.video,
      ),
      LibraryCourseDetail(course: catalog.lockedCourse, sections: []),
    ];
  }

  @override
  Future<LibraryPageData> readLibrary(
    LibraryQuery query, {
    String? cursor,
  }) async {
    final all = await _courses();
    final term = query.term.trim().toLowerCase();
    return LibraryPageData(
      courses: all
          .map((detail) => detail.course)
          .where(
            (course) =>
                (term.isEmpty ||
                    '${course.title} ${course.subtitle}'.toLowerCase().contains(
                      term,
                    )) &&
                switch (query.filter) {
                  LibraryFilter.all => true,
                  LibraryFilter.active =>
                    course.access == LibraryAccess.allowed,
                  LibraryFilter.completed => course.progressPercent == 100,
                },
          ),
    );
  }

  @override
  Future<LibraryCourseDetail> readCourse(CourseRef ref) async {
    for (final detail in await _courses()) {
      if (detail.course.ref == ref) return detail;
    }
    throw const LibraryFailure(LibraryError.denied);
  }

  @override
  Future<LibraryLessonDetail> readLesson(LessonRef ref) async {
    final detail = await readCourse(ref.course);
    for (final section in detail.sections) {
      for (final item in section.lessons) {
        if (item.ref == ref) {
          return LibraryLessonDetail(
            ref: ref,
            access: item.access,
            lesson: item.access == LibraryAccess.allowed ? item : null,
          );
        }
      }
    }
    return LibraryLessonDetail(ref: ref, access: LibraryAccess.denied);
  }

  @override
  Future<List<LibrarySubscription>> readSubscriptions() =>
      catalog.ReviewLibrarySource().readSubscriptions();
}

class DemoMedia implements MediaPlaybackAccess {
  const DemoMedia({this.audio = false});
  final bool audio;

  @override
  Future<VideoPlaybackSession> authorize(LessonRef lesson) async {
    final detail = await DemoLibrary().readLesson(lesson);
    if (detail.access != LibraryAccess.allowed ||
        detail.lesson?.kind != (audio ? LessonKind.audio : LessonKind.video)) {
      throw const PlaybackFailure(PlaybackProblem.denied);
    }
    return VideoPlaybackSession(
      lesson: lesson,
      source: DemoMediaSource(audio ? 'audio' : 'video'),
    );
  }
}

class DemoMediaSource implements AuthorizedPlaybackSource {
  DemoMediaSource(this.folder);
  final String folder;
  final _events = StreamController<PlaybackProblem>.broadcast();
  bool _closed = false;
  @override
  DateTime expiresAt = DateTime.now().add(const Duration(hours: 1));
  @override
  String get watermark => 'GR8 · DEMO OFFLINE';
  @override
  Stream<PlaybackProblem> get invalidations => _events.stream;

  @override
  Stream<List<int>> read(String object, PlaybackObjectKind kind) async* {
    final valid = switch (kind) {
      PlaybackObjectKind.manifest => RegExp(
        r'^(master\.m3u8|v[01]/index\.m3u8)
    }
    final data = await rootBundle.load('assets/demo/$folder/$object');
    if (_closed) throw const PlaybackFailure(PlaybackProblem.denied);
    yield data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  @override
  Future<void> renew() async {
    expiresAt = DateTime.now().add(const Duration(hours: 1));
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _events.close();
  }
}

class DemoActivity implements ActivityAccess {
  FixtureActivity? _store;
  @override
  Future<ActivitySession> authorize(SessionIdentity identity) async {
    final owner = _store ??= FixtureActivity(identity);
    return DemoActivitySession(owner);
  }
}

/// One local store, distinct route-scoped subscriptions. Closing a screen
/// does not close the shared synthetic state used by the home/library HUDs.
class DemoActivitySession implements ActivitySession {
  DemoActivitySession(this.owner);
  final FixtureActivity owner;
  bool _closed = false;
  @override
  SessionIdentity get binding => owner.binding;
  @override
  Stream<void> get invalidations => owner.invalidations;
  @override
  Stream<ActivitySnapshot> get changes => owner.changes;
  void _check() {
    if (_closed) throw const ActivityFailure(ActivityProblem.denied);
  }

  @override
  Future<ActivitySnapshot> read() async {
    _check();
    return owner.snapshot();
  }

  @override
  Future<ActivitySnapshot> expand(ActivityPageRequest request) async {
    _check();
    return owner.expand(request);
  }

  @override
  Future<ActivityReceipt> perform(ActivityCommand command) async {
    _check();
    final receipt = await owner.perform(command);
    owner.updates.add(receipt.snapshot);
    return receipt;
  }

  @override
  Future<void> close() async {
    _closed = true;
  }
}

class DemoLearning implements LearningAccess {
  final journal = study.FixtureJournal();
  final resumes = <LessonRef, LessonProgress>{};
  final receipts = <String, ResumeReceipt>{};
  @override
  Future<AuthorizedLearning> authorize(CourseRef course) async =>
      DemoLearningSession(this, await DemoLibrary().readCourse(course));
}

class DemoLearningSession implements AuthorizedLearning {
  DemoLearningSession(this.owner, this.detail);
  final DemoLearning owner;
  final LibraryCourseDetail detail;
  final events = StreamController<LearningProblem>.broadcast();
  bool closed = false;
  @override
  LearningBinding get binding => (
    account: 'demo-account',
    device: 'demo-device',
    course: detail.course.ref,
  );
  @override
  ResumeJournal get journal => owner.journal;
  @override
  DateTime expiresAt = DateTime.now().add(const Duration(hours: 1));
  @override
  Stream<LearningProblem> get invalidations => events.stream;
  @override
  Future<LearningSnapshot> read() async {
    final lessons = [
      for (final section in detail.sections)
        for (final item in section.lessons)
          if (item.access == LibraryAccess.allowed)
            owner.resumes[item.ref] ??
                LessonProgress(
                  lesson: item.ref,
                  revision: 0,
                  resume: Duration.zero,
                  completed: item.completed ?? false,
                ),
    ];
    return LearningSnapshot(
      course: detail.course.ref,
      percent: detail.course.progressPercent ?? 0,
      requiredCount: lessons.length,
      completedCount: lessons.where((item) => item.completed).length,
      next: detail.resume,
      lessons: lessons,
      certificate: CertificateView(
        course: detail.course.ref,
        stage: CertificateStage.unavailable,
      ),
    );
  }

  @override
  Future<ResumeReceipt> recordResume(ResumeIntent intent) async {
    final previous = owner.receipts[intent.id];
    if (previous != null) return previous;
    final old = owner.resumes[intent.lesson];
    final applied = (old?.revision ?? 0) == intent.expectedRevision;
    if (applied) {
      owner.resumes[intent.lesson] = LessonProgress(
        lesson: intent.lesson,
        revision: intent.expectedRevision + 1,
        resume: intent.position,
        completed: old?.completed ?? false,
      );
    }
    return owner.receipts[intent.id] = ResumeReceipt(
      intent.id,
      intent.lesson,
      applied ? ResumeOutcome.applied : ResumeOutcome.conflict,
    );
  }

  @override
  Future<void> renew() async {
    expiresAt = DateTime.now().add(const Duration(hours: 1));
  }

  @override
  Future<void> close() async {
    if (closed) return;
    closed = true;
    await events.close();
  }
}

class DemoAssessment implements AssessmentAccess {
  @override
  Future<AuthorizedAssessment> authorize(LessonRef lesson) async {
    if (lesson != study.assessment) {
      throw const LearningFailure(LearningProblem.denied);
    }
    return study.FixtureAssessment();
  }
}

class DemoLive implements LiveAccess {
  @override
  Future<LiveSession> authorize(LessonRef lesson) async {
    if (lesson != live.liveLesson) throw StateError('Unknown demo class');
    return live.FixtureRoom();
  }
}
,
      ).hasMatch(object),
      PlaybackObjectKind.segment => RegExp(
        r'^v[01]/seg-[0-9]{6}\.ts
    }
    final data = await rootBundle.load('assets/demo/$folder/$object');
    if (_closed) throw const PlaybackFailure(PlaybackProblem.denied);
    yield data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  @override
  Future<void> renew() async {
    expiresAt = DateTime.now().add(const Duration(hours: 1));
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _events.close();
  }
}

class DemoActivity implements ActivityAccess {
  FixtureActivity? _store;
  @override
  Future<ActivitySession> authorize(SessionIdentity identity) async {
    final owner = _store ??= FixtureActivity(identity);
    return DemoActivitySession(owner);
  }
}

/// One local store, distinct route-scoped subscriptions. Closing a screen
/// does not close the shared synthetic state used by the home/library HUDs.
class DemoActivitySession implements ActivitySession {
  DemoActivitySession(this.owner);
  final FixtureActivity owner;
  bool _closed = false;
  @override
  SessionIdentity get binding => owner.binding;
  @override
  Stream<void> get invalidations => owner.invalidations;
  @override
  Stream<ActivitySnapshot> get changes => owner.changes;
  void _check() {
    if (_closed) throw const ActivityFailure(ActivityProblem.denied);
  }

  @override
  Future<ActivitySnapshot> read() async {
    _check();
    return owner.snapshot();
  }

  @override
  Future<ActivitySnapshot> expand(ActivityPageRequest request) async {
    _check();
    return owner.expand(request);
  }

  @override
  Future<ActivityReceipt> perform(ActivityCommand command) async {
    _check();
    final receipt = await owner.perform(command);
    owner.updates.add(receipt.snapshot);
    return receipt;
  }

  @override
  Future<void> close() async {
    _closed = true;
  }
}

class DemoLearning implements LearningAccess {
  final journal = study.FixtureJournal();
  final resumes = <LessonRef, LessonProgress>{};
  final receipts = <String, ResumeReceipt>{};
  @override
  Future<AuthorizedLearning> authorize(CourseRef course) async =>
      DemoLearningSession(this, await DemoLibrary().readCourse(course));
}

class DemoLearningSession implements AuthorizedLearning {
  DemoLearningSession(this.owner, this.detail);
  final DemoLearning owner;
  final LibraryCourseDetail detail;
  final events = StreamController<LearningProblem>.broadcast();
  bool closed = false;
  @override
  LearningBinding get binding => (
    account: 'demo-account',
    device: 'demo-device',
    course: detail.course.ref,
  );
  @override
  ResumeJournal get journal => owner.journal;
  @override
  DateTime expiresAt = DateTime.now().add(const Duration(hours: 1));
  @override
  Stream<LearningProblem> get invalidations => events.stream;
  @override
  Future<LearningSnapshot> read() async {
    final lessons = [
      for (final section in detail.sections)
        for (final item in section.lessons)
          if (item.access == LibraryAccess.allowed)
            owner.resumes[item.ref] ??
                LessonProgress(
                  lesson: item.ref,
                  revision: 0,
                  resume: Duration.zero,
                  completed: item.completed ?? false,
                ),
    ];
    return LearningSnapshot(
      course: detail.course.ref,
      percent: detail.course.progressPercent ?? 0,
      requiredCount: lessons.length,
      completedCount: lessons.where((item) => item.completed).length,
      next: detail.resume,
      lessons: lessons,
      certificate: CertificateView(
        course: detail.course.ref,
        stage: CertificateStage.unavailable,
      ),
    );
  }

  @override
  Future<ResumeReceipt> recordResume(ResumeIntent intent) async {
    final previous = owner.receipts[intent.id];
    if (previous != null) return previous;
    final old = owner.resumes[intent.lesson];
    final applied = (old?.revision ?? 0) == intent.expectedRevision;
    if (applied) {
      owner.resumes[intent.lesson] = LessonProgress(
        lesson: intent.lesson,
        revision: intent.expectedRevision + 1,
        resume: intent.position,
        completed: old?.completed ?? false,
      );
    }
    return owner.receipts[intent.id] = ResumeReceipt(
      intent.id,
      intent.lesson,
      applied ? ResumeOutcome.applied : ResumeOutcome.conflict,
    );
  }

  @override
  Future<void> renew() async {
    expiresAt = DateTime.now().add(const Duration(hours: 1));
  }

  @override
  Future<void> close() async {
    if (closed) return;
    closed = true;
    await events.close();
  }
}

class DemoAssessment implements AssessmentAccess {
  @override
  Future<AuthorizedAssessment> authorize(LessonRef lesson) async {
    if (lesson != study.assessment) {
      throw const LearningFailure(LearningProblem.denied);
    }
    return study.FixtureAssessment();
  }
}

class DemoLive implements LiveAccess {
  @override
  Future<LiveSession> authorize(LessonRef lesson) async {
    if (lesson != live.liveLesson) throw StateError('Unknown demo class');
    return live.FixtureRoom();
  }
}
,
      ).hasMatch(object),
      PlaybackObjectKind.key => RegExp(r'^keys/key-[0-9]{6}
    }
    final data = await rootBundle.load('assets/demo/$folder/$object');
    if (_closed) throw const PlaybackFailure(PlaybackProblem.denied);
    yield data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  @override
  Future<void> renew() async {
    expiresAt = DateTime.now().add(const Duration(hours: 1));
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _events.close();
  }
}

class DemoActivity implements ActivityAccess {
  FixtureActivity? _store;
  @override
  Future<ActivitySession> authorize(SessionIdentity identity) async {
    final owner = _store ??= FixtureActivity(identity);
    return DemoActivitySession(owner);
  }
}

/// One local store, distinct route-scoped subscriptions. Closing a screen
/// does not close the shared synthetic state used by the home/library HUDs.
class DemoActivitySession implements ActivitySession {
  DemoActivitySession(this.owner);
  final FixtureActivity owner;
  bool _closed = false;
  @override
  SessionIdentity get binding => owner.binding;
  @override
  Stream<void> get invalidations => owner.invalidations;
  @override
  Stream<ActivitySnapshot> get changes => owner.changes;
  void _check() {
    if (_closed) throw const ActivityFailure(ActivityProblem.denied);
  }

  @override
  Future<ActivitySnapshot> read() async {
    _check();
    return owner.snapshot();
  }

  @override
  Future<ActivitySnapshot> expand(ActivityPageRequest request) async {
    _check();
    return owner.expand(request);
  }

  @override
  Future<ActivityReceipt> perform(ActivityCommand command) async {
    _check();
    final receipt = await owner.perform(command);
    owner.updates.add(receipt.snapshot);
    return receipt;
  }

  @override
  Future<void> close() async {
    _closed = true;
  }
}

class DemoLearning implements LearningAccess {
  final journal = study.FixtureJournal();
  final resumes = <LessonRef, LessonProgress>{};
  final receipts = <String, ResumeReceipt>{};
  @override
  Future<AuthorizedLearning> authorize(CourseRef course) async =>
      DemoLearningSession(this, await DemoLibrary().readCourse(course));
}

class DemoLearningSession implements AuthorizedLearning {
  DemoLearningSession(this.owner, this.detail);
  final DemoLearning owner;
  final LibraryCourseDetail detail;
  final events = StreamController<LearningProblem>.broadcast();
  bool closed = false;
  @override
  LearningBinding get binding => (
    account: 'demo-account',
    device: 'demo-device',
    course: detail.course.ref,
  );
  @override
  ResumeJournal get journal => owner.journal;
  @override
  DateTime expiresAt = DateTime.now().add(const Duration(hours: 1));
  @override
  Stream<LearningProblem> get invalidations => events.stream;
  @override
  Future<LearningSnapshot> read() async {
    final lessons = [
      for (final section in detail.sections)
        for (final item in section.lessons)
          if (item.access == LibraryAccess.allowed)
            owner.resumes[item.ref] ??
                LessonProgress(
                  lesson: item.ref,
                  revision: 0,
                  resume: Duration.zero,
                  completed: item.completed ?? false,
                ),
    ];
    return LearningSnapshot(
      course: detail.course.ref,
      percent: detail.course.progressPercent ?? 0,
      requiredCount: lessons.length,
      completedCount: lessons.where((item) => item.completed).length,
      next: detail.resume,
      lessons: lessons,
      certificate: CertificateView(
        course: detail.course.ref,
        stage: CertificateStage.unavailable,
      ),
    );
  }

  @override
  Future<ResumeReceipt> recordResume(ResumeIntent intent) async {
    final previous = owner.receipts[intent.id];
    if (previous != null) return previous;
    final old = owner.resumes[intent.lesson];
    final applied = (old?.revision ?? 0) == intent.expectedRevision;
    if (applied) {
      owner.resumes[intent.lesson] = LessonProgress(
        lesson: intent.lesson,
        revision: intent.expectedRevision + 1,
        resume: intent.position,
        completed: old?.completed ?? false,
      );
    }
    return owner.receipts[intent.id] = ResumeReceipt(
      intent.id,
      intent.lesson,
      applied ? ResumeOutcome.applied : ResumeOutcome.conflict,
    );
  }

  @override
  Future<void> renew() async {
    expiresAt = DateTime.now().add(const Duration(hours: 1));
  }

  @override
  Future<void> close() async {
    if (closed) return;
    closed = true;
    await events.close();
  }
}

class DemoAssessment implements AssessmentAccess {
  @override
  Future<AuthorizedAssessment> authorize(LessonRef lesson) async {
    if (lesson != study.assessment) {
      throw const LearningFailure(LearningProblem.denied);
    }
    return study.FixtureAssessment();
  }
}

class DemoLive implements LiveAccess {
  @override
  Future<LiveSession> authorize(LessonRef lesson) async {
    if (lesson != live.liveLesson) throw StateError('Unknown demo class');
    return live.FixtureRoom();
  }
}
).hasMatch(object),
    };
    if (_closed || !valid) {
      throw const PlaybackFailure(PlaybackProblem.denied);
    }
    final data = await rootBundle.load('assets/demo/$folder/$object');
    if (_closed) throw const PlaybackFailure(PlaybackProblem.denied);
    yield data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  @override
  Future<void> renew() async {
    expiresAt = DateTime.now().add(const Duration(hours: 1));
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _events.close();
  }
}

class DemoActivity implements ActivityAccess {
  FixtureActivity? _store;
  @override
  Future<ActivitySession> authorize(SessionIdentity identity) async {
    final owner = _store ??= FixtureActivity(identity);
    return DemoActivitySession(owner);
  }
}

/// One local store, distinct route-scoped subscriptions. Closing a screen
/// does not close the shared synthetic state used by the home/library HUDs.
class DemoActivitySession implements ActivitySession {
  DemoActivitySession(this.owner);
  final FixtureActivity owner;
  bool _closed = false;
  @override
  SessionIdentity get binding => owner.binding;
  @override
  Stream<void> get invalidations => owner.invalidations;
  @override
  Stream<ActivitySnapshot> get changes => owner.changes;
  void _check() {
    if (_closed) throw const ActivityFailure(ActivityProblem.denied);
  }

  @override
  Future<ActivitySnapshot> read() async {
    _check();
    return owner.snapshot();
  }

  @override
  Future<ActivitySnapshot> expand(ActivityPageRequest request) async {
    _check();
    return owner.expand(request);
  }

  @override
  Future<ActivityReceipt> perform(ActivityCommand command) async {
    _check();
    final receipt = await owner.perform(command);
    owner.updates.add(receipt.snapshot);
    return receipt;
  }

  @override
  Future<void> close() async {
    _closed = true;
  }
}

class DemoLearning implements LearningAccess {
  final journal = study.FixtureJournal();
  final resumes = <LessonRef, LessonProgress>{};
  final receipts = <String, ResumeReceipt>{};
  @override
  Future<AuthorizedLearning> authorize(CourseRef course) async =>
      DemoLearningSession(this, await DemoLibrary().readCourse(course));
}

class DemoLearningSession implements AuthorizedLearning {
  DemoLearningSession(this.owner, this.detail);
  final DemoLearning owner;
  final LibraryCourseDetail detail;
  final events = StreamController<LearningProblem>.broadcast();
  bool closed = false;
  @override
  LearningBinding get binding => (
    account: 'demo-account',
    device: 'demo-device',
    course: detail.course.ref,
  );
  @override
  ResumeJournal get journal => owner.journal;
  @override
  DateTime expiresAt = DateTime.now().add(const Duration(hours: 1));
  @override
  Stream<LearningProblem> get invalidations => events.stream;
  @override
  Future<LearningSnapshot> read() async {
    final lessons = [
      for (final section in detail.sections)
        for (final item in section.lessons)
          if (item.access == LibraryAccess.allowed)
            owner.resumes[item.ref] ??
                LessonProgress(
                  lesson: item.ref,
                  revision: 0,
                  resume: Duration.zero,
                  completed: item.completed ?? false,
                ),
    ];
    return LearningSnapshot(
      course: detail.course.ref,
      percent: detail.course.progressPercent ?? 0,
      requiredCount: lessons.length,
      completedCount: lessons.where((item) => item.completed).length,
      next: detail.resume,
      lessons: lessons,
      certificate: CertificateView(
        course: detail.course.ref,
        stage: CertificateStage.unavailable,
      ),
    );
  }

  @override
  Future<ResumeReceipt> recordResume(ResumeIntent intent) async {
    final previous = owner.receipts[intent.id];
    if (previous != null) return previous;
    final old = owner.resumes[intent.lesson];
    final applied = (old?.revision ?? 0) == intent.expectedRevision;
    if (applied) {
      owner.resumes[intent.lesson] = LessonProgress(
        lesson: intent.lesson,
        revision: intent.expectedRevision + 1,
        resume: intent.position,
        completed: old?.completed ?? false,
      );
    }
    return owner.receipts[intent.id] = ResumeReceipt(
      intent.id,
      intent.lesson,
      applied ? ResumeOutcome.applied : ResumeOutcome.conflict,
    );
  }

  @override
  Future<void> renew() async {
    expiresAt = DateTime.now().add(const Duration(hours: 1));
  }

  @override
  Future<void> close() async {
    if (closed) return;
    closed = true;
    await events.close();
  }
}

class DemoAssessment implements AssessmentAccess {
  @override
  Future<AuthorizedAssessment> authorize(LessonRef lesson) async {
    if (lesson != study.assessment) {
      throw const LearningFailure(LearningProblem.denied);
    }
    return study.FixtureAssessment();
  }
}

class DemoLive implements LiveAccess {
  @override
  Future<LiveSession> authorize(LessonRef lesson) async {
    if (lesson != live.liveLesson) throw StateError('Unknown demo class');
    return live.FixtureRoom();
  }
}
