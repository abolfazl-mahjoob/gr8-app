import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// One motion language for all native screens. Never retain an outgoing
/// authenticated widget in a separate animation cache.
abstract final class Gr8Motion {
  static const tabDuration = Duration(milliseconds: 210);
  static const desktopDuration = Duration(milliseconds: 180);
  static const pressDuration = Duration(milliseconds: 110);
  static const curve = Curves.easeOutQuart;

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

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
        opacity: progress.drive(Tween<double>(begin: .92, end: 1)),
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

  /// Destination motion is confined to the scroll viewport. The shell stays
  /// fully opaque; no full-screen opacity layer or outgoing page cache.
  static Widget contentEntrance(
    BuildContext context,
    Animation<double> animation,
    Widget child,
  ) {
    if (reduced(context)) return child;
    final progress = animation.drive(CurveTween(curve: curve));
    final distance = desktop(context) ? 8.0 : 6.0;
    return ClipRect(
      child: AnimatedBuilder(
        animation: progress,
        child: child,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, distance * (1 - progress.value)),
          child: child,
        ),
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

/// Top-level routes opt in; their shared workspace animates only its body.
class Gr8DestinationMotion extends InheritedWidget {
  const Gr8DestinationMotion({required super.child, super.key});

  static bool active(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Gr8DestinationMotion>() !=
      null;

  static Widget wrapBody(BuildContext context, Widget child) =>
      active(context)
      ? Gr8SectionEntrance(contentOnly: true, child: child)
      : child;

  @override
  bool updateShouldNotify(Gr8DestinationMotion oldWidget) => false;
}

/// Enter a new section without holding the previous section or its data.
class Gr8SectionEntrance extends StatefulWidget {
  const Gr8SectionEntrance({
    required this.child,
    this.animate = true,
    this.contentOnly = false,
    super.key,
  });

  final Widget child;
  final bool animate;
  final bool contentOnly;

  @override
  State<Gr8SectionEntrance> createState() => _Gr8SectionEntranceState();
}

class _Gr8SectionEntranceState extends State<Gr8SectionEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, value: 1);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = Gr8Motion.desktop(context)
        ? Gr8Motion.desktopDuration
        : Gr8Motion.tabDuration;
    _sync(restart: !_initialized);
    _initialized = true;
  }

  @override
  void didUpdateWidget(covariant Gr8SectionEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate) {
      _sync(restart: widget.animate);
    }
  }

  void _sync({required bool restart}) {
    if (!widget.animate || Gr8Motion.reduced(context)) {
      _controller.value = 1;
    } else if (restart) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.animate || Gr8Motion.reduced(context)) return widget.child;
    return widget.contentOnly
        ? Gr8Motion.contentEntrance(context, _controller, widget.child)
        : Gr8Motion.entrance(context, _controller, widget.child);
  }
}
