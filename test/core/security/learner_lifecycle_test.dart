import 'dart:ui' show AppLifecycleState;

import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/core/security/learner_lifecycle.dart';

void main() {
  test('only actual background or detach ends a learner grant', () {
    for (final state in AppLifecycleState.values) {
      expect(
        shouldEndLearnerSession(state),
        state == AppLifecycleState.paused ||
            state == AppLifecycleState.detached,
        reason: state.name,
      );
    }
  });

  test('focus transitions never initiate foreground validation', () {
    final foreground = ForegroundReturn();
    for (var i = 0; i < 3; i++) {
      expect(foreground.observe(AppLifecycleState.inactive), isFalse);
      expect(foreground.observe(AppLifecycleState.resumed), isFalse);
    }
  });

  test('a real visibility loss initiates exactly one foreground check', () {
    for (final away in [
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.detached,
    ]) {
      final foreground = ForegroundReturn();
      expect(foreground.observe(away), isFalse);
      expect(foreground.observe(AppLifecycleState.inactive), isFalse);
      expect(foreground.observe(AppLifecycleState.resumed), isTrue);
      expect(foreground.observe(AppLifecycleState.resumed), isFalse);
    }
  });
}
