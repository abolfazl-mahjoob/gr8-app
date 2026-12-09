import 'dart:ui' show AppLifecycleState;

import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/core/security/learner_lifecycle.dart';

void main() {
  test('Windows visibility transitions do not terminate learner grants', () {
    for (final state in AppLifecycleState.values) {
      expect(
        shouldEndLearnerSession(state, platform: TargetPlatform.windows),
        state == AppLifecycleState.detached,
        reason: state.name,
      );
    }
  });

  test('all other platforms retain the existing background policy', () {
    for (final platform in TargetPlatform.values) {
      if (platform == TargetPlatform.windows) continue;
      for (final state in AppLifecycleState.values) {
        expect(
          shouldEndLearnerSession(state, platform: platform),
          state == AppLifecycleState.hidden ||
              state == AppLifecycleState.paused ||
              state == AppLifecycleState.detached,
          reason: '${platform.name}: ${state.name}',
        );
      }
    }
  });
}
