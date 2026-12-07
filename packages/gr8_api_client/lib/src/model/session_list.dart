//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:gr8_api_client/src/model/session_summary.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'session_list.g.dart';

/// SessionList
///
/// Properties:
/// * [sessions] 
/// * [truncated] 
@BuiltValue()
abstract class SessionList implements Built<SessionList, SessionListBuilder> {
  @BuiltValueField(wireName: r'sessions')
  BuiltList<SessionSummary> get sessions;

  @BuiltValueField(wireName: r'truncated')
  bool get truncated;

  SessionList._();

  factory SessionList([void updates(SessionListBuilder b)]) = _$SessionList;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SessionListBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SessionList> get serializer => _$SessionListSerializer();
}

class _$SessionListSerializer implements PrimitiveSerializer<SessionList> {
  @override
  final Iterable<Type> types = const [SessionList, _$SessionList];

  @override
  final String wireName = r'SessionList';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SessionList object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'sessions';
    yield serializers.serialize(
      object.sessions,
      specifiedType: const FullType(BuiltList, [FullType(SessionSummary)]),
    );
    yield r'truncated';
    yield serializers.serialize(
      object.truncated,
      specifiedType: const FullType(bool),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SessionList object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SessionListBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'sessions':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(SessionSummary)]),
          ) as BuiltList<SessionSummary>;
          result.sessions.replace(valueDes);
          break;
        case r'truncated':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.truncated = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SessionList deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SessionListBuilder();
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


