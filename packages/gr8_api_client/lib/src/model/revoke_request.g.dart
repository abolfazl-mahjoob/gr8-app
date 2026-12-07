// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'revoke_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const RevokeRequestModeEnum _$revokeRequestModeEnum_current =
    const RevokeRequestModeEnum._('current');
const RevokeRequestModeEnum _$revokeRequestModeEnum_all =
    const RevokeRequestModeEnum._('all');
const RevokeRequestModeEnum _$revokeRequestModeEnum_session =
    const RevokeRequestModeEnum._('session');
const RevokeRequestModeEnum _$revokeRequestModeEnum_device =
    const RevokeRequestModeEnum._('device');

RevokeRequestModeEnum _$revokeRequestModeEnumValueOf(String name) {
  switch (name) {
    case 'current':
      return _$revokeRequestModeEnum_current;
    case 'all':
      return _$revokeRequestModeEnum_all;
    case 'session':
      return _$revokeRequestModeEnum_session;
    case 'device':
      return _$revokeRequestModeEnum_device;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<RevokeRequestModeEnum> _$revokeRequestModeEnumValues =
    BuiltSet<RevokeRequestModeEnum>(const <RevokeRequestModeEnum>[
  _$revokeRequestModeEnum_current,
  _$revokeRequestModeEnum_all,
  _$revokeRequestModeEnum_session,
  _$revokeRequestModeEnum_device,
]);

Serializer<RevokeRequestModeEnum> _$revokeRequestModeEnumSerializer =
    _$RevokeRequestModeEnumSerializer();

class _$RevokeRequestModeEnumSerializer
    implements PrimitiveSerializer<RevokeRequestModeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'current': 'current',
    'all': 'all',
    'session': 'session',
    'device': 'device',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'current': 'current',
    'all': 'all',
    'session': 'session',
    'device': 'device',
  };

  @override
  final Iterable<Type> types = const <Type>[RevokeRequestModeEnum];
  @override
  final String wireName = 'RevokeRequestModeEnum';

  @override
  Object serialize(Serializers serializers, RevokeRequestModeEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  RevokeRequestModeEnum deserialize(Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      RevokeRequestModeEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$RevokeRequest extends RevokeRequest {
  @override
  final RevokeRequestModeEnum mode;
  @override
  final String? target;

  factory _$RevokeRequest([void Function(RevokeRequestBuilder)? updates]) =>
      (RevokeRequestBuilder()..update(updates))._build();

  _$RevokeRequest._({required this.mode, this.target}) : super._();
  @override
  RevokeRequest rebuild(void Function(RevokeRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  RevokeRequestBuilder toBuilder() => RevokeRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is RevokeRequest &&
        mode == other.mode &&
        target == other.target;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, mode.hashCode);
    _$hash = $jc(_$hash, target.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'RevokeRequest')
          ..add('mode', mode)
          ..add('target', target))
        .toString();
  }
}

class RevokeRequestBuilder
    implements Builder<RevokeRequest, RevokeRequestBuilder> {
  _$RevokeRequest? _$v;

  RevokeRequestModeEnum? _mode;
  RevokeRequestModeEnum? get mode => _$this._mode;
  set mode(RevokeRequestModeEnum? mode) => _$this._mode = mode;

  String? _target;
  String? get target => _$this._target;
  set target(String? target) => _$this._target = target;

  RevokeRequestBuilder() {
    RevokeRequest._defaults(this);
  }

  RevokeRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _mode = $v.mode;
      _target = $v.target;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(RevokeRequest other) {
    _$v = other as _$RevokeRequest;
  }

  @override
  void update(void Function(RevokeRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  RevokeRequest build() => _build();

  _$RevokeRequest _build() {
    final _$result = _$v ??
        _$RevokeRequest._(
          mode: BuiltValueNullFieldError.checkNotNull(
              mode, r'RevokeRequest', 'mode'),
          target: target,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
