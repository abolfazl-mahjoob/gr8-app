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

/// Ordered server-reported path metadata. The catalog adapter may omit it
/// until the canonical path-membership projection is approved.
final class DiscoveryPathOutline {
  DiscoveryPathOutline({
    required Iterable<DiscoveryPathStage> stages,
    this.progressPercent,
    this.completedStages,
    this.nextStageId,
  }) : stages = List.unmodifiable(stages);

  final List<DiscoveryPathStage> stages;
  final int? progressPercent;
  final int? completedStages;
  final String? nextStageId;
}

final class DiscoveryPathStage {
  const DiscoveryPathStage({
    required this.id,
    required this.title,
    required this.label,
    required this.courseId,
    this.courseReference,
    this.progressPercent,
    this.lessonCount,
    this.hasFinancialAccess,
    this.prerequisitesMet,
  });

  final String id;
  final String title;
  final String label;
  final String courseId;
  final String? courseReference;
  final int? progressPercent;
  final int? lessonCount;
  final bool? hasFinancialAccess;
  final bool? prerequisitesMet;
}

final class DiscoveryEntry {
  const DiscoveryEntry({
    required this.id,
    required this.kind,
    required this.title,
    required this.summary,
    this.reference,
    this.category,
    this.instructor,
    this.durationMinutes,
    this.lessonCount,
    this.path,
  });

  final String id;
  final DiscoveryKind kind;
  final String title;
  final String summary;

  /// Stable catalog reference for a server-authorized course preview.
  final String? reference;
  final String? category;
  final String? instructor;
  final int? durationMinutes;
  final int? lessonCount;
  final DiscoveryPathOutline? path;
}

final class DiscoveryPageData {
  DiscoveryPageData({
    required Iterable<DiscoveryEntry> entries,
    this.nextCursor,
  }) : entries = List.unmodifiable(entries);

  final List<DiscoveryEntry> entries;
  final String? nextCursor;
}

final class DiscoveryCourseDetail {
  DiscoveryCourseDetail({
    required this.entry,
    required this.description,
    required Iterable<String> goals,
    required Iterable<String> prerequisites,
  }) : goals = List.unmodifiable(goals),
       prerequisites = List.unmodifiable(prerequisites);

  final DiscoveryEntry entry;
  final String description;
  final List<String> goals;
  final List<String> prerequisites;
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

  Future<DiscoveryCourseDetail> readCourse(String reference);
}

final class UnavailableDiscoverySource implements DiscoverySource {
  const UnavailableDiscoverySource();

  @override
  Future<DiscoveryPageData> read(
    DiscoveryQuery query, {
    String? cursor,
  }) async => throw const DiscoveryFailure(DiscoveryError.unavailable);

  @override
  Future<DiscoveryCourseDetail> readCourse(String reference) async =>
      throw const DiscoveryFailure(DiscoveryError.unavailable);
}
