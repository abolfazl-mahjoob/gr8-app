// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'challenge_result.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ChallengeResult extends ChallengeResult {
  @override
  final String id;
  @override
  final DateTime expiresAt;

  factory _$ChallengeResult([void Function(ChallengeResultBuilder)? updates]) =>
      (ChallengeResultBuilder()..update(updates))._build();

  _$ChallengeResult._({required this.id, required this.expiresAt}) : super._();
  @override
  ChallengeResult rebuild(void Function(ChallengeResultBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ChallengeResultBuilder toBuilder() => ChallengeResultBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ChallengeResult &&
        id == other.id &&
        expiresAt == other.expiresAt;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, expiresAt.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ChallengeResult')
          ..add('id', id)
          ..add('expiresAt', expiresAt))
        .toString();
  }
}

class ChallengeResultBuilder
    implements Builder<ChallengeResult, ChallengeResultBuilder> {
  _$ChallengeResult? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  DateTime? _expiresAt;
  DateTime? get expiresAt => _$this._expiresAt;
  set expiresAt(DateTime? expiresAt) => _$this._expiresAt = expiresAt;

  ChallengeResultBuilder() {
    ChallengeResult._defaults(this);
  }

  ChallengeResultBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _expiresAt = $v.expiresAt;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ChallengeResult other) {
    _$v = other as _$ChallengeResult;
  }

  @override
  void update(void Function(ChallengeResultBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ChallengeResult build() => _build();

  _$ChallengeResult _build() {
    final _$result = _$v ??
        _$ChallengeResult._(
          id: BuiltValueNullFieldError.checkNotNull(
              id, r'ChallengeResult', 'id'),
          expiresAt: BuiltValueNullFieldError.checkNotNull(
              expiresAt, r'ChallengeResult', 'expiresAt'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
