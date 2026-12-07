// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'verify_challenge_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const VerifyChallengeRequestChannelEnum
    _$verifyChallengeRequestChannelEnum_sms =
    const VerifyChallengeRequestChannelEnum._('sms');
const VerifyChallengeRequestChannelEnum
    _$verifyChallengeRequestChannelEnum_email =
    const VerifyChallengeRequestChannelEnum._('email');

VerifyChallengeRequestChannelEnum _$verifyChallengeRequestChannelEnumValueOf(
    String name) {
  switch (name) {
    case 'sms':
      return _$verifyChallengeRequestChannelEnum_sms;
    case 'email':
      return _$verifyChallengeRequestChannelEnum_email;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<VerifyChallengeRequestChannelEnum>
    _$verifyChallengeRequestChannelEnumValues = BuiltSet<
        VerifyChallengeRequestChannelEnum>(const <VerifyChallengeRequestChannelEnum>[
  _$verifyChallengeRequestChannelEnum_sms,
  _$verifyChallengeRequestChannelEnum_email,
]);

const VerifyChallengeRequestPurposeEnum
    _$verifyChallengeRequestPurposeEnum_register =
    const VerifyChallengeRequestPurposeEnum._('register');
const VerifyChallengeRequestPurposeEnum
    _$verifyChallengeRequestPurposeEnum_login =
    const VerifyChallengeRequestPurposeEnum._('login');
const VerifyChallengeRequestPurposeEnum
    _$verifyChallengeRequestPurposeEnum_recover =
    const VerifyChallengeRequestPurposeEnum._('recover');

VerifyChallengeRequestPurposeEnum _$verifyChallengeRequestPurposeEnumValueOf(
    String name) {
  switch (name) {
    case 'register':
      return _$verifyChallengeRequestPurposeEnum_register;
    case 'login':
      return _$verifyChallengeRequestPurposeEnum_login;
    case 'recover':
      return _$verifyChallengeRequestPurposeEnum_recover;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<VerifyChallengeRequestPurposeEnum>
    _$verifyChallengeRequestPurposeEnumValues = BuiltSet<
        VerifyChallengeRequestPurposeEnum>(const <VerifyChallengeRequestPurposeEnum>[
  _$verifyChallengeRequestPurposeEnum_register,
  _$verifyChallengeRequestPurposeEnum_login,
  _$verifyChallengeRequestPurposeEnum_recover,
]);

Serializer<VerifyChallengeRequestChannelEnum>
    _$verifyChallengeRequestChannelEnumSerializer =
    _$VerifyChallengeRequestChannelEnumSerializer();
Serializer<VerifyChallengeRequestPurposeEnum>
    _$verifyChallengeRequestPurposeEnumSerializer =
    _$VerifyChallengeRequestPurposeEnumSerializer();

class _$VerifyChallengeRequestChannelEnumSerializer
    implements PrimitiveSerializer<VerifyChallengeRequestChannelEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'sms': 'sms',
    'email': 'email',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'sms': 'sms',
    'email': 'email',
  };

  @override
  final Iterable<Type> types = const <Type>[VerifyChallengeRequestChannelEnum];
  @override
  final String wireName = 'VerifyChallengeRequestChannelEnum';

  @override
  Object serialize(
          Serializers serializers, VerifyChallengeRequestChannelEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  VerifyChallengeRequestChannelEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      VerifyChallengeRequestChannelEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$VerifyChallengeRequestPurposeEnumSerializer
    implements PrimitiveSerializer<VerifyChallengeRequestPurposeEnum> {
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
  final Iterable<Type> types = const <Type>[VerifyChallengeRequestPurposeEnum];
  @override
  final String wireName = 'VerifyChallengeRequestPurposeEnum';

  @override
  Object serialize(
          Serializers serializers, VerifyChallengeRequestPurposeEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  VerifyChallengeRequestPurposeEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      VerifyChallengeRequestPurposeEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$VerifyChallengeRequest extends VerifyChallengeRequest {
  @override
  final VerifyChallengeRequestChannelEnum channel;
  @override
  final String address;
  @override
  final VerifyChallengeRequestPurposeEnum purpose;
  @override
  final String challengeId;
  @override
  final String code;
  @override
  final String? deviceLabel;

  factory _$VerifyChallengeRequest(
          [void Function(VerifyChallengeRequestBuilder)? updates]) =>
      (VerifyChallengeRequestBuilder()..update(updates))._build();

  _$VerifyChallengeRequest._(
      {required this.channel,
      required this.address,
      required this.purpose,
      required this.challengeId,
      required this.code,
      this.deviceLabel})
      : super._();
  @override
  VerifyChallengeRequest rebuild(
          void Function(VerifyChallengeRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  VerifyChallengeRequestBuilder toBuilder() =>
      VerifyChallengeRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is VerifyChallengeRequest &&
        channel == other.channel &&
        address == other.address &&
        purpose == other.purpose &&
        challengeId == other.challengeId &&
        code == other.code &&
        deviceLabel == other.deviceLabel;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, channel.hashCode);
    _$hash = $jc(_$hash, address.hashCode);
    _$hash = $jc(_$hash, purpose.hashCode);
    _$hash = $jc(_$hash, challengeId.hashCode);
    _$hash = $jc(_$hash, code.hashCode);
    _$hash = $jc(_$hash, deviceLabel.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'VerifyChallengeRequest')
          ..add('channel', channel)
          ..add('address', address)
          ..add('purpose', purpose)
          ..add('challengeId', challengeId)
          ..add('code', code)
          ..add('deviceLabel', deviceLabel))
        .toString();
  }
}

class VerifyChallengeRequestBuilder
    implements Builder<VerifyChallengeRequest, VerifyChallengeRequestBuilder> {
  _$VerifyChallengeRequest? _$v;

  VerifyChallengeRequestChannelEnum? _channel;
  VerifyChallengeRequestChannelEnum? get channel => _$this._channel;
  set channel(VerifyChallengeRequestChannelEnum? channel) =>
      _$this._channel = channel;

  String? _address;
  String? get address => _$this._address;
  set address(String? address) => _$this._address = address;

  VerifyChallengeRequestPurposeEnum? _purpose;
  VerifyChallengeRequestPurposeEnum? get purpose => _$this._purpose;
  set purpose(VerifyChallengeRequestPurposeEnum? purpose) =>
      _$this._purpose = purpose;

  String? _challengeId;
  String? get challengeId => _$this._challengeId;
  set challengeId(String? challengeId) => _$this._challengeId = challengeId;

  String? _code;
  String? get code => _$this._code;
  set code(String? code) => _$this._code = code;

  String? _deviceLabel;
  String? get deviceLabel => _$this._deviceLabel;
  set deviceLabel(String? deviceLabel) => _$this._deviceLabel = deviceLabel;

  VerifyChallengeRequestBuilder() {
    VerifyChallengeRequest._defaults(this);
  }

  VerifyChallengeRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _channel = $v.channel;
      _address = $v.address;
      _purpose = $v.purpose;
      _challengeId = $v.challengeId;
      _code = $v.code;
      _deviceLabel = $v.deviceLabel;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(VerifyChallengeRequest other) {
    _$v = other as _$VerifyChallengeRequest;
  }

  @override
  void update(void Function(VerifyChallengeRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  VerifyChallengeRequest build() => _build();

  _$VerifyChallengeRequest _build() {
    final _$result = _$v ??
        _$VerifyChallengeRequest._(
          channel: BuiltValueNullFieldError.checkNotNull(
              channel, r'VerifyChallengeRequest', 'channel'),
          address: BuiltValueNullFieldError.checkNotNull(
              address, r'VerifyChallengeRequest', 'address'),
          purpose: BuiltValueNullFieldError.checkNotNull(
              purpose, r'VerifyChallengeRequest', 'purpose'),
          challengeId: BuiltValueNullFieldError.checkNotNull(
              challengeId, r'VerifyChallengeRequest', 'challengeId'),
          code: BuiltValueNullFieldError.checkNotNull(
              code, r'VerifyChallengeRequest', 'code'),
          deviceLabel: deviceLabel,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
