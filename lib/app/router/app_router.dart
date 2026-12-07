import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/account_page.dart';
import '../../features/auth/presentation/identity_bloc.dart';
import '../../features/auth/presentation/identity_page.dart';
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

GoRouter createRouter(IdentityBloc bloc, IdentityRouteRefresh refresh) =>
    GoRouter(
      refreshListenable: refresh,
      redirect: (context, state) {
        final path = state.uri.path;
        if (bloc.state.stage == IdentityStage.signedIn) {
          return path == '/account' || path == '/devices' ? null : '/account';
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
        GoRoute(path: '/account', builder: (_, _) => const AccountPage()),
        GoRoute(path: '/devices', builder: (_, _) => const DevicesPage()),
      ],
    );
