import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:gr8_app/features/library/domain/library.dart';
import 'package:gr8_app/features/offline/domain/offline.dart';
import 'package:gr8_app/features/player/domain/playback.dart';

const offlineLesson = (
  course: (courseId: 'course', versionId: 'version'),
  lessonId: 'lesson',
);
const offlineBinding = (
  account: 'fixture-account',
  device: 'fixture-device',
  lesson: offlineLesson,
  asset: 'fixture-asset',
  generation: 'generation',
  rendition: 'low',
);

OfflineObject fixtureObject(String name, List<int> bytes) => OfflineObject(
  name: name,
  bytes: bytes.length,
  digest: sha256.convert(bytes).toString(),
  kind: name.endsWith('.m3u8')
      ? PlaybackObjectKind.manifest
      : PlaybackObjectKind.segment,
);

Map<String, List<int>> fixtureMedia() => {
  'master.m3u8': utf8.encode(
    '#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=400000\nlow/index.m3u8\n'
    '#EXT-X-STREAM-INF:BANDWIDTH=800000\nhigh/index.m3u8\n',
  ),
  'low/index.m3u8': utf8.encode(
    '#EXTM3U\n#EXT-X-KEY:METHOD=AES-128,URI="../keys/first",IV=0x00000000000000000000000000000001\n'
    '#EXTINF:6.0,\npart.ts\n#EXT-X-ENDLIST\n',
  ),
  'low/part.ts': Uint8List(16),
};

/// Test-only trusted boundary substitute. It is not a cryptographic proof
/// or a production license authority.
class FixtureAuthority implements OfflineAuthority {
  FixtureAuthority({Map<String, List<int>>? media, OfflineBinding? binding})
    : media = media ?? fixtureMedia(),
      binding = binding ?? offlineBinding {
    expires = now.add(const Duration(hours: 1));
  }

  final Map<String, List<int>> media;
  final OfflineBinding binding;
  final changes = StreamController<OfflineBinding>.broadcast();
  final fetched = <String>[];
  final keys = <String>[];
  DateTime now = DateTime.now();
  late DateTime expires;
  bool revoked = false;
  bool authorized = true;
  Stream<List<int>> Function(OfflineObject object)? overrideFetch;
  Future<List<int>> Function(String name)? overrideKey;
  Future<OfflinePackage> Function()? overrideAuthorize;
  Future<DateTime> Function()? overrideClock;

  OfflinePackage get package => OfflinePackage(
    binding: binding,
    title: 'Fixture lesson',
    entry: 'master.m3u8',
    objects: media.entries.map(
      (entry) => fixtureObject(entry.key, entry.value),
    ),
    expiresAt: expires,
    qualityLabel: '360p',
    watermark: 'SYNTHETIC',
  );

  @override
  Stream<OfflineBinding> get invalidations => changes.stream;
  @override
  Future<DateTime> trustedNow() async =>
      overrideClock == null ? now : await overrideClock!();
  @override
  Future<List<OfflineOption>> options(LessonRef lesson) async {
    if (lesson != binding.lesson || revoked) {
      throw const OfflineFailure(OfflineProblem.denied);
    }
    return [
      OfflineOption(
        id: binding.rendition,
        label: '360p',
        bytes: package.totalBytes,
      ),
    ];
  }

  @override
  Future<OfflinePackage> authorizeDownload(
    LessonRef lesson,
    String rendition,
  ) async {
    if (lesson != binding.lesson || rendition != binding.rendition) {
      throw const OfflineFailure(OfflineProblem.denied);
    }
    return overrideAuthorize == null ? verify(binding) : overrideAuthorize!();
  }

  @override
  Future<OfflinePackage> verify(OfflineBinding requested) async {
    if (requested != binding || revoked || !authorized) {
      throw const OfflineFailure(OfflineProblem.denied);
    }
    if (!now.isBefore(expires)) {
      throw const OfflineFailure(OfflineProblem.expired);
    }
    return package;
  }

  @override
  Future<List<OfflinePackage>> listVerified() async =>
      authorized && !revoked && now.isBefore(expires) ? [package] : [];

  @override
  Stream<List<int>> fetch(OfflinePackage package, OfflineObject object) {
    fetched.add(object.name);
    return overrideFetch?.call(object) ?? Stream.value(media[object.name]!);
  }

  @override
  Future<List<int>> unsealKey(OfflineBinding requested, String object) async {
    await verify(requested);
    keys.add(object);
    if (overrideKey != null) return overrideKey!(object);
    if (object != 'keys/first') {
      throw const OfflineFailure(OfflineProblem.denied);
    }
    return Uint8List(16);
  }

  @override
  Future<void> renew(OfflineBinding requested) async {
    if (requested != binding || revoked || !authorized) {
      throw const OfflineFailure(OfflineProblem.denied);
    }
    expires = now.add(const Duration(hours: 1));
  }

  @override
  Future<void> revoke(OfflineBinding requested) async {
    if (requested != binding) throw const OfflineFailure(OfflineProblem.denied);
    revoked = true;
    changes.add(requested);
  }

  @override
  Future<void> lockLocalSession() async {
    authorized = false;
    changes.add(binding);
  }

  Future<void> close() => changes.close();
}
