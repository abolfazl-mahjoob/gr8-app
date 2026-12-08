import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/learner_destinations.dart';
import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/layouts/gr8_workspace.dart';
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
  Widget build(BuildContext context) => Gr8Workspace(
    title: 'فضای یادگیری',
    destinations: learnerDestinations(context, '/account'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const _AccountHero(),
        const SizedBox(height: BrandMetrics.spaceMedium),
        _AccountAction(
          key: const Key('identity-devices'),
          icon: Gr8Glyph.monitorSmartphone,
          label: 'مدیریت دستگاه‌ها',
          onPressed: () => context.go('/devices'),
        ),
        const SizedBox(height: BrandMetrics.spaceSmall),
        _AccountAction(
          icon: Gr8Glyph.settings2,
          label: 'تنظیمات',
          onPressed: () => context.go('/settings'),
        ),
        if (context.read<LearnerFeatures>().activity) ...[
          const SizedBox(height: BrandMetrics.spaceSmall),
          _AccountAction(
            icon: Gr8Glyph.mail,
            label: 'دستاوردها، پیام‌ها و اعلان‌ها',
            onPressed: () => context.go('/activity'),
          ),
        ],
        const SizedBox(height: BrandMetrics.spaceSmall),
        _AccountAction(
          key: const Key('identity-logout'),
          icon: Gr8Glyph.logOut,
          label: 'خروج',
          onPressed: () =>
              context.read<IdentityBloc>().add(const LogoutRequested()),
        ),
        const SizedBox(height: BrandMetrics.spaceSmall),
        _AccountAction(
          icon: Gr8Glyph.lock,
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
  const _AccountHero();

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
              child: Gr8Icon(Gr8Glyph.user, size: 36, color: colors.primary),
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

  final Gr8Glyph icon;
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
              Expanded(child: Text(label, style: theme.textTheme.labelLarge)),
              Gr8Icon(
                Gr8Glyph.chevronLeft,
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

  final Gr8Glyph icon;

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
        child: Center(child: Gr8Icon(icon, color: colors.primary)),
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
      return Gr8Workspace(
        title: 'فضای یادگیری',
        destinations: learnerDestinations(context, '/account'),
        leading: Gr8IconAction(
          glyph: Gr8Glyph.arrowRight,
          tooltip: 'بازگشت',
          onPressed: () => context.go('/account'),
        ),
        actions: [
          Gr8IconAction(
            glyph: Gr8Glyph.refreshCw,
            tooltip: 'به‌روزرسانی نشست‌ها',
            onPressed: state.busy
                ? null
                : () => context.read<IdentityBloc>().add(
                    const DevicesRequested(),
                  ),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'دستگاه‌ها و نشست‌ها',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: BrandMetrics.spaceMedium),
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
                        icon: Gr8Glyph.monitorSmartphone,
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
                              icon: const Gr8Icon(Gr8Glyph.ellipsis),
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
