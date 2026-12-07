// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_list.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SessionList extends SessionList {
  @override
  final BuiltList<SessionSummary> sessions;
  @override
  final bool truncated;

  factory _$SessionList([void Function(SessionListBuilder)? updates]) =>
      (SessionListBuilder()..update(updates))._build();

  _$SessionList._({required this.sessions, required this.truncated})
      : super._();
  @override
  SessionList rebuild(void Function(SessionListBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SessionListBuilder toBuilder() => SessionListBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SessionList &&
        sessions == other.sessions &&
        truncated == other.truncated;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, sessions.hashCode);
    _$hash = $jc(_$hash, truncated.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SessionList')
          ..add('sessions', sessions)
          ..add('truncated', truncated))
        .toString();
  }
}

class SessionListBuilder implements Builder<SessionList, SessionListBuilder> {
  _$SessionList? _$v;

  ListBuilder<SessionSummary>? _sessions;
  ListBuilder<SessionSummary> get sessions =>
      _$this._sessions ??= ListBuilder<SessionSummary>();
  set sessions(ListBuilder<SessionSummary>? sessions) =>
      _$this._sessions = sessions;

  bool? _truncated;
  bool? get truncated => _$this._truncated;
  set truncated(bool? truncated) => _$this._truncated = truncated;

  SessionListBuilder() {
    SessionList._defaults(this);
  }

  SessionListBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _sessions = $v.sessions.toBuilder();
      _truncated = $v.truncated;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SessionList other) {
    _$v = other as _$SessionList;
  }

  @override
  void update(void Function(SessionListBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SessionList build() => _build();

  _$SessionList _build() {
    _$SessionList _$result;
    try {
      _$result = _$v ??
          _$SessionList._(
            sessions: sessions.build(),
            truncated: BuiltValueNullFieldError.checkNotNull(
                truncated, r'SessionList', 'truncated'),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'sessions';
        sessions.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'SessionList', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
