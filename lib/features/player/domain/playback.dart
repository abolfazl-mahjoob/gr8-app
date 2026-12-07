import 'dart:typed_data';

enum PlaybackObjectKind { manifest, segment, key }

enum PlaybackProblem { denied, expired, unavailable, invalidMedia }

final class PlaybackFailure implements Exception {
  const PlaybackFailure(this.problem);
  final PlaybackProblem problem;
}

/// Application port, not a wire contract. An approved SDK adapter must bind
/// each object to the active account, lesson, immutable generation and grants.
/// It must renew single-flight and separate key and ciphertext credentials.
abstract interface class PlaybackSource {
  DateTime get expiresAt;
  Stream<PlaybackProblem> get invalidations;
  Future<Uint8List> read(String object, PlaybackObjectKind kind);
  Future<void> close();
}
