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

  /// Backpressure-aware, bounded chunks; cancelling the stream must abort
  /// its underlying request. Never prebuffer the whole upstream response.
  /// Online adapters must authorize the exact typed object, validate trusted
  /// generation metadata and integrity, and separate Edge from key authority.
  /// An invalidation must prevent any subsequent successful read.
  Stream<List<int>> read(String object, PlaybackObjectKind kind);
  Future<void> close();
}
