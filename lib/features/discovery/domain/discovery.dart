/// Presentation-facing catalog values. The eventual SDK adapter alone owns
/// serialization and pagination translation. Nothing here defines an HTTP API.
enum DiscoveryKind { course, instructor, path }

enum DiscoveryMode { browse, search, recommendations, paths, related }

enum DiscoveryLevel { any, beginner, intermediate, advanced }

final class DiscoveryQuery {
  const DiscoveryQuery({
    this.mode = DiscoveryMode.browse,
    this.kind = DiscoveryKind.course,
    this.term = '',
    this.level = DiscoveryLevel.any,
    this.anchor,
  });

  final DiscoveryMode mode;
  final DiscoveryKind kind;
  final String term;
  final DiscoveryLevel level;
  final String? anchor;

  bool get requiresTerm =>
      mode == DiscoveryMode.recommendations ||
      mode == DiscoveryMode.paths ||
      (mode == DiscoveryMode.search && kind != DiscoveryKind.course);
}

final class DiscoveryEntry {
  const DiscoveryEntry({
    required this.id,
    required this.kind,
    required this.title,
    required this.summary,
    this.category,
    this.instructor,
    this.durationMinutes,
    this.lessonCount,
  });

  final String id;
  final DiscoveryKind kind;
  final String title;
  final String summary;
  final String? category;
  final String? instructor;
  final int? durationMinutes;
  final int? lessonCount;
}

final class DiscoveryPageData {
  DiscoveryPageData({
    required Iterable<DiscoveryEntry> entries,
    this.nextCursor,
  }) : entries = List.unmodifiable(entries);

  final List<DiscoveryEntry> entries;
  final String? nextCursor;
}

enum DiscoveryError { unavailable, denied, rateLimited, invalidResponse }

final class DiscoveryFailure implements Exception {
  const DiscoveryFailure(this.kind);

  final DiscoveryError kind;
}

/// Inject the approved generated-SDK adapter here once its contract is
/// published. The production client has no fixture or guessed HTTP fallback.
abstract interface class DiscoverySource {
  Future<DiscoveryPageData> read(DiscoveryQuery query, {String? cursor});
}

final class UnavailableDiscoverySource implements DiscoverySource {
  const UnavailableDiscoverySource();

  @override
  Future<DiscoveryPageData> read(
    DiscoveryQuery query, {
    String? cursor,
  }) async => throw const DiscoveryFailure(DiscoveryError.unavailable);
}
