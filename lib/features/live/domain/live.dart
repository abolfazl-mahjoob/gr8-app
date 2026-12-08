import '../../library/domain/library.dart';

/// Application ports, not a wire protocol or a source of room grants.
enum LivePhase { waiting, ready, connected, reconnecting, ended }

enum LiveCommandKind { microphone, camera, hand, audioOnly, chat, vote, note }

typedef LiveCommand = ({LiveCommandKind kind, bool enabled, String value});

typedef LiveParticipant = ({String id, String name, bool instructor});

typedef LiveMessage = ({String id, String author, String text});

typedef LiveOption = ({String id, String label});

final class LivePoll {
  LivePoll({
    required this.id,
    required this.question,
    required Iterable<LiveOption> options,
    this.selected,
  }) : options = List.unmodifiable(options);

  final String id;
  final String question;
  final List<LiveOption> options;
  final String? selected;
}

final class LiveSnapshot {
  LiveSnapshot({
    required this.lesson,
    required this.room,
    required this.revision,
    required this.phase,
    required this.title,
    required this.instructor,
    this.startedAt,
    this.scheduledAt,
    this.primaryTrack,
    this.instructorTrack,
    this.canMicrophone = false,
    this.canCamera = false,
    this.canChat = false,
    this.canRaiseHand = false,
    this.canAudioOnly = false,
    this.canNote = false,
    this.microphone = false,
    this.camera = false,
    this.hand = false,
    this.audioOnly = false,
    this.quality,
    this.poll,
    Iterable<LiveParticipant> participants = const [],
    Iterable<LiveMessage> messages = const [],
  }) : participants = List.unmodifiable(participants),
       messages = List.unmodifiable(messages);

  final LessonRef lesson;
  final String room;
  final int revision;
  final LivePhase phase;
  final String title;
  final String instructor;
  final DateTime? startedAt;
  final DateTime? scheduledAt;

  /// Opaque admitted track references, never network URLs or bearer tokens.
  final String? primaryTrack;
  final String? instructorTrack;
  final bool canMicrophone;
  final bool canCamera;
  final bool canChat;
  final bool canRaiseHand;
  final bool canAudioOnly;
  final bool canNote;
  final bool microphone;
  final bool camera;
  final bool hand;
  final bool audioOnly;
  final int? quality;
  final LivePoll? poll;
  final List<LiveParticipant> participants;
  final List<LiveMessage> messages;
}

/// An approved SDK adapter must own room membership, identity binding,
/// native permission checks, token renewal, revocation and track lifecycle.
/// Opening authorizes metadata only; joining must begin muted and camera off.
/// Commands must validate expected revision, including poll scope; explicit
/// device preview must stop before joining and on invalidation or disposal.
/// No learner screen share, recording, replay or arbitrary publish operation.
abstract interface class LiveSession {
  LessonRef get lesson;
  String get room;
  DateTime get expiresAt;
  Stream<LiveSnapshot> get changes;
  Stream<void> get invalidations;
  Future<LiveSnapshot> read();
  Future<LiveSnapshot> joinMuted();
  Future<LiveSnapshot> perform(
    LiveCommand command, {
    required int expectedRevision,
  });

  /// Revoke all local media/commands synchronously at entry, even if network
  /// teardown finishes later. The adapter must fence old rooms from new ones.
  Future<void> close();
}

abstract interface class LiveAccess {
  Future<LiveSession> authorize(LessonRef lesson);
}
