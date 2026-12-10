import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gr8_app/app/router/gr8_route.dart';
import 'package:gr8_app/design_system/layouts/gr8_workspace.dart';
import 'package:gr8_app/design_system/motion/gr8_motion.dart';
import 'package:gr8_app/design_system/theme/app_theme.dart';
import 'package:gr8_app/features/gamification/presentation/game_components.dart';
import 'package:gr8_app/features/library/domain/library.dart';
import 'package:gr8_app/features/library/presentation/course_cover.dart';

Widget _host(Widget child, {bool reduced = false}) => MaterialApp(
  theme: buildAppTheme().copyWith(platform: TargetPlatform.android),
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: child),
      ),
    ),
  ),
);

void main() {
  testWidgets('entrance uses mobile scale and honors reduced motion', (
    tester,
  ) async {
    const child = SizedBox(key: Key('target'), width: 80, height: 80);
    await tester.pumpWidget(_host(const Gr8SectionEntrance(child: child)));
    final scale = find.descendant(
      of: find.byType(Gr8SectionEntrance),
      matching: find.byType(ScaleTransition),
    );
    expect(scale, findsOneWidget);
    expect(tester.widget<ScaleTransition>(scale).scale.value, .98);
    await tester.pumpAndSettle();
    expect(tester.widget<ScaleTransition>(scale).scale.value, 1);
    await tester.pumpWidget(
      _host(const Gr8SectionEntrance(child: child), reduced: true),
    );
    expect(scale, findsNothing);
    expect(find.byKey(const Key('target')), findsOneWidget);
  });

  testWidgets('desktop fade moves only eight logical pixels', (tester) async {
    const child = SizedBox(key: Key('target'), width: 80, height: 80);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme().copyWith(platform: TargetPlatform.windows),
        home: const Scaffold(body: Gr8SectionEntrance(child: child)),
      ),
    );
    final target = find.byKey(const Key('target'));
    final start = tester.getTopLeft(target);
    await tester.pumpAndSettle();
    final finish = tester.getTopLeft(target);
    expect(start.dy - finish.dy, closeTo(8, .01));
    expect(start.dx, finish.dx);
  });

  testWidgets('card press scales without changing the tap action', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        Center(
          child: GameCard(onTap: () => taps++, child: const Text('course')),
        ),
      ),
    );
    final card = find.byType(GameCard);
    final scale = find.descendant(
      of: card,
      matching: find.byType(AnimatedScale),
    );
    final gesture = await tester.startGesture(tester.getCenter(card));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.widget<AnimatedScale>(scale).scale, .97);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(scale).scale, 1);
    expect(taps, 1);
  });

  testWidgets('destination replaces shell without a full-page transition', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        gr8Route(
          path: '/home',
          builder: (_, _) => const Gr8Workspace(
            title: 'Home',
            child: Text('home'),
          ),
        ),
        gr8Route(
          path: '/library',
          builder: (_, _) => const Gr8Workspace(
            title: 'Library',
            child: Text('library'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: buildAppTheme().copyWith(platform: TargetPlatform.windows),
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();
    final header = tester.getTopLeft(find.byType(AppBar));
    router.go('/library');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    final target = find.text('library');
    expect(target, findsOneWidget);
    expect(
      ModalRoute.of(tester.element(target))!.transitionDuration,
      Duration.zero,
    );
    expect(tester.getTopLeft(find.byType(AppBar)), header);
    final entrance = find.byType(Gr8SectionEntrance);
    expect(tester.widget<Gr8SectionEntrance>(entrance).contentOnly, isTrue);
    final moving = tester.getTopLeft(target);
    await tester.pumpAndSettle();
    expect(moving.dy, greaterThan(tester.getTopLeft(target).dy));
    expect(tester.getTopLeft(find.byType(AppBar)), header);
    expect(tester.takeException(), isNull);
  });

  testWidgets('routes use native Cupertino and keep media immediate', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        gr8Route(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
        gr8Route(
          path: '/library-course',
          builder: (_, _) => const Scaffold(body: Text('detail')),
        ),
        gr8Route(
          path: '/player',
          builder: (_, _) => const Scaffold(body: Text('player')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: buildAppTheme().copyWith(platform: TargetPlatform.iOS),
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();
    router.push<void>('/library-course');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final detail = find.text('detail');
    expect(detail, findsOneWidget);
    final detailRoute = ModalRoute.of(tester.element(detail))!;
    expect(detailRoute.animation!.value, inExclusiveRange(0, 1));
    final moving = tester.getTopLeft(detail);
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoPageTransition), findsWidgets);
    expect((moving.dx - tester.getTopLeft(detail).dx).abs(), greaterThan(1));
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    router.push<void>('/player');
    await tester.pumpAndSettle();
    final route = ModalRoute.of(tester.element(find.text('player')))!;
    expect(route.transitionDuration, Duration.zero);
  });

  testWidgets('matching versioned cover tag is absent with reduced motion', (
    tester,
  ) async {
    const ref = (courseId: 'course', versionId: 'version');
    const course = LibraryCourse(
      ref: ref,
      title: 'course',
      subtitle: '',
      access: LibraryAccess.denied,
      coverKind: CourseCoverKind.design,
    );
    final preview = courseCoverPreview(course);
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 180,
          child: CourseCover.preview(preview: preview, height: 160),
        ),
      ),
    );
    final hero = find.byType(Hero);
    expect(tester.widget<Hero>(hero).tag, ('gr8-course-cover', ref));
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 180,
          child: CourseCover(course: course, height: 160, animateCover: true),
        ),
        reduced: true,
      ),
    );
    expect(hero, findsNothing);
    expect(tester.takeException(), isNull);
  });
}
