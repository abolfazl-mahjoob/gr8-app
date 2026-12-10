import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/motion/gr8_motion.dart';

/// Keep the route/authorization graph unchanged; only page presentation
/// is selected here. Media and identity boundaries never use custom motion.
GoRoute gr8Route({
  required String path,
  required Widget Function(BuildContext, GoRouterState) builder,
}) => GoRoute(
  path: path,
  pageBuilder: (context, state) {
    final child = builder(context, state);
    final name = state.uri.path;
    if (Gr8Motion.reduced(context) ||
        const {
          '/login',
          '/player',
          '/offline-player',
          '/library-lesson',
          '/library-study',
        }.contains(path)) {
      return NoTransitionPage<void>(
        key: state.pageKey,
        name: name,
        child: child,
      );
    }
    if (const {
      '/home',
      '/library',
      '/paths',
      '/activity',
      '/account',
      '/settings',
      '/downloads',
      '/search',
      '/recommendations',
    }.contains(path)) {
      final duration = Gr8Motion.desktop(context)
          ? Gr8Motion.desktopDuration
          : Gr8Motion.tabDuration;
      return CustomTransitionPage<void>(
        key: state.pageKey,
        name: name,
        transitionDuration: duration,
        reverseTransitionDuration: duration,
        transitionsBuilder: (context, animation, secondary, child) =>
            Gr8Motion.entrance(context, animation, child),
        child: child,
      );
    }
    return MaterialPage<void>(
      key: state.pageKey,
      name: name,
      allowSnapshotting: false,
      child: child,
    );
  },
);
