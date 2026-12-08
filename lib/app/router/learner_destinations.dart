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
  return [
    for (final entry in [
      if (features.discovery) ...[
        ('/home', 'خانه', Gr8Glyph.house),
        ('/search', 'جست‌وجو', Gr8Glyph.search),
      ],
      if (features.library) ('/library', 'کتابخانه', Gr8Glyph.library),
      if (features.discovery) ...[
        ('/paths', 'مسیرها', Gr8Glyph.compass),
        ('/recommendations', 'پیشنهادها', Gr8Glyph.bookOpen),
      ],
      if (features.offline) ('/downloads', 'دانلودها', Gr8Glyph.download),
      if (features.activity) ('/activity', 'فعالیت‌ها', Gr8Glyph.mail),
      ('/account', 'من', Gr8Glyph.user),
    ])
      Gr8Destination(
        label: entry.$2,
        glyph: entry.$3,
        selected: selected == entry.$1,
        showInBottomNavigation:
            entry.$1 != '/downloads' &&
            entry.$1 != '/activity' &&
            (entry.$1 != '/recommendations' || !features.library),
        onTap: () => context.go(entry.$1),
      ),
  ];
}
