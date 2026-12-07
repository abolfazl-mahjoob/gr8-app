//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'challenge_request.g.dart';

/// ChallengeRequest
///
/// Properties:
/// * [channel] 
/// * [address] 
/// * [purpose] 
@BuiltValue()
abstract class ChallengeRequest implements Built<ChallengeRequest, ChallengeRequestBuilder> {
  @BuiltValueField(wireName: r'channel')
  ChallengeRequestChannelEnum get channel;
  // enum channelEnum {  sms,  email,  };

  @BuiltValueField(wireName: r'address')
  String get address;

  @BuiltValueField(wireName: r'purpose')
  ChallengeRequestPurposeEnum get purpose;
  // enum purposeEnum {  register,  login,  recover,  };

  ChallengeRequest._();

  factory ChallengeRequest([void updates(ChallengeRequestBuilder b)]) = _$ChallengeRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ChallengeRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ChallengeRequest> get serializer => _$ChallengeRequestSerializer();
}

class _$ChallengeRequestSerializer implements PrimitiveSerializer<ChallengeRequest> {
  @override
  final Iterable<Type> types = const [ChallengeRequest, _$ChallengeRequest];

  @override
  final String wireName = r'ChallengeRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ChallengeRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'channel';
    yield serializers.serialize(
      object.channel,
      specifiedType: const FullType(ChallengeRequestChannelEnum),
    );
    yield r'address';
    yield serializers.serialize(
      object.address,
      specifiedType: const FullType(String),
    );
    yield r'purpose';
    yield serializers.serialize(
      object.purpose,
      specifiedType: const FullType(ChallengeRequestPurposeEnum),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    ChallengeRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required ChallengeRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'channel':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(ChallengeRequestChannelEnum),
          ) as ChallengeRequestChannelEnum;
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
            specifiedType: const FullType(ChallengeRequestPurposeEnum),
          ) as ChallengeRequestPurposeEnum;
          result.purpose = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  ChallengeRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ChallengeRequestBuilder();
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


class ChallengeRequestChannelEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'sms')
  static const ChallengeRequestChannelEnum sms = _$challengeRequestChannelEnum_sms;
  @BuiltValueEnumConst(wireName: r'email')
  static const ChallengeRequestChannelEnum email = _$challengeRequestChannelEnum_email;

  static Serializer<ChallengeRequestChannelEnum> get serializer => _$challengeRequestChannelEnumSerializer;

  const ChallengeRequestChannelEnum._(String name): super(name);

  static BuiltSet<ChallengeRequestChannelEnum> get values => _$challengeRequestChannelEnumValues;
  static ChallengeRequestChannelEnum valueOf(String name) => _$challengeRequestChannelEnumValueOf(name);
}

class ChallengeRequestPurposeEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'register')
  static const ChallengeRequestPurposeEnum register = _$challengeRequestPurposeEnum_register;
  @BuiltValueEnumConst(wireName: r'login')
  static const ChallengeRequestPurposeEnum login = _$challengeRequestPurposeEnum_login;
  @BuiltValueEnumConst(wireName: r'recover')
  static const ChallengeRequestPurposeEnum recover = _$challengeRequestPurposeEnum_recover;

  static Serializer<ChallengeRequestPurposeEnum> get serializer => _$challengeRequestPurposeEnumSerializer;

  const ChallengeRequestPurposeEnum._(String name): super(name);

  static BuiltSet<ChallengeRequestPurposeEnum> get values => _$challengeRequestPurposeEnumValues;
  static ChallengeRequestPurposeEnum valueOf(String name) => _$challengeRequestPurposeEnumValueOf(name);
}

