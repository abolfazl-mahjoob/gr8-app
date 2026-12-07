import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/components/gr8_icon.dart';
import '../../design_system/layouts/gr8_workspace.dart';

/// Only implemented routes appear in the shared learner shell.
List<Gr8Destination> learnerDestinations(
  BuildContext context,
  String selected, {
  bool discoveryEnabled = true,
}) => [
  for (final entry in [
    if (discoveryEnabled) ...[
      ('/home', 'خانه', Gr8Glyph.house),
      ('/search', 'جست‌وجو', Gr8Glyph.search),
      ('/paths', 'مسیرها', Gr8Glyph.compass),
      ('/recommendations', 'پیشنهادها', Gr8Glyph.bookOpen),
    ],
    ('/account', 'من', Gr8Glyph.user),
  ])
    Gr8Destination(
      label: entry.$2,
      glyph: entry.$3,
      selected: selected == entry.$1,
      onTap: () => context.go(entry.$1),
    ),
];
