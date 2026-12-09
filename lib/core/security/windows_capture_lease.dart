import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Revalidates native window protection before a protected route starts.
final class WindowsCaptureLease {
  WindowsCaptureLease({
    bool enabled = true,
    bool? windows,
    MethodChannel channel = const MethodChannel('gr8/content_protection'),
  }) : _enabled = enabled && (windows ?? Platform.isWindows),
       _channel = channel;

  /// Notifies the app-wide gate when native protection cannot be established.
  static final securityFailures = ValueNotifier<int>(0);

  static Future<bool> preflight({
    bool? windows,
    MethodChannel channel = const MethodChannel('gr8/content_protection'),
  }) async {
    if (!(windows ?? Platform.isWindows)) return true;
    try {
      await channel.invokeMethod<void>('preflight');
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  final bool _enabled;
  final MethodChannel _channel;
  Future<bool>? _pending;

  Future<bool> acquire() async {
    final pending = _pending ??= _enable();
    final acquired = await pending;
    if (!acquired && identical(_pending, pending)) {
      _pending = null;
      securityFailures.value++;
    }
    return acquired;
  }

  Future<bool> _enable() async {
    if (!_enabled) return true;
    try {
      await _channel.invokeMethod<void>('acquire');
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> release() async {
    final pending = _pending;
    _pending = null;
    if (pending == null || !await pending || !_enabled) return;
    try {
      await _channel.invokeMethod<void>('release');
    } on PlatformException {
      // An unexpected native failure must close the app-wide security gate.
      securityFailures.value++;
    } on MissingPluginException {
      // The window or engine is already gone.
    }
  }
}
