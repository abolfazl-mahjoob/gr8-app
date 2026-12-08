import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/theme/brand_theme_control.dart';
import '../domain/learner_preferences.dart';

String preferenceLabel(LearnerPreference value) => switch (value) {
  LearnerPreference.learning => 'خبرهای آموزشی',
  LearnerPreference.reminders => 'یادآوری کلاس و درس',
  LearnerPreference.messages => 'اعلان پیام‌ها',
  LearnerPreference.push => 'اعلان روی دستگاه',
};

class SettingsPanel extends StatelessWidget {
  const SettingsPanel({
    this.preferences,
    this.onPreference,
    this.remoteLoading = false,
    this.remoteError = false,
    this.onRetry,
    super.key,
  });

  final LearnerPreferences? preferences;
  final void Function(LearnerPreference, bool)? onPreference;
  final bool remoteLoading;
  final bool remoteError;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final control = BrandThemeControl.maybeOf(context);
    final theme = Theme.of(context);
    final remote = preferences;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('ظاهر و زبان', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('پوسته برنامه'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (mode, label) in [
                      (ThemeMode.system, 'سیستم'),
                      (ThemeMode.light, 'روشن'),
                      (ThemeMode.dark, 'تاریک'),
                    ])
                      ChoiceChip(
                        key: ValueKey(mode),
                        label: Text(label),
                        selected: control?.mode == mode,
                        onSelected: control?.onSelect == null
                            ? null
                            : (_) => control!.onSelect!(mode),
                      ),
                  ],
                ),
                if (control?.saved == false) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'ذخیره پوسته روی دستگاه هنوز تأیید نشده است.',
                  ),
                ],
                const Divider(),
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Gr8Icon(Gr8Glyph.bookOpen),
                  title: Text('زبان برنامه'),
                  subtitle: Text('فارسی · زبان‌های دیگر هنوز فعال نیستند'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text('اعلان‌ها و ترجیحات حساب', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        if (remoteLoading)
          const LinearProgressIndicator()
        else if (remote != null && remote.values.isNotEmpty)
          Card(
            child: Column(
              children: [
                for (final preference in LearnerPreference.values)
                  if (remote.values.containsKey(preference))
                    SwitchListTile(
                      key: ValueKey(preference),
                      title: Text(preferenceLabel(preference)),
                      value: remote.values[preference]!,
                      onChanged: onPreference == null
                          ? null
                          : (value) => onPreference!(preference, value),
                    ),
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'اعلان‌های امنیتی قابل غیرفعال‌کردن نیستند. '
                    'مجوز دستگاه جداگانه مدیریت می‌شود.',
                  ),
                ),
              ],
            ),
          )
        else
          Card(
            child: ListTile(
              title: Text(
                remoteError
                    ? 'ارتباط با تنظیمات حساب برقرار نیست'
                    : 'ترجیحات حساب هنوز در دسترس نیستند',
              ),
              trailing: onRetry == null
                  ? null
                  : IconButton(
                      tooltip: 'تلاش دوباره',
                      onPressed: onRetry,
                      icon: const Gr8Icon(Gr8Glyph.refreshCw),
                    ),
            ),
          ),
        const SizedBox(height: 20),
        Text('حریم خصوصی و امنیت', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Gr8Icon(Gr8Glyph.monitorSmartphone),
                title: const Text('مدیریت دستگاه‌ها و نشست‌ها'),
                trailing: const Gr8Icon(Gr8Glyph.chevronLeft),
                onTap: () => context.go('/devices'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Gr8Icon(Gr8Glyph.shieldCheck),
                title: const Text('حساب و خروج امن'),
                trailing: const Gr8Icon(Gr8Glyph.chevronLeft),
                onTap: () => context.go('/account'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
