//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'verify_challenge_request.g.dart';

/// VerifyChallengeRequest
///
/// Properties:
/// * [channel] 
/// * [address] 
/// * [purpose] 
/// * [challengeId] 
/// * [code] 
/// * [deviceLabel] 
@BuiltValue()
abstract class VerifyChallengeRequest implements Built<VerifyChallengeRequest, VerifyChallengeRequestBuilder> {
  @BuiltValueField(wireName: r'channel')
  VerifyChallengeRequestChannelEnum get channel;
  // enum channelEnum {  sms,  email,  };

  @BuiltValueField(wireName: r'address')
  String get address;

  @BuiltValueField(wireName: r'purpose')
  VerifyChallengeRequestPurposeEnum get purpose;
  // enum purposeEnum {  register,  login,  recover,  };

  @BuiltValueField(wireName: r'challenge_id')
  String get challengeId;

  @BuiltValueField(wireName: r'code')
  String get code;

  @BuiltValueField(wireName: r'device_label')
  String? get deviceLabel;

  VerifyChallengeRequest._();

  factory VerifyChallengeRequest([void updates(VerifyChallengeRequestBuilder b)]) = _$VerifyChallengeRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(VerifyChallengeRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<VerifyChallengeRequest> get serializer => _$VerifyChallengeRequestSerializer();
}

class _$VerifyChallengeRequestSerializer implements PrimitiveSerializer<VerifyChallengeRequest> {
  @override
  final Iterable<Type> types = const [VerifyChallengeRequest, _$VerifyChallengeRequest];

  @override
  final String wireName = r'VerifyChallengeRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    VerifyChallengeRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'channel';
    yield serializers.serialize(
      object.channel,
      specifiedType: const FullType(VerifyChallengeRequestChannelEnum),
    );
    yield r'address';
    yield serializers.serialize(
      object.address,
      specifiedType: const FullType(String),
    );
    yield r'purpose';
    yield serializers.serialize(
      object.purpose,
      specifiedType: const FullType(VerifyChallengeRequestPurposeEnum),
    );
    yield r'challenge_id';
    yield serializers.serialize(
      object.challengeId,
      specifiedType: const FullType(String),
    );
    yield r'code';
    yield serializers.serialize(
      object.code,
      specifiedType: const FullType(String),
    );
    if (object.deviceLabel != null) {
      yield r'device_label';
      yield serializers.serialize(
        object.deviceLabel,
        specifiedType: const FullType(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    VerifyChallengeRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required VerifyChallengeRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'channel':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(VerifyChallengeRequestChannelEnum),
          ) as VerifyChallengeRequestChannelEnum;
          result.channel = valueDes;
          break;
        case r'address':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.address = valueDes;
          break;
        case r'purpose':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(VerifyChallengeRequestPurposeEnum),
          ) as VerifyChallengeRequestPurposeEnum;
          result.purpose = valueDes;
          break;
        case r'challenge_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.challengeId = valueDes;
          break;
        case r'code':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.code = valueDes;
          break;
        case r'device_label':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.deviceLabel = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  VerifyChallengeRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = VerifyChallengeRequestBuilder();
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


class VerifyChallengeRequestChannelEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'sms')
  static const VerifyChallengeRequestChannelEnum sms = _$verifyChallengeRequestChannelEnum_sms;
  @BuiltValueEnumConst(wireName: r'email')
  static const VerifyChallengeRequestChannelEnum email = _$verifyChallengeRequestChannelEnum_email;

  static Serializer<VerifyChallengeRequestChannelEnum> get serializer => _$verifyChallengeRequestChannelEnumSerializer;

  const VerifyChallengeRequestChannelEnum._(String name): super(name);

  static BuiltSet<VerifyChallengeRequestChannelEnum> get values => _$verifyChallengeRequestChannelEnumValues;
  static VerifyChallengeRequestChannelEnum valueOf(String name) => _$verifyChallengeRequestChannelEnumValueOf(name);
}

class VerifyChallengeRequestPurposeEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'register')
  static const VerifyChallengeRequestPurposeEnum register = _$verifyChallengeRequestPurposeEnum_register;
  @BuiltValueEnumConst(wireName: r'login')
  static const VerifyChallengeRequestPurposeEnum login = _$verifyChallengeRequestPurposeEnum_login;
  @BuiltValueEnumConst(wireName: r'recover')
  static const VerifyChallengeRequestPurposeEnum recover = _$verifyChallengeRequestPurposeEnum_recover;

  static Serializer<VerifyChallengeRequestPurposeEnum> get serializer => _$verifyChallengeRequestPurposeEnumSerializer;

  const VerifyChallengeRequestPurposeEnum._(String name): super(name);

  static BuiltSet<VerifyChallengeRequestPurposeEnum> get values => _$verifyChallengeRequestPurposeEnumValues;
  static VerifyChallengeRequestPurposeEnum valueOf(String name) => _$verifyChallengeRequestPurposeEnumValueOf(name);
}

