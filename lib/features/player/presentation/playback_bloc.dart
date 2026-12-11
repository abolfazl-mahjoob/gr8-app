import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../library/domain/library.dart';
import '../../library/domain/library_validation.dart';
import '../data/hls_relay.dart';
import '../data/playback_driver.dart';
import '../domain/adaptive_quality.dart';
import '../domain/playback.dart';
import '../domain/video_playback.dart';

enum PlaybackStage { loading, ready, blocked }

final class PlaybackState {
  const PlaybackState(
    this.stage, {
    this.title = '',
    this.watermark = '',
    this.frame = const PlaybackFrame(),
    this.resume,
    this.renditions = const [],
    this.selectedRendition,
    this.automaticQuality = false,
    this.switchingQuality = false,
    this.problem,
  });

  final PlaybackStage stage;
  final String title;
  final String watermark;
  final PlaybackFrame frame;
  final Duration? resume;
  final List<PlaybackRendition> renditions;
  final int? selectedRendition;
  final bool automaticQuality;
  final bool switchingQuality;
  final PlaybackProblem? problem;
}

/// Owns a single route-scoped session, not a global player. Once blocked,
/// never reopens; a fresh user action must reauthorize through a new instance.
final class PlaybackBloc extends Cubit<PlaybackState> {
  PlaybackBloc({
    required LibrarySource library,
    required VideoPlaybackAccess access,
    required LessonRef lesson,
    required PlaybackDriver Function() driver,
    LessonKind kind = LessonKind.video,
    void Function(Duration)? onPosition,
  }) : _onPosition = onPosition,
       _kind = kind,
       _library = library,
       _access = access,
       _offlineAccess = null,
       _lesson = lesson,
       _createDriver = driver,
       super(const PlaybackState(PlaybackStage.loading));

  PlaybackBloc.offline({
    required OfflinePlaybackAccess access,
    required LessonRef lesson,
    required PlaybackDriver Function() driver,
  }) : _onPosition = null,
       _kind = LessonKind.video,
       _library = null,
       _access = null,
       _offlineAccess = access,
       _lesson = lesson,
       _createDriver = driver,
       super(const PlaybackState(PlaybackStage.loading));

  final void Function(Duration)? _onPosition;
  bool _positionActive = false;
  final LessonKind _kind;
  final LibrarySource? _library;
  final VideoPlaybackAccess? _access;
  final OfflinePlaybackAccess? _offlineAccess;
  final LessonRef _lesson;
  final PlaybackDriver Function() _createDriver;
  AuthorizedPlaybackSource? _source;
  HlsRelay? _relay;
  PlaybackDriver? _driver;
  StreamSubscription<PlaybackProblem>? _invalidations;
  StreamSubscription<PlaybackFrame>? _frames;
  StreamSubscription<void>? _failures;
  StreamSubscription<PlaybackProblem>? _relayFailures;
  Timer? _timer;
  Future<void>? _releaseFuture;
  bool _started = false;
  bool _terminal = false;
  bool _renewing = false;
  bool _command = false;
  bool _switching = false;
  int? _selectedRendition;
  bool _automaticQuality = true;
  final _qualityClock = Stopwatch();
  final _qualityPolicy = const AdaptiveQualityPolicy();
  String _title = '';
  Duration? _resume;
  final _renewLead = Duration(seconds: 45 + Random.secure().nextInt(31));

  PlaybackDriver? get driver =>
      state.stage == PlaybackStage.ready ? _driver : null;

  bool get _valid =>
      !_terminal &&
      _source != null &&
      (_relay?.isOpen ?? true) &&
      DateTime.now().isBefore(_source!.expiresAt);

  String _watermark(AuthorizedPlaybackSource source) {
    final value = source.watermark.trim();
    if (value.isEmpty ||
        value.runes.length > 100 ||
        value.runes.any(
          (rune) =>
              rune < 32 ||
              (rune >= 127 && rune <= 159) ||
              rune == 0x2028 ||
              rune == 0x2029 ||
              (rune >= 0x202A && rune <= 0x202E) ||
              (rune >= 0x2066 && rune <= 0x2069),
        )) {
      throw const PlaybackFailure(PlaybackProblem.invalidMedia);
    }
    return value;
  }

  Future<void> start() async {
    if (_started || _terminal) return;
    _started = true;
    try {
      final VideoPlaybackSession session;
      final offline = _offlineAccess;
      if (offline != null) {
        final admitted = await offline.authorizeOffline(_lesson);
        session = VideoPlaybackSession(
          lesson: admitted.lesson,
          source: admitted.source,
        );
        _title = admitted.title;
        _resume = admitted.resume;
        if (_title.trim().isEmpty || _title.length > 300) {
          await admitted.source.close();
          throw const PlaybackFailure(PlaybackProblem.invalidMedia);
        }
      } else {
        final detail = LibraryValidation.lessonDetail(
          _lesson,
          await _library!.readLesson(_lesson),
        );
        if (_terminal) return;
        if (detail.access != LibraryAccess.allowed) {
          throw PlaybackFailure(
            detail.access == LibraryAccess.expired
                ? PlaybackProblem.expired
                : PlaybackProblem.denied,
          );
        }
        final lesson = detail.lesson!;
        if ((_kind != LessonKind.video && _kind != LessonKind.audio) ||
            lesson.kind != _kind) {
          throw const PlaybackFailure(PlaybackProblem.invalidMedia);
        }
        _title = lesson.title;
        final resume = detail.resumePositionSeconds ?? 0;
        if (resume > 0) _resume = Duration(seconds: resume);
        session = await _access!.authorize(_lesson);
      }
      if (_terminal) {
        await session.source.close();
        return;
      }
      _source = session.source;
      if (session.lesson != _lesson ||
          (offline != null &&
              session.source is! OfflineAuthorizedPlaybackSource) ||
          !_valid) {
        throw const PlaybackFailure(PlaybackProblem.denied);
      }
      if (session.source case final OfflineAuthorizedPlaybackSource local) {
        await local.check();
        if (_terminal) return;
        _automaticQuality = false;
      }
      _watermark(session.source);
      _invalidations = session.source.invalidations.listen(
        (problem) => unawaited(block(problem)),
        onError: (Object _) => unawaited(block(PlaybackProblem.unavailable)),
        onDone: () => unawaited(block(PlaybackProblem.unavailable)),
      );
      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => unawaited(_tick()),
      );
      final source = session.source;
      final relay = await HlsRelay.start(
        source,
        entry: source is OfflineAuthorizedPlaybackSource
            ? source.entryName
            : 'master.m3u8',
      );
      if (_terminal) {
        await relay.close();
        return;
      }
      _relay = relay;
      _relayFailures = relay.failures.listen(
        (problem) => unawaited(block(problem)),
      );
      final engine = _createDriver();
      _driver = engine;
      _frames = engine.frames.listen(
        (frame) {
          if (state.stage == PlaybackStage.ready && !_switching) {
            try {
              _publish(frame);
            } on PlaybackFailure catch (failure) {
              unawaited(block(failure.problem));
            }
          }
        },
        onError: (Object _) => unawaited(block(PlaybackProblem.unavailable)),
        onDone: () => unawaited(block(PlaybackProblem.unavailable)),
      );
      _failures = engine.failures.listen(
        (_) => unawaited(block(PlaybackProblem.unavailable)),
        onError: (Object _) => unawaited(block(PlaybackProblem.unavailable)),
      );
      await engine.open(relay).timeout(const Duration(seconds: 30));
      if (_terminal) return;
      if (!relay.isOpen) {
        throw const PlaybackFailure(PlaybackProblem.unavailable);
      }
      if (engine is PlaybackQualityDriver) {
        _selectedRendition = relay.initialRendition?.id;
        _qualityClock.start();
      }
      _publish(engine.frame);
    } on PlaybackFailure catch (failure) {
      await block(failure.problem);
    } on LibraryFailure catch (failure) {
      await block(switch (failure.kind) {
        LibraryError.denied => PlaybackProblem.denied,
        LibraryError.expired => PlaybackProblem.expired,
        _ => PlaybackProblem.unavailable,
      });
    } catch (_) {
      await block(PlaybackProblem.unavailable);
    }
  }

  void _publish(PlaybackFrame frame) {
    if (_terminal) return;
    if (!_valid) {
      unawaited(block(PlaybackProblem.expired));
      return;
    }
    if (!_switching &&
        frame.duration > Duration.zero &&
        (frame.playing || _positionActive) &&
        _resume == null) {
      _positionActive = true;
      try {
        _onPosition?.call(frame.position);
      } catch (_) {
        // Resume reporting must not interrupt protected playback.
      }
    }
    // Even identical driver frames must revalidate the visible watermark
    // and expiry above; suppress only the redundant presentation emission.
    final watermark = _watermark(_source!);
    final renditions = _driver is PlaybackQualityDriver
        ? _relay!.renditions
        : const <PlaybackRendition>[];
    final previous = state;
    if (previous.stage == PlaybackStage.ready &&
        previous.title == _title &&
        previous.watermark == watermark &&
        previous.frame.sameValues(frame) &&
        previous.resume == _resume &&
        listEquals(previous.renditions, renditions) &&
        previous.selectedRendition == _selectedRendition &&
        previous.automaticQuality == _automaticQuality &&
        previous.switchingQuality == _switching) {
      return;
    }
    emit(
      PlaybackState(
        PlaybackStage.ready,
        title: _title,
        watermark: watermark,
        frame: frame,
        resume: _resume,
        renditions: renditions,
        selectedRendition: _selectedRendition,
        automaticQuality: _automaticQuality,
        switchingQuality: _switching,
      ),
    );
  }

  Future<void> _tick() async {
    if (_terminal) return;
    if (!_valid) {
      await block(PlaybackProblem.expired);
      return;
    }
    final source = _source!;
    if (_renewing) return;
    if (source is OfflineAuthorizedPlaybackSource) {
      _renewing = true;
      try {
        await source.check().timeout(const Duration(seconds: 5));
      } on PlaybackFailure catch (failure) {
        await block(failure.problem);
      } catch (_) {
        await block(PlaybackProblem.unavailable);
      } finally {
        _renewing = false;
      }
      return;
    }
    final previous = source.expiresAt;
    if (previous.difference(DateTime.now()) > _renewLead) {
      await _evaluateQuality();
      return;
    }
    _renewing = true;
    try {
      await source.renew().timeout(const Duration(seconds: 15));
      if (_terminal) return;
      if (!_valid || !source.expiresAt.isAfter(previous)) {
        throw const PlaybackFailure(PlaybackProblem.expired);
      }
      _watermark(source);
      if (state.stage == PlaybackStage.ready && !_switching) {
        _publish(_driver!.frame);
      }
    } on PlaybackFailure catch (failure) {
      await block(failure.problem);
    } catch (_) {
      await block(PlaybackProblem.unavailable);
    } finally {
      _renewing = false;
    }
  }

  Future<void> _perform(
    Future<void> Function(PlaybackDriver driver) action,
  ) async {
    if (_terminal || _command || state.stage != PlaybackStage.ready) return;
    if (!_valid) {
      await block(PlaybackProblem.expired);
      return;
    }
    _command = true;
    try {
      if (_source case final OfflineAuthorizedPlaybackSource source) {
        await source.check().timeout(const Duration(seconds: 5));
        if (!_valid) {
          throw const PlaybackFailure(PlaybackProblem.expired);
        }
      }
      await action(_driver!).timeout(const Duration(seconds: 20));
      if (!_terminal && !_valid) {
        throw const PlaybackFailure(PlaybackProblem.expired);
      }
    } on PlaybackFailure catch (failure) {
      await block(failure.problem);
    } catch (_) {
      await block(PlaybackProblem.unavailable);
    } finally {
      _command = false;
    }
  }

  Future<void> toggle() => _perform((driver) async {
    if (driver.frame.playing) {
      await driver.pause();
    } else {
      _resume = null;
      if (driver.frame.completed) {
        _resetQualityEvidence();
        await driver.seek(Duration.zero);
      }
      if (!_terminal && _valid) await driver.play();
    }
  });

  void _resetQualityEvidence() {
    _relay?.resetBandwidthEstimate();
    _qualityClock.reset();
  }

  Future<void> seek(Duration position) => _perform((driver) async {
    _resume = null;
    final end = driver.frame.duration.inMilliseconds;
    if (end <= 0) return;
    _positionActive = true;
    _resetQualityEvidence();
    await driver.seek(
      Duration(milliseconds: position.inMilliseconds.clamp(0, end).toInt()),
    );
  });

  Future<void> resume() => _perform((driver) async {
    final position = _resume;
    final end = driver.frame.duration.inMilliseconds;
    if (position == null || end <= 0) return;
    _resume = null;
    _resetQualityEvidence();
    await driver.seek(
      Duration(milliseconds: position.inMilliseconds.clamp(0, end).toInt()),
    );
    if (!_terminal && _valid) await driver.play();
  });

  Future<void> _evaluateQuality() async {
    final relay = _relay;
    final driver = _driver;
    final current = _selectedRendition;
    if (!_automaticQuality ||
        _command ||
        relay == null ||
        driver == null ||
        current == null ||
        state.stage != PlaybackStage.ready) {
      return;
    }
    final next = _qualityPolicy.choose(
      renditions: relay.renditions,
      current: current,
      frame: driver.frame,
      bitsPerSecond: relay.estimatedBitsPerSecond,
      samples: relay.bandwidthSamples,
      sinceSwitch: _qualityClock.elapsed,
    );
    if (next != null) {
      await _perform((driver) => _switchQuality(driver, next));
    }
  }

  Future<void> selectRendition(int? id) => _perform((driver) async {
    if (_offlineAccess != null ||
        driver is! PlaybackQualityDriver ||
        (id != null && !_relay!.renditions.any((value) => value.id == id))) {
      return;
    }
    _automaticQuality = id == null;
    if (id == null || id == _selectedRendition) {
      _resetQualityEvidence();
      _publish(driver.frame);
      return;
    }
    await _switchQuality(driver, id);
  });

  Future<void> _switchQuality(PlaybackDriver driver, int id) async {
    if (driver is! PlaybackQualityDriver) return;
    _switching = true;
    try {
      _publish(driver.frame);
      await (driver as PlaybackQualityDriver).selectRendition(_relay!, id);
      if (!_terminal && _valid) {
        _selectedRendition = id;
        _resetQualityEvidence();
        _switching = false;
        _publish(driver.frame);
      }
    } finally {
      _switching = false;
    }
  }

  Future<void> setRate(double rate) => _perform((driver) async {
    if (rate.isFinite && rate >= 0.5 && rate <= 2) {
      if (rate != driver.frame.rate) _resetQualityEvidence();
      await driver.setRate(rate);
    }
  });

  Future<void> setVolume(double volume) => _perform((driver) async {
    if (volume.isFinite) {
      await driver.setVolume(volume.clamp(0, 100).toDouble());
    }
  });

  Future<void> block(PlaybackProblem problem) {
    if (!_terminal) {
      _terminal = true;
      emit(PlaybackState(PlaybackStage.blocked, problem: problem));
    }
    return _releaseFuture ??= _release();
  }

  Future<void> _release() async {
    _timer?.cancel();
    await Future.wait([
      if (_frames != null) _quiet(_frames!.cancel),
      if (_failures != null) _quiet(_failures!.cancel),
      if (_relayFailures != null) _quiet(_relayFailures!.cancel),
      if (_invalidations != null) _quiet(_invalidations!.cancel),
      if (_relay != null)
        _quiet(_relay!.close)
      else if (_source != null)
        _quiet(_source!.close),
      if (_driver != null) _quiet(_driver!.dispose),
    ]);
  }

  Future<void> _quiet(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // The visible session is already blocked. Never expose native errors.
    }
  }

  @override
  Future<void> close() async {
    _terminal = true;
    await (_releaseFuture ??= _release());
    await super.close();
  }
}
