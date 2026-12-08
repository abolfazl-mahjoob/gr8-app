import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../domain/offline.dart';

/// One exclusive app-private root, never public Downloads or a shared cache.
/// No license metadata, raw content keys or plaintext media in this directory.
/// The signed authority is the source of truth for the catalog.
final class OfflineStore {
  OfflineStore(this.root, {required this.quotaBytes}) {
    if (quotaBytes <= 0) throw ArgumentError.value(quotaBytes);
  }

  final Directory root;
  final int quotaBytes;
  final _active = <String>{};
  int? _usedBytes;

  /// Last known committed on-disk usage; null until successfully scanned.
  int? get cachedUsage => _usedBytes;

  String _hash(String value) => sha256.convert(utf8.encode(value)).toString();

  String slot(OfflineBinding binding) => _hash(
    jsonEncode([
      binding.account,
      binding.device,
      binding.lesson.course.courseId,
      binding.lesson.course.versionId,
      binding.lesson.lessonId,
      binding.asset,
      binding.generation,
      binding.rendition,
    ]),
  );

  String _join(String parent, String name) =>
      '$parent${Platform.pathSeparator}$name';

  Future<bool> _directory(Directory directory, {bool create = true}) async {
    final type = await FileSystemEntity.type(
      directory.path,
      followLinks: false,
    );
    if (type == FileSystemEntityType.notFound) {
      if (!create) return false;
      await directory.create(recursive: true);
    } else if (type != FileSystemEntityType.directory) {
      throw const OfflineFailure(OfflineProblem.corrupt);
    }
    return true;
  }

  Future<File> _file(OfflineBinding binding, OfflineObject object) async {
    await _directory(root);
    final directory = Directory(_join(root.path, slot(binding)));
    await _directory(directory);
    return File(_join(directory.path, _hash(object.name)));
  }

  // A read/verification never creates a directory, especially after logout.
  Future<File?> _existingFile(
    OfflineBinding binding,
    OfflineObject object,
  ) async {
    if (!await _directory(root, create: false)) return null;
    final directory = Directory(_join(root.path, slot(binding)));
    if (!await _directory(directory, create: false)) return null;
    final file = File(_join(directory.path, _hash(object.name)));
    return await _regular(file) ? file : null;
  }

  Future<bool> _regular(File file) async {
    final type = await FileSystemEntity.type(file.path, followLinks: false);
    if (type == FileSystemEntityType.notFound) return false;
    if (type != FileSystemEntityType.file) {
      throw const OfflineFailure(OfflineProblem.corrupt);
    }
    return true;
  }

  /// Startup recovery: only committed objects count; interrupted temp files
  /// are removed. A second process must never own this root simultaneously.
  Future<int> usage({bool refresh = false}) async {
    if (!refresh && _usedBytes != null) return _usedBytes!;
    await _directory(root);
    var total = 0;
    await for (final entity in root.list(followLinks: false)) {
      if (entity is! Directory ||
          !RegExp(r'^[0-9a-f]{64}$').hasMatch(
            entity.uri.pathSegments.where((part) => part.isNotEmpty).last,
          )) {
        throw const OfflineFailure(OfflineProblem.corrupt);
      }
      await for (final object in entity.list(followLinks: false)) {
        if (object is! File) {
          throw const OfflineFailure(OfflineProblem.corrupt);
        }
        total += await object.length();
      }
    }
    _usedBytes = total;
    return total;
  }

  Stream<List<int>> _boundedChunks(File file, int expected) async* {
    if (await file.length() != expected) {
      throw const OfflineFailure(OfflineProblem.corrupt);
    }
    var received = 0;
    await for (final chunk in file.openRead()) {
      if (chunk.length > expected - received) {
        throw const OfflineFailure(OfflineProblem.corrupt);
      }
      received += chunk.length;
      yield chunk;
    }
    if (received != expected) {
      throw const OfflineFailure(OfflineProblem.corrupt);
    }
  }

  Future<Uint8List?> read(OfflineBinding binding, OfflineObject object) async {
    final file = await _existingFile(binding, object);
    if (file == null) return null;
    final result = BytesBuilder();
    await for (final chunk in _boundedChunks(file, object.bytes)) {
      result.add(chunk);
    }
    final bytes = result.takeBytes();
    if (sha256.convert(bytes).toString() != object.digest) {
      throw const OfflineFailure(OfflineProblem.corrupt);
    }
    return bytes;
  }

  // Restore, resume and admission hash streamed ciphertext rather than
  // allocating a full segment merely to count verified stored objects.
  Future<bool> _verifyObject(
    OfflineBinding binding,
    OfflineObject object,
  ) async {
    final file = await _existingFile(binding, object);
    if (file == null) return false;
    final digest = await sha256.bind(_boundedChunks(file, object.bytes)).first;
    if (digest.toString() != object.digest) {
      throw const OfflineFailure(OfflineProblem.corrupt);
    }
    return true;
  }

  Future<Set<String>> verifiedObjects(
    OfflinePackage package, {
    bool repair = false,
  }) async {
    final verified = <String>{};
    for (final object in package.objects) {
      try {
        if (await _verifyObject(package.binding, object)) {
          verified.add(object.name);
        }
      } on OfflineFailure catch (failure) {
        if (!repair || failure.problem != OfflineProblem.corrupt) rethrow;
        // A retry under a newly verified inventory may replace corrupted
        // regular files. Never follow or delete an unexpected link.
        final file = await _existingFile(package.binding, object);
        if (file != null) {
          await file.delete();
          _usedBytes = null;
        }
      }
    }
    return verified;
  }

  Future<int> verifiedBytes(OfflinePackage package) async {
    final names = await verifiedObjects(package);
    return package.objects
        .where((object) => names.contains(object.name))
        .fold<int>(0, (total, object) => total + object.bytes);
  }

  /// Serialize writes globally at the queue; reject accidental concurrent
  /// writers even for different packages to preserve the quota.
  Future<void> write(
    OfflinePackage package,
    OfflineObject object,
    Stream<List<int>> Function() source, {
    required DownloadCancellation cancellation,
  }) async {
    if (_active.isNotEmpty) {
      throw const OfflineFailure(OfflineProblem.unavailable);
    }
    final id = slot(package.binding);
    _active.add(id);
    File? temporary;
    IOSink? sink;
    StreamIterator<List<int>>? iterator;
    void Function()? detach;
    try {
      final file = await _file(package.binding, object);
      if (await _verifyObject(package.binding, object)) return;
      temporary = File('${file.path}.part');
      if (await _regular(temporary)) await temporary.delete();
      final int used = await usage();
      if (used + object.bytes > quotaBytes) {
        throw const OfflineFailure(OfflineProblem.quota);
      }
      cancellation.check();
      sink = temporary.openWrite();
      final reader = StreamIterator(source());
      iterator = reader;
      detach = cancellation.listen(() => unawaited(reader.cancel()));
      var received = 0;
      final deadline = Stopwatch()..start();
      while (true) {
        cancellation.check();
        final remaining = const Duration(minutes: 2) - deadline.elapsed;
        if (remaining <= Duration.zero) {
          throw const OfflineFailure(OfflineProblem.unavailable);
        }
        final moved = await reader.moveNext().timeout(remaining);
        cancellation.check();
        if (!moved) break;
        final chunk = reader.current;
        if (chunk.length > object.bytes - received) {
          throw const OfflineFailure(OfflineProblem.corrupt);
        }
        received += chunk.length;
        sink.add(chunk);
        await sink.flush();
      }
      cancellation.check();
      await sink.close();
      sink = null;
      if (received != object.bytes ||
          (await sha256.bind(temporary.openRead()).first).toString() !=
              object.digest) {
        throw const OfflineFailure(OfflineProblem.corrupt);
      }
      cancellation.check();
      await temporary.rename(file.path);
      if (_usedBytes != null) _usedBytes = _usedBytes! + object.bytes;
      temporary = null;
    } finally {
      try {
        detach?.call();
        await iterator?.cancel();
        await sink?.close();
      } finally {
        try {
          if (temporary != null && await _regular(temporary)) {
            await temporary.delete();
          }
        } finally {
          _active.remove(id);
        }
      }
    }
  }

  Future<void> remove(OfflineBinding binding) async {
    final id = slot(binding);
    if (_active.contains(id)) {
      throw const OfflineFailure(OfflineProblem.unavailable);
    }
    await _directory(root);
    final directory = Directory(_join(root.path, id));
    final type = await FileSystemEntity.type(
      directory.path,
      followLinks: false,
    );
    if (type == FileSystemEntityType.directory) {
      await directory.delete(recursive: true);
      _usedBytes = null;
    } else if (type != FileSystemEntityType.notFound) {
      throw const OfflineFailure(OfflineProblem.corrupt);
    }
  }

  /// Only call after a successful authoritative local catalog read. This
  /// root must belong exclusively to that authority's account/device.
  Future<void> prune(Set<OfflineBinding> retained) async {
    if (_active.isNotEmpty) {
      throw const OfflineFailure(OfflineProblem.unavailable);
    }
    final keep = retained.map(slot).toSet();
    await _directory(root);
    await for (final entity in root.list(followLinks: false)) {
      if (entity is! Directory) {
        throw const OfflineFailure(OfflineProblem.corrupt);
      }
      final name = entity.uri.pathSegments
          .where((part) => part.isNotEmpty)
          .last;
      if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(name)) {
        throw const OfflineFailure(OfflineProblem.corrupt);
      }
      if (!keep.contains(name)) await entity.delete(recursive: true);
    }
    _usedBytes = null;
  }

  Future<void> recover() async {
    if (_active.isNotEmpty) {
      throw const OfflineFailure(OfflineProblem.unavailable);
    }
    await _directory(root);
    await for (final entity in root.list(followLinks: false)) {
      if (entity is! Directory) {
        throw const OfflineFailure(OfflineProblem.corrupt);
      }
      await for (final file in entity.list(followLinks: false)) {
        if (file is! File) throw const OfflineFailure(OfflineProblem.corrupt);
        if (file.path.endsWith('.part')) await file.delete();
      }
    }
    _usedBytes = null;
  }
}
