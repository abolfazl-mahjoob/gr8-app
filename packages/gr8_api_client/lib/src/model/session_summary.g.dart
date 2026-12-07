// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_summary.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SessionSummary extends SessionSummary {
  @override
  final String sessionId;
  @override
  final String deviceId;
  @override
  final String label;
  @override
  final DateTime createdAt;
  @override
  final DateTime expiresAt;
  @override
  final bool current;

  factory _$SessionSummary([void Function(SessionSummaryBuilder)? updates]) =>
      (SessionSummaryBuilder()..update(updates))._build();

  _$SessionSummary._(
      {required this.sessionId,
      required this.deviceId,
      required this.label,
      required this.createdAt,
      required this.expiresAt,
      required this.current})
      : super._();
  @override
  SessionSummary rebuild(void Function(SessionSummaryBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SessionSummaryBuilder toBuilder() => SessionSummaryBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SessionSummary &&
        sessionId == other.sessionId &&
        deviceId == other.deviceId &&
        label == other.label &&
        createdAt == other.createdAt &&
        expiresAt == other.expiresAt &&
        current == other.current;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, sessionId.hashCode);
    _$hash = $jc(_$hash, deviceId.hashCode);
    _$hash = $jc(_$hash, label.hashCode);
    _$hash = $jc(_$hash, createdAt.hashCode);
    _$hash = $jc(_$hash, expiresAt.hashCode);
    _$hash = $jc(_$hash, current.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SessionSummary')
          ..add('sessionId', sessionId)
          ..add('deviceId', deviceId)
          ..add('label', label)
          ..add('createdAt', createdAt)
          ..add('expiresAt', expiresAt)
          ..add('current', current))
        .toString();
  }
}

class SessionSummaryBuilder
    implements Builder<SessionSummary, SessionSummaryBuilder> {
  _$SessionSummary? _$v;

  String? _sessionId;
  String? get sessionId => _$this._sessionId;
  set sessionId(String? sessionId) => _$this._sessionId = sessionId;

  String? _deviceId;
  String? get deviceId => _$this._deviceId;
  set deviceId(String? deviceId) => _$this._deviceId = deviceId;

  String? _label;
  String? get label => _$this._label;
  set label(String? label) => _$this._label = label;

  DateTime? _createdAt;
  DateTime? get createdAt => _$this._createdAt;
  set createdAt(DateTime? createdAt) => _$this._createdAt = createdAt;

  DateTime? _expiresAt;
  DateTime? get expiresAt => _$this._expiresAt;
  set expiresAt(DateTime? expiresAt) => _$this._expiresAt = expiresAt;

  bool? _current;
  bool? get current => _$this._current;
  set current(bool? current) => _$this._current = current;

  SessionSummaryBuilder() {
    SessionSummary._defaults(this);
  }

  SessionSummaryBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _sessionId = $v.sessionId;
      _deviceId = $v.deviceId;
      _label = $v.label;
      _createdAt = $v.createdAt;
      _expiresAt = $v.expiresAt;
      _current = $v.current;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SessionSummary other) {
    _$v = other as _$SessionSummary;
  }

  @override
  void update(void Function(SessionSummaryBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SessionSummary build() => _build();

  _$SessionSummary _build() {
    final _$result = _$v ??
        _$SessionSummary._(
          sessionId: BuiltValueNullFieldError.checkNotNull(
              sessionId, r'SessionSummary', 'sessionId'),
          deviceId: BuiltValueNullFieldError.checkNotNull(
              deviceId, r'SessionSummary', 'deviceId'),
          label: BuiltValueNullFieldError.checkNotNull(
              label, r'SessionSummary', 'label'),
          createdAt: BuiltValueNullFieldError.checkNotNull(
              createdAt, r'SessionSummary', 'createdAt'),
          expiresAt: BuiltValueNullFieldError.checkNotNull(
              expiresAt, r'SessionSummary', 'expiresAt'),
          current: BuiltValueNullFieldError.checkNotNull(
              current, r'SessionSummary', 'current'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
