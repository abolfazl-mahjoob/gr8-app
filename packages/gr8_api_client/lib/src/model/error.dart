//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'error.g.dart';

/// Error
///
/// Properties:
/// * [code] 
/// * [message] 
/// * [requestId] 
@BuiltValue()
abstract class Error implements Built<Error, ErrorBuilder> {
  @BuiltValueField(wireName: r'code')
  ErrorCodeEnum get code;
  // enum codeEnum {  NOT_READY,  NOT_FOUND,  METHOD_NOT_ALLOWED,  INTERNAL,  INVALID_JSON,  PAYLOAD_TOO_LARGE,  UNSUPPORTED_MEDIA_TYPE,  INVALID_AUTH_REQUEST,  AUTH_DENIED,  RATE_LIMITED,  AUTH_UNAVAILABLE,  FORBIDDEN,  CONFLICT,  };

  @BuiltValueField(wireName: r'message')
  String get message;

  @BuiltValueField(wireName: r'request_id')
  String get requestId;

  Error._();

  factory Error([void updates(ErrorBuilder b)]) = _$Error;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ErrorBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<Error> get serializer => _$ErrorSerializer();
}

class _$ErrorSerializer implements PrimitiveSerializer<Error> {
  @override
  final Iterable<Type> types = const [Error, _$Error];

  @override
  final String wireName = r'Error';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    Error object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'code';
    yield serializers.serialize(
      object.code,
      specifiedType: const FullType(ErrorCodeEnum),
    );
    yield r'message';
    yield serializers.serialize(
      object.message,
      specifiedType: const FullType(String),
    );
    yield r'request_id';
    yield serializers.serialize(
      object.requestId,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    Error object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required ErrorBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'code':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(ErrorCodeEnum),
          ) as ErrorCodeEnum;
          result.code = valueDes;
          break;
        case r'message':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.message = valueDes;
          break;
        case r'request_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.requestId = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  Error deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ErrorBuilder();
    final serializedList = (serialized as Iterable<Object?>).toList();
    final unhandled = <Object?>[];
    _deserializeProperties(
      serializers,
      serialized,
      specifiedType: specifiedType,
      serializedList: serializedList,
      unhandled: unhandled,
      result: result,
    );
    return result.build();
  }
}


class ErrorCodeEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'NOT_READY')
  static const ErrorCodeEnum NOT_READY = _$errorCodeEnum_NOT_READY;
  @BuiltValueEnumConst(wireName: r'NOT_FOUND')
  static const ErrorCodeEnum NOT_FOUND = _$errorCodeEnum_NOT_FOUND;
  @BuiltValueEnumConst(wireName: r'METHOD_NOT_ALLOWED')
  static const ErrorCodeEnum METHOD_NOT_ALLOWED = _$errorCodeEnum_METHOD_NOT_ALLOWED;
  @BuiltValueEnumConst(wireName: r'INTERNAL')
  static const ErrorCodeEnum INTERNAL = _$errorCodeEnum_INTERNAL;
  @BuiltValueEnumConst(wireName: r'INVALID_JSON')
  static const ErrorCodeEnum INVALID_JSON = _$errorCodeEnum_INVALID_JSON;
  @BuiltValueEnumConst(wireName: r'PAYLOAD_TOO_LARGE')
  static const ErrorCodeEnum PAYLOAD_TOO_LARGE = _$errorCodeEnum_PAYLOAD_TOO_LARGE;
  @BuiltValueEnumConst(wireName: r'UNSUPPORTED_MEDIA_TYPE')
  static const ErrorCodeEnum UNSUPPORTED_MEDIA_TYPE = _$errorCodeEnum_UNSUPPORTED_MEDIA_TYPE;
  @BuiltValueEnumConst(wireName: r'INVALID_AUTH_REQUEST')
  static const ErrorCodeEnum INVALID_AUTH_REQUEST = _$errorCodeEnum_INVALID_AUTH_REQUEST;
  @BuiltValueEnumConst(wireName: r'AUTH_DENIED')
  static const ErrorCodeEnum AUTH_DENIED = _$errorCodeEnum_AUTH_DENIED;
  @BuiltValueEnumConst(wireName: r'RATE_LIMITED')
  static const ErrorCodeEnum RATE_LIMITED = _$errorCodeEnum_RATE_LIMITED;
  @BuiltValueEnumConst(wireName: r'AUTH_UNAVAILABLE')
  static const ErrorCodeEnum AUTH_UNAVAILABLE = _$errorCodeEnum_AUTH_UNAVAILABLE;
  @BuiltValueEnumConst(wireName: r'FORBIDDEN')
  static const ErrorCodeEnum FORBIDDEN = _$errorCodeEnum_FORBIDDEN;
  @BuiltValueEnumConst(wireName: r'CONFLICT')
  static const ErrorCodeEnum CONFLICT = _$errorCodeEnum_CONFLICT;

  static Serializer<ErrorCodeEnum> get serializer => _$errorCodeEnumSerializer;

  const ErrorCodeEnum._(String name): super(name);

  static BuiltSet<ErrorCodeEnum> get values => _$errorCodeEnumValues;
  static ErrorCodeEnum valueOf(String name) => _$errorCodeEnumValueOf(name);
}

