import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/account_page.dart';
import '../../features/auth/presentation/identity_bloc.dart';
import '../../features/auth/presentation/identity_page.dart';
import '../../features/discovery/domain/discovery.dart';
import '../../features/discovery/presentation/discovery_page.dart';
import 'foundation_page.dart';

final class IdentityRouteRefresh extends ChangeNotifier {
  IdentityRouteRefresh(IdentityBloc bloc) {
    _subscription = bloc.stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<IdentityState> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}

GoRouter createRouter(
  IdentityBloc bloc,
  IdentityRouteRefresh refresh,
  DiscoverySource discovery,
) {
  final discoveryEnabled = discovery is! UnavailableDiscoverySource;
  return GoRouter(
    refreshListenable: refresh,
    redirect: (context, state) {
      final path = state.uri.path;
      if (bloc.state.stage == IdentityStage.signedIn) {
        if (!discoveryEnabled) {
          return path == '/account' || path == '/devices' ? null : '/account';
        }
        if (path == '/course-preview' || path == '/related') {
          final entry = state.extra;
          return entry is DiscoveryEntry &&
                  entry.kind == DiscoveryKind.course &&
                  entry.reference != null
              ? null
              : '/search';
        }
        return const {
              '/home',
              '/search',
              '/paths',
              '/recommendations',
              '/account',
              '/devices',
            }.contains(path)
            ? null
            : '/home';
      }
      return path == '/login' ? null : '/login';
    },
    routes: [
      GoRoute(path: '/', redirect: (_, _) => '/login'),
      GoRoute(path: '/identity', redirect: (_, _) => '/login'),
      GoRoute(
        path: '/login',
        builder: (context, state) =>
            bloc.state.stage == IdentityStage.unconfigured
            ? const FoundationPage()
            : const IdentityPage(),
      ),
      for (final entry in const [
        ('/home', DiscoveryMode.browse),
        ('/search', DiscoveryMode.search),
        ('/paths', DiscoveryMode.paths),
        ('/recommendations', DiscoveryMode.recommendations),
      ])
        GoRoute(
          path: entry.$1,
          builder: (_, state) => DiscoveryPage(
            key: ValueKey(state.uri.path),
            source: discovery,
            mode: entry.$2,
          ),
        ),
      GoRoute(
        path: '/course-preview',
        builder: (_, state) => DiscoveryCoursePage(
          source: discovery,
          selected: state.extra as DiscoveryEntry,
        ),
      ),
      GoRoute(
        path: '/related',
        builder: (_, state) => DiscoveryPage(
          source: discovery,
          mode: DiscoveryMode.related,
          anchor: state.extra as DiscoveryEntry,
        ),
      ),
      GoRoute(
        path: '/account',
        builder: (_, _) => AccountPage(discoveryEnabled: discoveryEnabled),
      ),
      GoRoute(
        path: '/devices',
        builder: (_, _) => DevicesPage(discoveryEnabled: discoveryEnabled),
      ),
    ],
  );
}
