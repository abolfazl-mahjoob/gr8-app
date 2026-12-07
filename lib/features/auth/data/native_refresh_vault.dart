import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/network/api_origin.dart';
import '../domain/identity.dart';

/// Exactly one origin-bound refresh record in the operating system vault.
/// No plain-text file, preferences or browser fallback. Verify native writes
/// and deletion before reporting success.
final class NativeRefreshVault implements RefreshVault {
  NativeRefreshVault(ApiOrigin origin, {FlutterSecureStorage? storage})
    : _origin = origin.apiBaseUri.toString(),
      _storage =
          storage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.unlocked_this_device,
            ),
            // This app does not share secrets with other Apple applications.
            // Use the ordinary login Keychain for independently signed Macs.
            mOptions: MacOsOptions(usesDataProtectionKeychain: false),
          );

  static const _key = 'gr8.identity.refresh.v1';
  final String _origin;
  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    final Object? record = jsonDecode(raw);
    if (record is! Map<String, Object?> ||
        record['origin'] != _origin ||
        record['refresh'] is! String) {
      await clear();
      return null;
    }
    return record['refresh'] as String;
  }

  @override
  Future<void> write(String refreshToken) async {
    final raw = jsonEncode({'origin': _origin, 'refresh': refreshToken});
    await _storage.write(key: _key, value: raw);
    if (await _storage.read(key: _key) != raw) {
      throw const IdentityFailure(IdentityError.storage);
    }
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _key);
    if (await _storage.read(key: _key) != null) {
      throw const IdentityFailure(IdentityError.storage);
    }
  }
}
