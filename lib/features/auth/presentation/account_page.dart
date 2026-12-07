import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/tokens/brand_metrics.dart';
import '../domain/identity.dart';
import 'identity_bloc.dart';
import 'identity_layout.dart';
import 'identity_page.dart';

Future<bool> _confirm(BuildContext context, String message) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    ) ??
    false;

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('GR8 account')),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(BrandMetrics.spaceLarge),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(BrandMetrics.spaceLarge),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          color: Theme.of(context).colorScheme.primary,
                          size: 40,
                        ),
                        const SizedBox(height: BrandMetrics.spaceMedium),
                        Text(
                          'You are signed in.',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const Text(
                          'Manage access to your GR8 account from here.',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: BrandMetrics.spaceLarge),
                FilledButton(
                  key: const Key('identity-devices'),
                  onPressed: () => context.go('/devices'),
                  child: const Text('Manage devices'),
                ),
                TextButton(
                  key: const Key('identity-logout'),
                  onPressed: () =>
                      context.read<IdentityBloc>().add(const LogoutRequested()),
                  child: const Text('Sign out'),
                ),
                TextButton(
                  onPressed: () async {
                    if (await _confirm(context, 'Sign out of all devices?') &&
                        context.mounted) {
                      context.read<IdentityBloc>().add(
                        const LogoutRequested(all: true),
                      );
                    }
                  },
                  child: const Text('Sign out of all devices'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class DevicesPage extends StatefulWidget {
  const DevicesPage({super.key});

  @override
  State<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends State<DevicesPage> {
  @override
  void initState() {
    super.initState();
    context.read<IdentityBloc>().add(const DevicesRequested());
  }

  Future<void> _revoke(DeviceSession session, RevocationMode mode) async {
    final wholeDevice = mode == RevocationMode.device;
    if (await _confirm(
          context,
          wholeDevice
              ? 'Revoke all sessions on this device?'
              : 'Revoke this session?',
        ) &&
        mounted) {
      context.read<IdentityBloc>().add(
        DeviceRevoked(mode, wholeDevice ? session.deviceId : session.sessionId),
      );
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<IdentityBloc, IdentityState>(
        builder: (context, state) {
          final devices = state.devices;
          return Scaffold(
            appBar: AppBar(
              title: const Text('Devices and sessions'),
              leading: BackButton(onPressed: () => context.go('/account')),
              actions: [
                IconButton(
                  tooltip: 'Refresh sessions',
                  onPressed: state.busy
                      ? null
                      : () => context.read<IdentityBloc>().add(
                          const DevicesRequested(),
                        ),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(BrandMetrics.spaceLarge),
                children: [
                  if (state.busy) const LinearProgressIndicator(),
                  if (state.error case final error?)
                    IdentityNotice(
                      message: identityErrorMessage(error),
                      isError: true,
                    ),
                  if (devices != null) ...[
                    if (devices.truncated)
                      const Text('Some sessions are not shown.'),
                    if (devices.sessions.isEmpty)
                      const IdentityNotice(message: 'No sessions returned.'),
                    for (final session in devices.sessions)
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.devices_outlined),
                          title: Text(
                            session.label.isEmpty ? 'Device' : session.label,
                          ),
                          subtitle: Text(
                            session.current ? 'Current session' : 'Other session',
                          ),
                          trailing: session.current || state.busy
                              ? null
                              : PopupMenuButton<RevocationMode>(
                                  tooltip: 'Revoke access',
                                  onSelected: (mode) => _revoke(session, mode),
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: RevocationMode.session,
                                      child: Text('Revoke session'),
                                    ),
                                    PopupMenuItem(
                                      value: RevocationMode.device,
                                      child: Text('Revoke device'),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          );
        },
      );
}
