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
  Widget build(BuildContext context) => IdentityWorkspace(
    title: 'حساب کاربری GR8',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _AccountHero(),
        const SizedBox(height: BrandMetrics.spaceMedium),
        _AccountAction(
          key: const Key('identity-devices'),
          icon: Icons.devices_outlined,
          label: 'مدیریت دستگاه‌ها',
          onPressed: () => context.go('/devices'),
        ),
        const SizedBox(height: BrandMetrics.spaceSmall),
        _AccountAction(
          key: const Key('identity-logout'),
          icon: Icons.logout,
          label: 'خروج',
          onPressed: () =>
              context.read<IdentityBloc>().add(const LogoutRequested()),
        ),
        const SizedBox(height: BrandMetrics.spaceSmall),
        _AccountAction(
          icon: Icons.lock_outline,
          label: 'خروج از همه دستگاه‌ها',
          onPressed: () async {
            if (await _confirm(context, 'از همه دستگاه‌ها خارج شوید؟') &&
                context.mounted) {
              context.read<IdentityBloc>().add(
                const LogoutRequested(all: true),
              );
            }
          },
        ),
      ],
    ),
  );
}

class _AccountHero extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 25),
        child: Column(
          children: [
            CircleAvatar(
              radius: 37.5,
              backgroundColor: colors.surface,
              foregroundColor: colors.primary,
              child: const Icon(Icons.person_outline, size: 36),
            ),
            const SizedBox(height: BrandMetrics.spaceSmall),
            Text(
              'فضای شخصی من',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: BrandMetrics.spaceSmall),
            Text(
              'حساب فعال · GR8 Academy',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onPrimaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountAction extends StatelessWidget {
  const _AccountAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Row(
            children: [
              _AccountGlyph(icon: icon),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelLarge,
                ),
              ),
              Icon(
                Icons.chevron_left,
                color: colors.onSurfaceVariant,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountGlyph extends StatelessWidget {
  const _AccountGlyph({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(BrandMetrics.radiusMedium),
      ),
      child: SizedBox.square(
        dimension: 39,
        child: Icon(icon, size: 20, color: colors.primary),
      ),
    );
  }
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
  Widget build(
    BuildContext context,
  ) => BlocBuilder<IdentityBloc, IdentityState>(
    builder: (context, state) {
      final devices = state.devices;
      return IdentityWorkspace(
        title: 'دستگاه‌ها و نشست‌ها',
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
              if (state.busy) const LinearProgressIndicator(),
              if (state.error case final error?)
                IdentityNotice(
                  message: identityErrorMessage(error),
                  isError: true,
                ),
              if (devices != null) ...[
                if (devices.truncated)
                  const Text(
                    'فهرست محدود است؛ برخی نشست‌ها نمایش داده نشده‌اند.',
                  ),
                if (devices.sessions.isEmpty)
                  const IdentityNotice(message: 'نشست فعالی یافت نشد.'),
                for (final session in devices.sessions)
                  Padding(
                    padding: const EdgeInsets.only(
                      bottom: BrandMetrics.spaceSmall,
                    ),
                    child: Card(
                      child: ListTile(
                        leading: const _AccountGlyph(
                          icon: Icons.devices_outlined,
                        ),
                        title: Text(
                          session.label.isEmpty
                              ? 'دستگاه بدون نام'
                              : session.label,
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
      );
    },
  );
}
