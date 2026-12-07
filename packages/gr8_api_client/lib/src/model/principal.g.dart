// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'principal.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$Principal extends Principal {
  @override
  final String accountId;
  @override
  final String sessionId;
  @override
  final String deviceId;
  @override
  final DateTime createdAt;
  @override
  final DateTime expiresAt;
  @override
  final bool mfaAssured;

  factory _$Principal([void Function(PrincipalBuilder)? updates]) =>
      (PrincipalBuilder()..update(updates))._build();

  _$Principal._(
      {required this.accountId,
      required this.sessionId,
      required this.deviceId,
      required this.createdAt,
      required this.expiresAt,
      required this.mfaAssured})
      : super._();
  @override
  Principal rebuild(void Function(PrincipalBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  PrincipalBuilder toBuilder() => PrincipalBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is Principal &&
        accountId == other.accountId &&
        sessionId == other.sessionId &&
        deviceId == other.deviceId &&
        createdAt == other.createdAt &&
        expiresAt == other.expiresAt &&
        mfaAssured == other.mfaAssured;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, accountId.hashCode);
    _$hash = $jc(_$hash, sessionId.hashCode);
    _$hash = $jc(_$hash, deviceId.hashCode);
    _$hash = $jc(_$hash, createdAt.hashCode);
    _$hash = $jc(_$hash, expiresAt.hashCode);
    _$hash = $jc(_$hash, mfaAssured.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'Principal')
          ..add('accountId', accountId)
          ..add('sessionId', sessionId)
          ..add('deviceId', deviceId)
          ..add('createdAt', createdAt)
          ..add('expiresAt', expiresAt)
          ..add('mfaAssured', mfaAssured))
        .toString();
  }
}

class PrincipalBuilder implements Builder<Principal, PrincipalBuilder> {
  _$Principal? _$v;

  String? _accountId;
  String? get accountId => _$this._accountId;
  set accountId(String? accountId) => _$this._accountId = accountId;

  String? _sessionId;
  String? get sessionId => _$this._sessionId;
  set sessionId(String? sessionId) => _$this._sessionId = sessionId;

  String? _deviceId;
  String? get deviceId => _$this._deviceId;
  set deviceId(String? deviceId) => _$this._deviceId = deviceId;

  DateTime? _createdAt;
  DateTime? get createdAt => _$this._createdAt;
  set createdAt(DateTime? createdAt) => _$this._createdAt = createdAt;

  DateTime? _expiresAt;
  DateTime? get expiresAt => _$this._expiresAt;
  set expiresAt(DateTime? expiresAt) => _$this._expiresAt = expiresAt;

  bool? _mfaAssured;
  bool? get mfaAssured => _$this._mfaAssured;
  set mfaAssured(bool? mfaAssured) => _$this._mfaAssured = mfaAssured;

  PrincipalBuilder() {
    Principal._defaults(this);
  }

  PrincipalBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _accountId = $v.accountId;
      _sessionId = $v.sessionId;
      _deviceId = $v.deviceId;
      _createdAt = $v.createdAt;
      _expiresAt = $v.expiresAt;
      _mfaAssured = $v.mfaAssured;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(Principal other) {
    _$v = other as _$Principal;
  }

  @override
  void update(void Function(PrincipalBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  Principal build() => _build();

  _$Principal _build() {
    final _$result = _$v ??
        _$Principal._(
          accountId: BuiltValueNullFieldError.checkNotNull(
              accountId, r'Principal', 'accountId'),
          sessionId: BuiltValueNullFieldError.checkNotNull(
              sessionId, r'Principal', 'sessionId'),
          deviceId: BuiltValueNullFieldError.checkNotNull(
              deviceId, r'Principal', 'deviceId'),
          createdAt: BuiltValueNullFieldError.checkNotNull(
              createdAt, r'Principal', 'createdAt'),
          expiresAt: BuiltValueNullFieldError.checkNotNull(
              expiresAt, r'Principal', 'expiresAt'),
          mfaAssured: BuiltValueNullFieldError.checkNotNull(
              mfaAssured, r'Principal', 'mfaAssured'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
