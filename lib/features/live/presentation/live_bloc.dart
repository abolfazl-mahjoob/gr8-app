import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../library/domain/library.dart';
import '../../library/domain/library_validation.dart';
import '../domain/live.dart';

enum LiveStage { loading, available, blocked, ended }

final class LiveState {
  const LiveState(this.stage, {this.snapshot, this.busy = false});

  final LiveStage stage;
  final LiveSnapshot? snapshot;
  final bool busy;
}

/// A route-scoped controller. No local grants and no automatic publishing.
final class LiveBloc extends Cubit<LiveState> {
  LiveBloc(this.library, this.access, this.lesson)
    : super(const LiveState(LiveStage.loading));

  final LibrarySource library;
  final LiveAccess access;
  final LessonRef lesson;
  LiveSession? _session;
  StreamSubscription<LiveSnapshot>? _changes;
  StreamSubscription<void>? _invalidations;
  Timer? _expiry;
  Future<void>? _release;
  bool _terminal = false;
  bool _started = false;
  bool _joining = false;
  bool _joined = false;
  bool _busy = false;
  int _revision = -1;

  LiveSession? get session =>
      state.snapshot?.phase == LivePhase.connected ? _session : null;

  LiveSession? get deviceSession =>
      _valid &&
          (state.snapshot?.phase == LivePhase.ready ||
              state.snapshot?.phase == LivePhase.connected)
      ? _session
      : null;

  bool get _valid => !_terminal && !isClosed;

  Future<void> start() async {
    if (_started || !_valid) return;
    _started = true;
    try {
      final detail = LibraryValidation.lessonDetail(
        lesson,
        await library.readLesson(lesson),
      );
      if (!_valid) return;
      if (detail.access != LibraryAccess.allowed ||
          detail.lesson?.kind != LessonKind.live) {
        throw StateError('unavailable');
      }
      final source = await access.authorize(lesson);
      if (!_valid) {
        await source.close();
        return;
      }
      _session = source;
      final lifetime = source.expiresAt.difference(DateTime.now());
      if (source.lesson != lesson ||
          !_id(source.room) ||
          lifetime <= Duration.zero) {
        throw StateError('invalid session');
      }
      _expiry = Timer(lifetime, () => unawaited(block()));
      _invalidations = source.invalidations.listen(
        (_) => unawaited(block()),
        onError: (Object _) => unawaited(block()),
        onDone: () => unawaited(block()),
      );
      _changes = source.changes.listen(
        _receive,
        onError: (Object _) => unawaited(block()),
        onDone: () => unawaited(block()),
      );
      _receive(await source.read());
    } catch (_) {
      await block();
    }
  }

  bool _id(String value) =>
      value.isNotEmpty && value.length <= 160 && value.trim() == value;

  bool _text(String value, int limit) =>
      value.trim().isNotEmpty && value.length <= limit;

  void _receive(LiveSnapshot value) {
    if (!_valid) return;
    if (_session == null ||
        value.lesson != lesson ||
        value.room != _session!.room ||
        !DateTime.now().isBefore(_session!.expiresAt) ||
        value.revision < 0 ||
        !_text(value.title, 240) ||
        !_text(value.instructor, 160)) {
      unawaited(block());
      return;
    }
    if (value.revision <= _revision) return;
    if (value.phase == LivePhase.ended) {
      unawaited(block(ended: true));
      return;
    }
    final inRoom =
        value.phase == LivePhase.connected ||
        value.phase == LivePhase.reconnecting;
    final poll = value.poll;
    final quality = value.quality;
    if ((inRoom && !_joining && !_joined) ||
        (_joining && !_joined && (value.microphone || value.camera)) ||
        (value.microphone && !value.canMicrophone) ||
        (value.camera && !value.canCamera) ||
        (value.hand && !value.canRaiseHand) ||
        (value.audioOnly && !value.canAudioOnly) ||
        (!inRoom &&
            (value.primaryTrack != null ||
                value.instructorTrack != null ||
                value.microphone ||
                value.camera ||
                value.hand ||
                value.messages.isNotEmpty ||
                value.participants.isNotEmpty ||
                poll != null)) ||
        (value.primaryTrack != null && !_id(value.primaryTrack!)) ||
        (value.instructorTrack != null && !_id(value.instructorTrack!)) ||
        (quality != null && (quality < 0 || quality > 4)) ||
        value.participants.length > 1000 ||
        value.messages.length > 200 ||
        value.participants.map((p) => p.id).toSet().length !=
            value.participants.length ||
        value.messages.map((m) => m.id).toSet().length !=
            value.messages.length ||
        value.participants.any((p) => !_id(p.id) || !_text(p.name, 160)) ||
        value.messages.any(
          (m) => !_id(m.id) || !_text(m.author, 160) || !_text(m.text, 2000),
        ) ||
        (poll != null &&
            (!_id(poll.id) ||
                !_text(poll.question, 500) ||
                poll.options.length < 2 ||
                poll.options.length > 12 ||
                poll.options.map((o) => o.id).toSet().length !=
                    poll.options.length ||
                poll.options.any((o) => !_id(o.id) || !_text(o.label, 240)) ||
                (poll.selected != null &&
                    !poll.options.any((o) => o.id == poll.selected))))) {
      unawaited(block());
      return;
    }
    if (_joined && !inRoom) {
      unawaited(block());
      return;
    }
    _revision = value.revision;
    if (inRoom) _joined = true;
    emit(LiveState(LiveStage.available, snapshot: value, busy: _busy));
  }

  Future<void> refresh() async {
    final source = _session;
    if (!_valid || _busy || source == null || _joined) return;
    if (!DateTime.now().isBefore(source.expiresAt)) {
      await block();
      return;
    }
    await _run(source.read);
  }

  Future<void> join() async {
    final source = _session;
    if (!_valid ||
        _busy ||
        source == null ||
        state.snapshot?.phase != LivePhase.ready) {
      return;
    }
    if (!DateTime.now().isBefore(source.expiresAt)) {
      await block();
      return;
    }
    _joining = true;
    try {
      await _run(source.joinMuted);
    } finally {
      _joining = false;
    }
  }

  Future<void> perform(LiveCommand command) async {
    final source = _session;
    final value = state.snapshot;
    if (!_valid ||
        _busy ||
        source == null ||
        value == null ||
        value.phase != LivePhase.connected) {
      return;
    }
    if (!DateTime.now().isBefore(source.expiresAt)) {
      await block();
      return;
    }
    final allowed = switch (command.kind) {
      LiveCommandKind.microphone => value.canMicrophone,
      LiveCommandKind.camera => value.canCamera,
      LiveCommandKind.hand => value.canRaiseHand,
      LiveCommandKind.audioOnly => value.canAudioOnly,
      LiveCommandKind.chat => value.canChat && _text(command.value, 2000),
      LiveCommandKind.note => value.canNote && _text(command.value, 2000),
      LiveCommandKind.vote =>
        value.poll != null &&
            value.poll!.selected == null &&
            value.poll!.options.any((o) => o.id == command.value),
    };
    if (!allowed) return;
    await _run(() => source.perform(command, expectedRevision: value.revision));
  }

  Future<void> _run(Future<LiveSnapshot> Function() action) async {
    _busy = true;
    emit(LiveState(LiveStage.available, snapshot: state.snapshot, busy: true));
    try {
      _receive(await action());
    } catch (_) {
      await block();
    } finally {
      _busy = false;
      if (_valid) {
        emit(LiveState(LiveStage.available, snapshot: state.snapshot));
      }
    }
  }

  Future<void> block({bool ended = false}) {
    if (!_terminal) {
      _terminal = true;
      _expiry?.cancel();
      if (!isClosed) {
        emit(LiveState(ended ? LiveStage.ended : LiveStage.blocked));
      }
    }
    return _release ??= _disposeSource();
  }

  Future<void> _disposeSource() async {
    final source = _session;
    final changes = _changes;
    final invalidations = _invalidations;
    _session = null;
    _changes = null;
    _invalidations = null;
    try {
      await Future.wait<void>([
        if (changes != null) Future<void>.sync(changes.cancel),
        if (invalidations != null) Future<void>.sync(invalidations.cancel),
        if (source != null) Future<void>.sync(source.close),
      ]).timeout(const Duration(seconds: 5));
    } catch (_) {
      // The adapter must synchronously revoke media on close; the visible
      // state is terminal even if asynchronous transport cleanup fails.
    }
  }

  @override
  Future<void> close() async {
    await block();
    await super.close();
  }
}
