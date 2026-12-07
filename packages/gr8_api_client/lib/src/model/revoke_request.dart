//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'revoke_request.g.dart';

/// RevokeRequest
///
/// Properties:
/// * [mode] 
/// * [target] 
@BuiltValue()
abstract class RevokeRequest implements Built<RevokeRequest, RevokeRequestBuilder> {
  @BuiltValueField(wireName: r'mode')
  RevokeRequestModeEnum get mode;
  // enum modeEnum {  current,  all,  session,  device,  };

  @BuiltValueField(wireName: r'target')
  String? get target;

  RevokeRequest._();

  factory RevokeRequest([void updates(RevokeRequestBuilder b)]) = _$RevokeRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(RevokeRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<RevokeRequest> get serializer => _$RevokeRequestSerializer();
}

class _$RevokeRequestSerializer implements PrimitiveSerializer<RevokeRequest> {
  @override
  final Iterable<Type> types = const [RevokeRequest, _$RevokeRequest];

  @override
  final String wireName = r'RevokeRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    RevokeRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'mode';
    yield serializers.serialize(
      object.mode,
      specifiedType: const FullType(RevokeRequestModeEnum),
    );
    if (object.target != null) {
      yield r'target';
      yield serializers.serialize(
        object.target,
        specifiedType: const FullType(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    RevokeRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required RevokeRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'mode':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(RevokeRequestModeEnum),
          ) as RevokeRequestModeEnum;
          result.mode = valueDes;
          break;
        case r'target':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.target = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  RevokeRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = RevokeRequestBuilder();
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


class RevokeRequestModeEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'current')
  static const RevokeRequestModeEnum current = _$revokeRequestModeEnum_current;
  @BuiltValueEnumConst(wireName: r'all')
  static const RevokeRequestModeEnum all = _$revokeRequestModeEnum_all;
  @BuiltValueEnumConst(wireName: r'session')
  static const RevokeRequestModeEnum session = _$revokeRequestModeEnum_session;
  @BuiltValueEnumConst(wireName: r'device')
  static const RevokeRequestModeEnum device = _$revokeRequestModeEnum_device;

  static Serializer<RevokeRequestModeEnum> get serializer => _$revokeRequestModeEnumSerializer;

  const RevokeRequestModeEnum._(String name): super(name);

  static BuiltSet<RevokeRequestModeEnum> get values => _$revokeRequestModeEnumValues;
  static RevokeRequestModeEnum valueOf(String name) => _$revokeRequestModeEnumValueOf(name);
}

