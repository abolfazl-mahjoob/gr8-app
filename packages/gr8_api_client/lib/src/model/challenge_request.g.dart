// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'challenge_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const ChallengeRequestChannelEnum _$challengeRequestChannelEnum_sms =
    const ChallengeRequestChannelEnum._('sms');
const ChallengeRequestChannelEnum _$challengeRequestChannelEnum_email =
    const ChallengeRequestChannelEnum._('email');

ChallengeRequestChannelEnum _$challengeRequestChannelEnumValueOf(String name) {
  switch (name) {
    case 'sms':
      return _$challengeRequestChannelEnum_sms;
    case 'email':
      return _$challengeRequestChannelEnum_email;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<ChallengeRequestChannelEnum>
    _$challengeRequestChannelEnumValues =
    BuiltSet<ChallengeRequestChannelEnum>(const <ChallengeRequestChannelEnum>[
  _$challengeRequestChannelEnum_sms,
  _$challengeRequestChannelEnum_email,
]);

const ChallengeRequestPurposeEnum _$challengeRequestPurposeEnum_register =
    const ChallengeRequestPurposeEnum._('register');
const ChallengeRequestPurposeEnum _$challengeRequestPurposeEnum_login =
    const ChallengeRequestPurposeEnum._('login');
const ChallengeRequestPurposeEnum _$challengeRequestPurposeEnum_recover =
    const ChallengeRequestPurposeEnum._('recover');

ChallengeRequestPurposeEnum _$challengeRequestPurposeEnumValueOf(String name) {
  switch (name) {
    case 'register':
      return _$challengeRequestPurposeEnum_register;
    case 'login':
      return _$challengeRequestPurposeEnum_login;
    case 'recover':
      return _$challengeRequestPurposeEnum_recover;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<ChallengeRequestPurposeEnum>
    _$challengeRequestPurposeEnumValues =
    BuiltSet<ChallengeRequestPurposeEnum>(const <ChallengeRequestPurposeEnum>[
  _$challengeRequestPurposeEnum_register,
  _$challengeRequestPurposeEnum_login,
  _$challengeRequestPurposeEnum_recover,
]);

Serializer<ChallengeRequestChannelEnum>
    _$challengeRequestChannelEnumSerializer =
    _$ChallengeRequestChannelEnumSerializer();
Serializer<ChallengeRequestPurposeEnum>
    _$challengeRequestPurposeEnumSerializer =
    _$ChallengeRequestPurposeEnumSerializer();

class _$ChallengeRequestChannelEnumSerializer
    implements PrimitiveSerializer<ChallengeRequestChannelEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'sms': 'sms',
    'email': 'email',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'sms': 'sms',
    'email': 'email',
  };

  @override
  final Iterable<Type> types = const <Type>[ChallengeRequestChannelEnum];
  @override
  final String wireName = 'ChallengeRequestChannelEnum';

  @override
  Object serialize(Serializers serializers, ChallengeRequestChannelEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  ChallengeRequestChannelEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      ChallengeRequestChannelEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$ChallengeRequestPurposeEnumSerializer
    implements PrimitiveSerializer<ChallengeRequestPurposeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'register': 'register',
    'login': 'login',
    'recover': 'recover',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'register': 'register',
    'login': 'login',
    'recover': 'recover',
  };

  @override
  final Iterable<Type> types = const <Type>[ChallengeRequestPurposeEnum];
  @override
  final String wireName = 'ChallengeRequestPurposeEnum';

  @override
  Object serialize(Serializers serializers, ChallengeRequestPurposeEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  ChallengeRequestPurposeEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      ChallengeRequestPurposeEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$ChallengeRequest extends ChallengeRequest {
  @override
  final ChallengeRequestChannelEnum channel;
  @override
  final String address;
  @override
  final ChallengeRequestPurposeEnum purpose;

  factory _$ChallengeRequest(
          [void Function(ChallengeRequestBuilder)? updates]) =>
      (ChallengeRequestBuilder()..update(updates))._build();

  _$ChallengeRequest._(
      {required this.channel, required this.address, required this.purpose})
      : super._();
  @override
  ChallengeRequest rebuild(void Function(ChallengeRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ChallengeRequestBuilder toBuilder() =>
      ChallengeRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ChallengeRequest &&
        channel == other.channel &&
        address == other.address &&
        purpose == other.purpose;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, channel.hashCode);
    _$hash = $jc(_$hash, address.hashCode);
    _$hash = $jc(_$hash, purpose.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ChallengeRequest')
          ..add('channel', channel)
          ..add('address', address)
          ..add('purpose', purpose))
        .toString();
  }
}

class ChallengeRequestBuilder
    implements Builder<ChallengeRequest, ChallengeRequestBuilder> {
  _$ChallengeRequest? _$v;

  ChallengeRequestChannelEnum? _channel;
  ChallengeRequestChannelEnum? get channel => _$this._channel;
  set channel(ChallengeRequestChannelEnum? channel) =>
      _$this._channel = channel;

  String? _address;
  String? get address => _$this._address;
  set address(String? address) => _$this._address = address;

  ChallengeRequestPurposeEnum? _purpose;
  ChallengeRequestPurposeEnum? get purpose => _$this._purpose;
  set purpose(ChallengeRequestPurposeEnum? purpose) =>
      _$this._purpose = purpose;

  ChallengeRequestBuilder() {
    ChallengeRequest._defaults(this);
  }

  ChallengeRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _channel = $v.channel;
      _address = $v.address;
      _purpose = $v.purpose;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ChallengeRequest other) {
    _$v = other as _$ChallengeRequest;
  }

  @override
  void update(void Function(ChallengeRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ChallengeRequest build() => _build();

  _$ChallengeRequest _build() {
    final _$result = _$v ??
        _$ChallengeRequest._(
          channel: BuiltValueNullFieldError.checkNotNull(
              channel, r'ChallengeRequest', 'channel'),
          address: BuiltValueNullFieldError.checkNotNull(
              address, r'ChallengeRequest', 'address'),
          purpose: BuiltValueNullFieldError.checkNotNull(
              purpose, r'ChallengeRequest', 'purpose'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
