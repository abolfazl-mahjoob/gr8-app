import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/network/api_origin.dart';
import '../domain/learning.dart';

/// One journal per authorized origin/account/device/course version. The
/// composition adapter must share this instance for a binding, and call
/// lockAndClear on account logout. No preferences, file or plaintext fallback.
/// Installed multi-process/keychain behavior remains an acceptance gate.
final class NativeResumeJournal implements ResumeJournal {
  NativeResumeJournal(
    ApiOrigin origin,
    this._binding, {
    FlutterSecureStorage? storage,
  }) : _storage =
           storage ??
           const FlutterSecureStorage(
             iOptions: IOSOptions(
               accessibility: KeychainAccessibility.unlocked_this_device,
             ),
             mOptions: MacOsOptions(usesDataProtectionKeychain: false),
           ),
       _key =
           'gr8.learning.resume.v1.${sha256.convert(utf8.encode(jsonEncode([origin.apiBaseUri.toString(), _binding.account, _binding.device, _binding.course.courseId, _binding.course.versionId])))}' {
    if (!learningId(_binding.account) || !learningId(_binding.device)) {
      invalidLearning();
    }
  }

  final LearningBinding _binding;
  final FlutterSecureStorage _storage;
  final String _key;
  Future<void> _tail = Future<void>.value();
  bool _locked = false;

  Future<T> _run<T>(Future<T> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  void _check(LearningBinding binding) {
    if (_locked || binding != _binding) {
      throw const LearningFailure(LearningProblem.denied);
    }
  }

  Future<List<ResumeIntent>> _read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return [];
    if (raw.length > 65536) invalidLearning();
    final Object? data;
    try {
      data = jsonDecode(raw);
    } on FormatException {
      invalidLearning();
    }
    if (data is! List || data.length > 100) invalidLearning();
    final result = <ResumeIntent>[];
    final ids = <String>{};
    for (final Object? item in data) {
      if (item is! Map<String, dynamic> ||
          item.length != 4 ||
          item['id'] is! String ||
          item['lesson'] is! String ||
          item['revision'] is! int ||
          item['ms'] is! int) {
        invalidLearning();
      }
      final event = ResumeIntent(
        id: item['id'] as String,
        lesson: (course: _binding.course, lessonId: item['lesson'] as String),
        expectedRevision: item['revision'] as int,
        position: Duration(milliseconds: item['ms'] as int),
      );
      if (!ids.add(event.id)) invalidLearning();
      result.add(event);
    }
    return result;
  }

  Future<void> _write(List<ResumeIntent> events) async {
    if (events.isEmpty) {
      await _storage.delete(key: _key);
      if (await _storage.read(key: _key) != null) {
        throw const LearningFailure(LearningProblem.unavailable);
      }
      return;
    }
    final raw = jsonEncode([
      for (final event in events)
        {
          'id': event.id,
          'lesson': event.lesson.lessonId,
          'revision': event.expectedRevision,
          'ms': event.position.inMilliseconds,
        },
    ]);
    if (raw.length > 65536 || events.length > 100) {
      throw const LearningFailure(LearningProblem.limit);
    }
    await _storage.write(key: _key, value: raw);
    if (await _storage.read(key: _key) != raw) {
      throw const LearningFailure(LearningProblem.unavailable);
    }
  }

  @override
  Future<List<ResumeIntent>> pending(LearningBinding binding) => _run(() async {
    _check(binding);
    final events = await _read();
    _check(binding);
    return List.unmodifiable(events);
  });

  @override
  Future<void> put(LearningBinding binding, ResumeIntent event) =>
      _run(() async {
        _check(binding);
        if (event.lesson.course != _binding.course) invalidLearning();
        final events = await _read();
        _check(binding);
        final existing = events.where((value) => value.id == event.id);
        if (existing.isNotEmpty) {
          final old = existing.single;
          if (old.lesson != event.lesson ||
              old.expectedRevision != event.expectedRevision ||
              old.position != event.position) {
            throw const LearningFailure(LearningProblem.conflict);
          }
          return;
        }
        if (events.length >= 100) {
          throw const LearningFailure(LearningProblem.limit);
        }
        await _write([...events, event]);
      });

  @override
  Future<void> remove(LearningBinding binding, String id) => _run(() async {
    _check(binding);
    if (!learningId(id)) invalidLearning();
    final events = await _read();
    _check(binding);
    events.removeWhere((event) => event.id == id);
    await _write(events);
  });

  /// Terminal on this instance. Serialized after already-admitted writes;
  /// queued writes recheck the lock before touching the vault.
  Future<void> lockAndClear() {
    _locked = true;
    return _run(() => _write(const []));
  }
}
