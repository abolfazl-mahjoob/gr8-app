import 'dart:ui' show AppLifecycleState;

import 'package:flutter/foundation.dart';

/// Windows has a separately verified, lifetime-scoped native capture policy.
/// Focus and visibility changes are not evidence of capture or revocation.
bool get isWindowsCaptureHost =>
    defaultTargetPlatform == TargetPlatform.windows;

/// A detached view still ends every learner session. On Windows only, the
/// independent grant/expiry/revocation checks remain responsible for access
/// while the native window is alive, including temporary loss of visibility.
/// Other platforms keep the existing background/termination policy.
bool shouldEndLearnerSession(
  AppLifecycleState state, {
  TargetPlatform? platform,
}) {
  if (state == AppLifecycleState.detached) return true;
  if ((platform ?? defaultTargetPlatform) == TargetPlatform.windows) {
    return false;
  }
  return state == AppLifecycleState.hidden || state == AppLifecycleState.paused;
}
