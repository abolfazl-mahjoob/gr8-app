import 'dart:ui' show AppLifecycleState;

/// Focus and visibility are not security signals on any platform.
/// Paused is a real mobile background transition; detached ends the view.
/// Flutter synthesizes hidden on its way to paused, so hidden alone never
/// terminates a grant. Desktop minimize also leaves grants intact.
bool shouldEndLearnerSession(AppLifecycleState state) =>
    state == AppLifecycleState.detached || state == AppLifecycleState.paused;

/// Only a return from a non-visible or detached app needs foreground checks.
/// Inactive/resumed pairs are ordinary focus changes and do not trigger IO.
final class ForegroundReturn {
  bool _away = false;

  bool observe(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _away = true;
        return false;
      case AppLifecycleState.inactive:
        return false;
      case AppLifecycleState.resumed:
        final returned = _away;
        _away = false;
        return returned;
    }
  }
}
