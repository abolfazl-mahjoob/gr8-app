import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// One motion language for all native screens. Never retain an outgoing
/// authenticated widget in a separate animation cache.
abstract final class Gr8Motion {
  static const tabDuration = Duration(milliseconds: 220);
  static const desktopDuration = Duration(milliseconds: 200);
  static const pressDuration = Duration(milliseconds: 120);
  static const curve = Curves.easeOutCubic;

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  static bool desktop(BuildContext context) =>
      switch (Theme.of(context).platform) {
        TargetPlatform.windows ||
        TargetPlatform.macOS ||
        TargetPlatform.linux => true,
        _ => false,
      };

  static Widget entrance(
    BuildContext context,
    Animation<double> animation,
    Widget child,
  ) {
    if (reduced(context)) return child;
    final progress = animation.drive(CurveTween(curve: curve));
    if (desktop(context)) {
      return FadeTransition(
        opacity: progress,
        child: AnimatedBuilder(
          animation: progress,
          child: child,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, 8 * (1 - progress.value)),
            child: child,
          ),
        ),
      );
    }
    return FadeTransition(
      opacity: progress,
      child: ScaleTransition(
        scale: progress.drive(Tween<double>(begin: .98, end: 1)),
        child: child,
      ),
    );
  }

  static const pageTransitions = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: _Gr8CupertinoTransitions(),
      TargetPlatform.iOS: _Gr8CupertinoTransitions(),
      TargetPlatform.fuchsia: _Gr8CupertinoTransitions(),
      TargetPlatform.windows: _Gr8DesktopTransitions(),
      TargetPlatform.macOS: _Gr8DesktopTransitions(),
      TargetPlatform.linux: _Gr8DesktopTransitions(),
    },
  );
}

class _Gr8CupertinoTransitions extends CupertinoPageTransitionsBuilder {
  const _Gr8CupertinoTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => Gr8Motion.reduced(context)
      ? child
      : super.buildTransitions(
          route,
          context,
          animation,
          secondaryAnimation,
          child,
        );
}

class _Gr8DesktopTransitions extends PageTransitionsBuilder {
  const _Gr8DesktopTransitions();

  @override
  Duration get transitionDuration => Gr8Motion.desktopDuration;

  @override
  Duration get reverseTransitionDuration => Gr8Motion.desktopDuration;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => Gr8Motion.entrance(context, animation, child);
}

/// Enter a new section without holding the previous section or its data.
class Gr8SectionEntrance extends StatelessWidget {
  const Gr8SectionEntrance({
    required this.child,
    this.animate = true,
    super.key,
  });

  final Widget child;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    if (!animate || Gr8Motion.reduced(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Gr8Motion.desktop(context)
          ? Gr8Motion.desktopDuration
          : Gr8Motion.tabDuration,
      builder: (context, value, child) => Gr8Motion.entrance(
        context,
        AlwaysStoppedAnimation<double>(value),
        child!,
      ),
      child: child,
    );
  }
}
