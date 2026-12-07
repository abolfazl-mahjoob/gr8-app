import 'package:go_router/go_router.dart';

import 'foundation_page.dart';

GoRouter createRouter() => GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const FoundationPage()),
  ],
);
