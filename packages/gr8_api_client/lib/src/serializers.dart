//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_import

import 'package:one_of_serializer/any_of_serializer.dart';
import 'package:one_of_serializer/one_of_serializer.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/json_object.dart';
import 'package:built_value/serializer.dart';
import 'package:built_value/standard_json_plugin.dart';
import 'package:built_value/iso_8601_date_time_serializer.dart';
import 'package:gr8_api_client/src/date_serializer.dart';
import 'package:gr8_api_client/src/model/date.dart';

import 'package:gr8_api_client/src/model/challenge_request.dart';
import 'package:gr8_api_client/src/model/challenge_result.dart';
import 'package:gr8_api_client/src/model/credentials.dart';
import 'package:gr8_api_client/src/model/error.dart';
import 'package:gr8_api_client/src/model/principal.dart';
import 'package:gr8_api_client/src/model/refresh_request.dart';
import 'package:gr8_api_client/src/model/revoke_request.dart';
import 'package:gr8_api_client/src/model/session_list.dart';
import 'package:gr8_api_client/src/model/session_summary.dart';
import 'package:gr8_api_client/src/model/verify_challenge_request.dart';

part 'serializers.g.dart';

@SerializersFor([
  ChallengeRequest,
  ChallengeResult,
  Credentials,
  Error,
  Principal,
  RefreshRequest,
  RevokeRequest,
  SessionList,
  SessionSummary,
  VerifyChallengeRequest,
])
Serializers serializers = (_$serializers.toBuilder()
      ..addBuilderFactory(
        const FullType(BuiltList, [FullType(SessionSummary)]),
        () => ListBuilder<SessionSummary>(),
      )
      ..add(const OneOfSerializer())
      ..add(const AnyOfSerializer())
      ..add(const DateSerializer())
      ..add(Iso8601DateTimeSerializer())
    ).build();

Serializers standardSerializers =
    (serializers.toBuilder()..addPlugin(StandardJsonPlugin())).build();
