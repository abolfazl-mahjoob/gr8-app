import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class ThemePreferences {
  Future<ThemeMode?> load();
  Future<bool> save(ThemeMode mode);
}

/// Device-wide appearance only. Never stores account settings or credentials.
/// Serialized writes prevent rapid theme changes from reordering on disk.
final class NativeThemePreferences implements ThemePreferences {
  NativeThemePreferences({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.unlocked_this_device,
            ),
            mOptions: MacOsOptions(usesDataProtectionKeychain: false),
          );

  static const _key = 'gr8.appearance.theme.v1';
  final FlutterSecureStorage _storage;
  Future<void> _tail = Future<void>.value();

  @override
  Future<ThemeMode?> load() async {
    try {
      await _tail;
      final raw = await _storage.read(key: _key);
      return switch (raw) {
        'system' => ThemeMode.system,
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => null,
      };
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> save(ThemeMode mode) {
    final result = _tail.then((_) async {
      try {
        await _storage.write(key: _key, value: mode.name);
        return await _storage.read(key: _key) == mode.name;
      } catch (_) {
        return false;
      }
    });
    _tail = result.then<void>((_) {});
    return result;
  }
}
