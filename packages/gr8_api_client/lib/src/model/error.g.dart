// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'error.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const ErrorCodeEnum _$errorCodeEnum_NOT_READY =
    const ErrorCodeEnum._('NOT_READY');
const ErrorCodeEnum _$errorCodeEnum_NOT_FOUND =
    const ErrorCodeEnum._('NOT_FOUND');
const ErrorCodeEnum _$errorCodeEnum_METHOD_NOT_ALLOWED =
    const ErrorCodeEnum._('METHOD_NOT_ALLOWED');
const ErrorCodeEnum _$errorCodeEnum_INTERNAL =
    const ErrorCodeEnum._('INTERNAL');
const ErrorCodeEnum _$errorCodeEnum_INVALID_JSON =
    const ErrorCodeEnum._('INVALID_JSON');
const ErrorCodeEnum _$errorCodeEnum_PAYLOAD_TOO_LARGE =
    const ErrorCodeEnum._('PAYLOAD_TOO_LARGE');
const ErrorCodeEnum _$errorCodeEnum_UNSUPPORTED_MEDIA_TYPE =
    const ErrorCodeEnum._('UNSUPPORTED_MEDIA_TYPE');
const ErrorCodeEnum _$errorCodeEnum_INVALID_AUTH_REQUEST =
    const ErrorCodeEnum._('INVALID_AUTH_REQUEST');
const ErrorCodeEnum _$errorCodeEnum_AUTH_DENIED =
    const ErrorCodeEnum._('AUTH_DENIED');
const ErrorCodeEnum _$errorCodeEnum_RATE_LIMITED =
    const ErrorCodeEnum._('RATE_LIMITED');
const ErrorCodeEnum _$errorCodeEnum_AUTH_UNAVAILABLE =
    const ErrorCodeEnum._('AUTH_UNAVAILABLE');
const ErrorCodeEnum _$errorCodeEnum_FORBIDDEN =
    const ErrorCodeEnum._('FORBIDDEN');
const ErrorCodeEnum _$errorCodeEnum_CONFLICT =
    const ErrorCodeEnum._('CONFLICT');

ErrorCodeEnum _$errorCodeEnumValueOf(String name) {
  switch (name) {
    case 'NOT_READY':
      return _$errorCodeEnum_NOT_READY;
    case 'NOT_FOUND':
      return _$errorCodeEnum_NOT_FOUND;
    case 'METHOD_NOT_ALLOWED':
      return _$errorCodeEnum_METHOD_NOT_ALLOWED;
    case 'INTERNAL':
      return _$errorCodeEnum_INTERNAL;
    case 'INVALID_JSON':
      return _$errorCodeEnum_INVALID_JSON;
    case 'PAYLOAD_TOO_LARGE':
      return _$errorCodeEnum_PAYLOAD_TOO_LARGE;
    case 'UNSUPPORTED_MEDIA_TYPE':
      return _$errorCodeEnum_UNSUPPORTED_MEDIA_TYPE;
    case 'INVALID_AUTH_REQUEST':
      return _$errorCodeEnum_INVALID_AUTH_REQUEST;
    case 'AUTH_DENIED':
      return _$errorCodeEnum_AUTH_DENIED;
    case 'RATE_LIMITED':
      return _$errorCodeEnum_RATE_LIMITED;
    case 'AUTH_UNAVAILABLE':
      return _$errorCodeEnum_AUTH_UNAVAILABLE;
    case 'FORBIDDEN':
      return _$errorCodeEnum_FORBIDDEN;
    case 'CONFLICT':
      return _$errorCodeEnum_CONFLICT;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<ErrorCodeEnum> _$errorCodeEnumValues =
    BuiltSet<ErrorCodeEnum>(const <ErrorCodeEnum>[
  _$errorCodeEnum_NOT_READY,
  _$errorCodeEnum_NOT_FOUND,
  _$errorCodeEnum_METHOD_NOT_ALLOWED,
  _$errorCodeEnum_INTERNAL,
  _$errorCodeEnum_INVALID_JSON,
  _$errorCodeEnum_PAYLOAD_TOO_LARGE,
  _$errorCodeEnum_UNSUPPORTED_MEDIA_TYPE,
  _$errorCodeEnum_INVALID_AUTH_REQUEST,
  _$errorCodeEnum_AUTH_DENIED,
  _$errorCodeEnum_RATE_LIMITED,
  _$errorCodeEnum_AUTH_UNAVAILABLE,
  _$errorCodeEnum_FORBIDDEN,
  _$errorCodeEnum_CONFLICT,
]);

Serializer<ErrorCodeEnum> _$errorCodeEnumSerializer =
    _$ErrorCodeEnumSerializer();

class _$ErrorCodeEnumSerializer implements PrimitiveSerializer<ErrorCodeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'NOT_READY': 'NOT_READY',
    'NOT_FOUND': 'NOT_FOUND',
    'METHOD_NOT_ALLOWED': 'METHOD_NOT_ALLOWED',
    'INTERNAL': 'INTERNAL',
    'INVALID_JSON': 'INVALID_JSON',
    'PAYLOAD_TOO_LARGE': 'PAYLOAD_TOO_LARGE',
    'UNSUPPORTED_MEDIA_TYPE': 'UNSUPPORTED_MEDIA_TYPE',
    'INVALID_AUTH_REQUEST': 'INVALID_AUTH_REQUEST',
    'AUTH_DENIED': 'AUTH_DENIED',
    'RATE_LIMITED': 'RATE_LIMITED',
    'AUTH_UNAVAILABLE': 'AUTH_UNAVAILABLE',
    'FORBIDDEN': 'FORBIDDEN',
    'CONFLICT': 'CONFLICT',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'NOT_READY': 'NOT_READY',
    'NOT_FOUND': 'NOT_FOUND',
    'METHOD_NOT_ALLOWED': 'METHOD_NOT_ALLOWED',
    'INTERNAL': 'INTERNAL',
    'INVALID_JSON': 'INVALID_JSON',
    'PAYLOAD_TOO_LARGE': 'PAYLOAD_TOO_LARGE',
    'UNSUPPORTED_MEDIA_TYPE': 'UNSUPPORTED_MEDIA_TYPE',
    'INVALID_AUTH_REQUEST': 'INVALID_AUTH_REQUEST',
    'AUTH_DENIED': 'AUTH_DENIED',
    'RATE_LIMITED': 'RATE_LIMITED',
    'AUTH_UNAVAILABLE': 'AUTH_UNAVAILABLE',
    'FORBIDDEN': 'FORBIDDEN',
    'CONFLICT': 'CONFLICT',
  };

  @override
  final Iterable<Type> types = const <Type>[ErrorCodeEnum];
  @override
  final String wireName = 'ErrorCodeEnum';

  @override
  Object serialize(Serializers serializers, ErrorCodeEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  ErrorCodeEnum deserialize(Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      ErrorCodeEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$Error extends Error {
  @override
  final ErrorCodeEnum code;
  @override
  final String message;
  @override
  final String requestId;

  factory _$Error([void Function(ErrorBuilder)? updates]) =>
      (ErrorBuilder()..update(updates))._build();

  _$Error._(
      {required this.code, required this.message, required this.requestId})
      : super._();
  @override
  Error rebuild(void Function(ErrorBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ErrorBuilder toBuilder() => ErrorBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is Error &&
        code == other.code &&
        message == other.message &&
        requestId == other.requestId;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, code.hashCode);
    _$hash = $jc(_$hash, message.hashCode);
    _$hash = $jc(_$hash, requestId.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'Error')
          ..add('code', code)
          ..add('message', message)
          ..add('requestId', requestId))
        .toString();
  }
}

class ErrorBuilder implements Builder<Error, ErrorBuilder> {
  _$Error? _$v;

  ErrorCodeEnum? _code;
  ErrorCodeEnum? get code => _$this._code;
  set code(ErrorCodeEnum? code) => _$this._code = code;

  String? _message;
  String? get message => _$this._message;
  set message(String? message) => _$this._message = message;

  String? _requestId;
  String? get requestId => _$this._requestId;
  set requestId(String? requestId) => _$this._requestId = requestId;

  ErrorBuilder() {
    Error._defaults(this);
  }

  ErrorBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _code = $v.code;
      _message = $v.message;
      _requestId = $v.requestId;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(Error other) {
    _$v = other as _$Error;
  }

  @override
  void update(void Function(ErrorBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  Error build() => _build();

  _$Error _build() {
    final _$result = _$v ??
        _$Error._(
          code: BuiltValueNullFieldError.checkNotNull(code, r'Error', 'code'),
          message: BuiltValueNullFieldError.checkNotNull(
              message, r'Error', 'message'),
          requestId: BuiltValueNullFieldError.checkNotNull(
              requestId, r'Error', 'requestId'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
