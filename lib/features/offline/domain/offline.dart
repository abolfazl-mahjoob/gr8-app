import '../../library/domain/library.dart';
import '../../player/domain/playback.dart';

enum OfflineProblem { denied, expired, corrupt, quota, cancelled, unavailable }

final class OfflineFailure implements Exception {
  const OfflineFailure(this.problem);
  final OfflineProblem problem;
}

/// Application values, not a private API schema. Authority adapters must
/// authenticate the signed inventory, exact device/account and license before
/// returning these values. No locally generated entitlement.
typedef OfflineBinding = ({
  String account,
  String device,
  LessonRef lesson,
  String asset,
  String generation,
  String rendition,
});

/// Exact signed identity, including asset as well as immutable generation.
/// This is an application value; not a new public wire schema.
bool validOfflineBinding(OfflineBinding binding) =>
    [
      binding.account,
      binding.device,
      binding.lesson.course.courseId,
      binding.lesson.course.versionId,
      binding.lesson.lessonId,
      binding.asset,
      binding.generation,
      binding.rendition,
    ].every(
      (id) =>
          id.isNotEmpty &&
          id.length <= 200 &&
          id.trim() == id &&
          !id.runes.any((rune) => rune < 32 || rune == 127),
    );

final class OfflineObject {
  OfflineObject({
    required this.name,
    required this.bytes,
    required this.digest,
    required this.kind,
  }) {
    if (!validObjectName(name) ||
        kind == PlaybackObjectKind.key ||
        bytes <= 0 ||
        bytes > (kind == PlaybackObjectKind.manifest ? 2097152 : 33554432) ||
        (kind == PlaybackObjectKind.manifest && !name.endsWith('.m3u8')) ||
        (kind == PlaybackObjectKind.segment &&
            (!name.endsWith('.ts') || bytes % 16 != 0)) ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(digest)) {
      throw const OfflineFailure(OfflineProblem.corrupt);
    }
  }

  final String name;
  final int bytes;
  final String digest;
  final PlaybackObjectKind kind;
}

bool validObjectName(String name) =>
    name.length <= 256 &&
    name.split('/').length <= 5 &&
    name
        .split('/')
        .every(
          (part) => RegExp(r'^[A-Za-z0-9][A-Za-z0-9_.-]{0,95}$').hasMatch(part),
        );

final class OfflinePackage {
  OfflinePackage({
    required this.binding,
    required this.title,
    required this.entry,
    required Iterable<OfflineObject> objects,
    required this.expiresAt,
    required this.qualityLabel,
    required this.watermark,
  }) : objects = List.unmodifiable(objects) {
    if (!validOfflineBinding(binding) ||
        title.trim().isEmpty ||
        title.length > 300 ||
        qualityLabel.trim().isEmpty ||
        qualityLabel.length > 80 ||
        watermark.trim().isEmpty ||
        watermark.runes.length > 100 ||
        watermark.runes.any((rune) => rune < 32 || rune == 127) ||
        !validObjectName(entry) ||
        entry.contains('/') ||
        this.objects.isEmpty ||
        this.objects.length > 15000 ||
        this.objects.map((object) => object.name).toSet().length !=
            this.objects.length ||
        !this.objects.any(
          (object) =>
              object.name == entry &&
              object.kind == PlaybackObjectKind.manifest,
        ) ||
        !this.objects.any(
          (object) => object.kind == PlaybackObjectKind.segment,
        )) {
      throw const OfflineFailure(OfflineProblem.corrupt);
    }
    // A package must not admit another rendition through the master.
    if (this.objects
            .where((object) => object.kind == PlaybackObjectKind.manifest)
            .length >
        2) {
      throw const OfflineFailure(OfflineProblem.corrupt);
    }
  }

  final OfflineBinding binding;
  final String title;
  final String entry;
  final List<OfflineObject> objects;
  final DateTime expiresAt;
  final String qualityLabel;
  final String watermark;

  /// Exactly one selected media playlist, or a single direct media entry.
  String get renditionManifest {
    final variants = objects.where(
      (object) =>
          object.kind == PlaybackObjectKind.manifest && object.name != entry,
    );
    if (variants.isEmpty) return entry;
    if (variants.length != 1) {
      throw const OfflineFailure(OfflineProblem.corrupt);
    }
    return variants.single.name;
  }

  int get totalBytes =>
      objects.fold<int>(0, (total, object) => total + object.bytes);
}

/// Trusted adapter boundary. Only an approved, signature-verifying device
/// authority may implement this in production. It owns protected clock,
/// non-exportable key operations, persistent signed grants and revocation.
final class OfflineOption {
  const OfflineOption({
    required this.id,
    required this.label,
    required this.bytes,
  });
  final String id;
  final String label;
  final int bytes;
}

abstract interface class OfflineAuthority {
  Future<List<OfflineOption>> options(LessonRef lesson);

  /// Explicit online renewal; never extends a lease locally.
  Future<void> renew(OfflineBinding binding);
  Future<OfflinePackage> authorizeDownload(LessonRef lesson, String rendition);

  /// Reload and verify persisted license, inventory digest, device possession,
  /// account and time. Never trust a disk index or a caller's package.
  Future<OfflinePackage> verify(OfflineBinding binding);
  Future<List<OfflinePackage>> listVerified();
  Future<DateTime> trustedNow();
  Stream<OfflineBinding> get invalidations;

  /// Ciphertext and manifests only; the grant is attached by the adapter.
  /// Cancel the underlying request on subscription cancellation. A verified
  /// inventory must bind account/device/version/lesson/asset/generation and
  /// selected rendition; signatures, unseal and trusted time are not UI logic.
  Stream<List<int>> fetch(OfflinePackage package, OfflineObject object);

  /// Returns a single authorized key in memory after device-bound unsealing.
  /// Must verify exact package/key scope; no raw key persistence.
  Future<List<int>> unsealKey(OfflineBinding binding, String object);
  Future<void> revoke(OfflineBinding binding);

  /// Explicit logout or loss of the bound identity must durably lock all
  /// local grants and invalidate active playback. No network is required.
  Future<void> lockLocalSession();
}

enum DownloadStage { queued, downloading, paused, complete, failed }

final class DownloadState {
  const DownloadState(
    this.package,
    this.stage, {
    this.received = 0,
    this.problem,
  });

  final OfflinePackage package;
  final DownloadStage stage;
  final int received;
  final OfflineProblem? problem;
}

/// A cancellation signal shared by the queue and its current object read.
final class DownloadCancellation {
  final _listeners = <void Function()>{};
  bool _cancelled = false;
  bool get cancelled => _cancelled;

  void Function() listen(void Function() listener) {
    if (_cancelled) {
      listener();
      return () {};
    }
    _listeners.add(listener);
    return () => _listeners.remove(listener);
  }

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    final listeners = _listeners.toList();
    _listeners.clear();
    for (final listener in listeners) {
      listener();
    }
  }

  void check() {
    if (cancelled) throw const OfflineFailure(OfflineProblem.cancelled);
  }
}
