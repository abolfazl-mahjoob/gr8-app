import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/app/router/app_router.dart';
import 'package:gr8_app/features/auth/data/identity_repository.dart';
import 'package:gr8_app/features/auth/presentation/identity_bloc.dart';

import '../features/auth/support/test_identity.dart';

void main() {
  test('router refreshes admission changes, not device UI state', () async {
    final gateway = TestGateway(DateTime.now());
    final vault = TestVault()..token = List.filled(43, 'a').join();
    final bloc = IdentityBloc(
      IdentityRepository(gateway: gateway, vault: vault),
    );
    addTearDown(bloc.close);
    final refresh = IdentityRouteRefresh(bloc);
    addTearDown(refresh.dispose);
    var notifications = 0;
    refresh.addListener(() => notifications++);
    final signedIn = bloc.stream.firstWhere(
      (state) => state.stage == IdentityStage.signedIn,
    );
    bloc.add(const IdentityStarted());
    await signedIn;
    await Future<void>.delayed(Duration.zero);
    expect(notifications, 1);
    final devices = bloc.stream.firstWhere((state) => state.devices != null);
    bloc.add(const DevicesRequested());
    await devices;
    await Future<void>.delayed(Duration.zero);
    expect(notifications, 1);
    final signedOut = bloc.stream.firstWhere(
      (state) => state.stage == IdentityStage.signedOut,
    );
    bloc.add(const LogoutRequested());
    await signedOut;
    await Future<void>.delayed(Duration.zero);
    expect(notifications, 3);
  });
}
