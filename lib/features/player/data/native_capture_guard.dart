import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Serializes window protection across overlapping native player lifetimes.
/// This is not DRM; macOS/Linux currently have no supported exclusion API.
final class NativeCaptureGuard {
  NativeCaptureGuard({
    required TargetPlatform platform,
    MethodChannel channel = const MethodChannel('academy.gr8/capture_guard'),
  }) : _platform = platform,
       _channel = channel;

  static final shared = NativeCaptureGuard(platform: defaultTargetPlatform);

  final TargetPlatform _platform;
  final MethodChannel _channel;
  final _listeners = <Object, VoidCallback>{};
  Future<void> _tail = Future<void>.value();
  bool _installedHandler = false;

  bool get supportsNativeControl =>
      _platform == TargetPlatform.android ||
      _platform == TargetPlatform.windows ||
      _platform == TargetPlatform.iOS;

  Future<T> _serial<T>(Future<T> Function() task) {
    final result = _tail.then((_) => task());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<CaptureLease> acquire(VoidCallback onCaptured) => _serial(() async {
    if (!supportsNativeControl) {
      // Preserve current playback on platforms without a documented API.
      // Installed acceptance remains blocked on the platform policy.
      return CaptureLease._(() async {});
    }
    if (!_installedHandler) {
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'captureDetected') {
          for (final listener in _listeners.values.toList()) {
            listener();
          }
        }
      });
      _installedHandler = true;
    }
    final token = Object();
    _listeners[token] = onCaptured;
    try {
      final admitted = await _channel
          .invokeMethod<bool>('acquire')
          .timeout(const Duration(seconds: 5));
      if (admitted != true) {
        throw StateError('Native capture protection unavailable');
      }
    } catch (_) {
      _listeners.remove(token);
      if (_listeners.isEmpty) await _disable();
      rethrow;
    }
    return CaptureLease._(
      () => _serial(() async {
        _listeners.remove(token);
        if (_listeners.isEmpty) await _disable();
      }),
    );
  });

  Future<void> _disable() async {
    try {
      await _channel
          .invokeMethod<bool>('release')
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      // Retaining the protected window is safer than exposing a live frame.
    }
  }
}

final class CaptureLease {
  CaptureLease._(this._release);
  final Future<void> Function() _release;
  Future<void>? _closing;

  Future<void> close() => _closing ??= _release();
}
