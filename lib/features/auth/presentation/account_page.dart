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
        title: const Text('تأیید'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ادامه'),
          ),
        ],
      ),
    ) ??
    false;

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('حساب کاربری GR8')),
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
                          'با موفقیت وارد شدید.',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const Text(
                          'Manage access to your حساب کاربری GR8 from here.',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: BrandMetrics.spaceLarge),
                FilledButton(
                  key: const Key('identity-devices'),
                  onPressed: () => context.go('/devices'),
                  child: const Text('مدیریت دستگاه‌ها'),
                ),
                TextButton(
                  key: const Key('identity-logout'),
                  onPressed: () =>
                      context.read<IdentityBloc>().add(const LogoutRequested()),
                  child: const Text('خروج'),
                ),
                TextButton(
                  onPressed: () async {
                    if (await _confirm(context, 'از همه دستگاه‌ها خارج شوید؟') &&
                        context.mounted) {
                      context.read<IdentityBloc>().add(
                        const LogoutRequested(all: true),
                      );
                    }
                  },
                  child: const Text('خروج از همه دستگاه‌ها'),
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
              ? 'همه نشست‌های این دستگاه پایان یابد؟'
              : 'این نشست پایان یابد؟',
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
              title: const Text('دستگاه‌ها و نشست‌ها'),
              leading: BackButton(onPressed: () => context.go('/account')),
              actions: [
                IconButton(
                  tooltip: 'به‌روزرسانی نشست‌ها',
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
                      const Text('فهرست محدود است؛ برخی نشست‌ها نمایش داده نشده‌اند.'),
                    if (devices.sessions.isEmpty)
                      const IdentityNotice(message: 'نشست فعالی یافت نشد.'),
                    for (final session in devices.sessions)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: BrandMetrics.spaceSmall,
                        ),
                        child: Card(
                        child: ListTile(
                          leading: const Icon(Icons.devices_outlined),
                          title: Text(
                            session.label.isEmpty ? 'دستگاه بدون نام' : session.label,
                          ),
                          subtitle: Text(
                            '${session.current ? 'نشست فعلی' : 'نشست دیگر'}\n'
                            'اعتبار تا ${MaterialLocalizations.of(context).formatMediumDate(session.expiresAt.toLocal())}',
                          ),
                          trailing: session.current || state.busy
                              ? null
                              : PopupMenuButton<RevocationMode>(
                                  tooltip: 'پایان دسترسی',
                                  onSelected: (mode) => _revoke(session, mode),
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: RevocationMode.session,
                                      child: Text('پایان نشست'),
                                    ),
                                    PopupMenuItem(
                                      value: RevocationMode.device,
                                      child: Text('خروج از دستگاه'),
                                    ),
                                  ],
                                ),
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
