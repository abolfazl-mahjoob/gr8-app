import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:gr8_app/app/app.dart';
import 'package:gr8_app/app/bootstrap/dependencies.dart';
import 'package:gr8_app/features/auth/data/identity_repository.dart';

import '../features/auth/support/test_identity.dart';

void main() {
  testWidgets('application fails closed without an explicit API origin', (
    tester,
  ) async {
    configureDependencies();
    addTearDown(GetIt.instance.reset);
    await tester.pumpWidget(const Gr8App());
    await tester.pumpAndSettle();
    expect(find.text('GR8 — API not configured'), findsOneWidget);
    services<GoRouter>().go('/devices');
    await tester.pumpAndSettle();
    expect(find.text('GR8 — API not configured'), findsOneWidget);
  });

  testWidgets('OTP flow, guarded devices route and logout', (tester) async {
    final gateway = TestGateway(DateTime.utc(2026, 12, 7));
    final vault = TestVault();
    configureDependencies(
      identity: IdentityRepository(
        gateway: gateway,
        vault: vault,
        now: () => gateway.now,
      ),
    );
    addTearDown(GetIt.instance.reset);
    await tester.pumpWidget(const Gr8App());
    await tester.pumpAndSettle();
    services<GoRouter>().go('/devices');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('identity-address')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('identity-address')),
      'learner@example.invalid',
    );
    await tester.ensureVisible(find.byKey(const Key('identity-request')));
    await tester.tap(find.byKey(const Key('identity-request')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('identity-code')), '123456');
    await tester.ensureVisible(find.byKey(const Key('identity-verify')));
    await tester.tap(find.byKey(const Key('identity-verify')));
    await tester.pumpAndSettle();
    expect(find.text('GR8 account'), findsOneWidget);
    expect(vault.token, isNotNull);
    await tester.tap(find.byKey(const Key('identity-devices')));
    await tester.pumpAndSettle();
    expect(find.text('Devices and sessions'), findsOneWidget);
    services<GoRouter>().go('/account');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('identity-logout')));
    await tester.tap(find.byKey(const Key('identity-logout')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('identity-address')), findsOneWidget);
    expect(vault.token, isNull);
  });
}
