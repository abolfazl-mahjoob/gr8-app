import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/components/gr8_icon.dart';
import '../../design_system/layouts/gr8_workspace.dart';

/// One composition-root capability snapshot shared by routing and navigation.
/// Presence of an approved source enables a feature, not any content access.
final class LearnerFeatures {
  const LearnerFeatures({
    required this.discovery,
    required this.library,
    this.video = false,
    this.offline = false,
    this.activity = false,
  });
  final bool discovery;
  final bool library;
  final bool video;
  final bool offline;
  final bool activity;
}

List<Gr8Destination> learnerDestinations(
  BuildContext context,
  String selected,
) {
  final features = context.read<LearnerFeatures>();

  Gr8Destination entry(
    String route,
    String label,
    Gr8Glyph glyph, {
    bool enabled = true,
    bool bottom = false,
    bool sidebar = true,
  }) => Gr8Destination(
    label: label,
    glyph: glyph,
    selected: selected == route,
    showInBottomNavigation: bottom,
    showInSidebar: sidebar,
    onTap: enabled ? () => context.go(route) : null,
  );

  // Retain the independent authenticated-account/library entry when the
  // approved discovery adapter has not been installed.
  if (!features.discovery) {
    return [
      if (features.library)
        entry('/library', 'کتابخانه', Gr8Glyph.library, bottom: true),
      if (features.offline) entry('/downloads', 'دانلودها', Gr8Glyph.download),
      if (features.activity) entry('/activity', 'فعالیت‌ها', Gr8Glyph.mail),
      entry('/account', 'من', Gr8Glyph.user, bottom: true),
    ];
  }

  // The reference's five compact slots and desktop order stay fixed even
  // while a server contract is unpublished. Unavailable slots cannot route.
  return [
    entry('/home', 'خانه', Gr8Glyph.house, bottom: true),
    entry(
      '/library',
      'دوره‌ها',
      Gr8Glyph.bookOpen,
      enabled: features.library,
      bottom: true,
    ),
    entry(
      '/notes',
      'یادداشت‌ها',
      Gr8Glyph.bookOpen,
      enabled: false,
      bottom: true,
    ),
    entry(
      '/activity?section=challenges',
      'چالش‌ها',
      Gr8Glyph.star,
      enabled: features.activity,
      bottom: true,
    ),
    entry('/account', 'من', Gr8Glyph.user, bottom: true),
    entry('/paths', 'مسیرها و سطح‌ها', Gr8Glyph.compass),
    entry(
      '/activity?section=notifications',
      'اطلاعیه‌ها',
      Gr8Glyph.bell,
      enabled: features.activity,
    ),
    entry('/activity', 'دستاوردها', Gr8Glyph.star, enabled: features.activity),
    entry(
      '/activity?section=reminders',
      'یادآوری یادگیری',
      Gr8Glyph.bell,
      enabled: features.activity,
    ),
    entry(
      '/activity?section=shop',
      'فروشگاه پاداش',
      Gr8Glyph.gem,
      enabled: features.activity,
    ),
    entry(
      '/activity?section=league',
      'لیگ هفتگی',
      Gr8Glyph.trophy,
      enabled: features.activity,
    ),
    entry(
      '/activity?section=friends',
      'چالش دوستانه',
      Gr8Glyph.users,
      enabled: features.activity,
    ),
    entry('/settings', 'تنظیمات', Gr8Glyph.settings2),
    // Native downloads are visible on desktop without changing compact tabs.
    if (features.offline)
      entry('/downloads', 'دانلودها', Gr8Glyph.download),
    // Other native extensions remain available in the drawer.
    entry('/search', 'کشف دوره‌ها', Gr8Glyph.search, sidebar: false),
    entry('/recommendations', 'پیشنهادها', Gr8Glyph.compass, sidebar: false),
    if (features.activity)
      entry(
        '/activity?section=messages',
        'پیام‌ها',
        Gr8Glyph.messageSquare,
        sidebar: false,
      ),
  ];
}
