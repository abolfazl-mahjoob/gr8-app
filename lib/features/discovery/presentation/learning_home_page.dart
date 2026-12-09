import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/learner_destinations.dart';
import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/layouts/gr8_workspace.dart';
import '../../../design_system/tokens/brand_assets.dart';
import '../../../design_system/tokens/brand_colors.dart';
import '../../auth/domain/identity.dart';
import '../../communication/domain/activity.dart';
import '../../communication/presentation/activity_bloc.dart';
import '../../gamification/domain/rewards.dart';
import '../../gamification/presentation/game_components.dart';
import '../../library/domain/library.dart';
import '../../library/domain/library_validation.dart';
import '../../library/presentation/course_cover.dart';
import '../../library/presentation/library_bloc.dart';

/// The learner home is a projection of the existing authorized sources, not
/// catalog search results or a new wire contract. No demo data enters here.
class LearningHomePage extends StatefulWidget {
  const LearningHomePage({
    this.library,
    this.activity,
    this.currentIdentity,
    this.identityChanges,
    super.key,
  });

  final LibrarySource? library;
  final ActivityAccess? activity;
  final SessionIdentity? Function()? currentIdentity;
  final Stream<void>? identityChanges;

  @override
  State<LearningHomePage> createState() => _LearningHomePageState();
}

class _LearningHomePageState extends State<LearningHomePage>
    with WidgetsBindingObserver {
  ActivityBloc? _activity;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final access = widget.activity;
    final identity = widget.currentIdentity;
    if (access != null && identity != null) {
      final bloc = ActivityBloc(
        access,
        identity,
        identityChanges: widget.identityChanges,
      );
      _activity = bloc;
      unawaited(bloc.start());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _activity?.block(ActivityProblem.unavailable);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final activity = _activity;
    if (activity != null) unawaited(activity.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final library = widget.library;
    final activity = _activity;
    final body = activity == null
        ? _LibraryHome(library: library)
        : BlocBuilder<ActivityBloc, ActivityState>(
            bloc: activity,
            builder: (context, state) => _LibraryHome(
              library: library,
              rewards: state.snapshot?.rewards,
            ),
          );
    return Gr8Workspace(
      title: 'فضای یادگیری',
      destinations: learnerDestinations(context, '/home'),
      actions: [
        Gr8IconAction(
          glyph: Gr8Glyph.compass,
          tooltip: 'کشف دوره‌ها',
          onPressed: () => context.go('/search'),
        ),
      ],
      trailingActions: [
        Gr8IconAction(
          glyph: Gr8Glyph.bell,
          tooltip: 'اطلاعیه‌ها',
          onPressed: activity == null
              ? null
              : () => context.go('/activity?section=notifications'),
        ),
      ],
      child: library == null
          ? body
          : BlocProvider(
              create: (_) =>
                  LibraryListBloc(library)..load(const LibraryQuery()),
              child: body,
            ),
    );
  }
}

class _LibraryHome extends StatelessWidget {
  const _LibraryHome({this.library, this.rewards});

  final LibrarySource? library;
  final RewardSummary? rewards;

  @override
  Widget build(BuildContext context) {
    final source = library;
    if (source == null) return _Dashboard(rewards: rewards);
    return BlocBuilder<LibraryListBloc, LibraryListState>(
      builder: (context, state) {
        final active = state.courses.where(
          (course) =>
              course.access == LibraryAccess.allowed &&
              course.progressPercent != 100,
        );
        final course = active.isEmpty ? null : active.first;
        if (state.stage != LibraryStage.ready || course == null) {
          return _Dashboard(rewards: rewards, libraryState: state);
        }
        // The resume lesson is always read again from the authorized detail;
        // selecting a card or progress value never grants content access.
        return BlocProvider(
          key: ValueKey(course.ref),
          create: (_) => LibraryLoadBloc<LibraryCourseDetail>(
            () async => LibraryValidation.courseDetail(
              course.ref,
              await source.readCourse(course.ref),
            ),
          )..load(),
          child:
              BlocBuilder<
                LibraryLoadBloc<LibraryCourseDetail>,
                LibraryLoadState<LibraryCourseDetail>
              >(
                builder: (context, detail) => _Dashboard(
                  rewards: rewards,
                  libraryState: state,
                  detail: detail.value,
                ),
              ),
        );
      },
    );
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard({this.rewards, this.libraryState, this.detail});

  final RewardSummary? rewards;
  final LibraryListState? libraryState;
  final LibraryCourseDetail? detail;

  @override
  Widget build(BuildContext context) {
    final features = context.read<LearnerFeatures>();
    final state = libraryState;
    final courses = state?.courses ?? const <LibraryCourse>[];
    final current = detail?.course.access == LibraryAccess.allowed
        ? detail
        : null;
    final next = current?.resume;
    final matches = current?.sections
        .expand((section) => section.lessons)
        .where((lesson) => lesson.ref == next);
    final lesson = matches == null || matches.isEmpty ? null : matches.first;
    final libraryReady = state?.stage == LibraryStage.ready;
    final completePage = libraryReady && state?.nextCursor == null;
    final allProgress = courses.every(
      (course) => course.progressPercent != null,
    );
    final count = completePage && allProgress
        ? courses
              .where(
                (course) =>
                    course.access == LibraryAccess.allowed &&
                    course.progressPercent != null &&
                    course.progressPercent! < 100,
              )
              .length
        : null;
    final average = completePage && allProgress && courses.isNotEmpty
        ? (courses.fold<int>(
                    0,
                    (total, course) => total + course.progressPercent!,
                  ) /
                  courses.length)
              .round()
        : null;
    void openLibrary() => context.go('/library');
    void resume() {
      if (next != null) {
        context.push<void>('/library-lesson', extra: next);
      } else if (current != null) {
        context.push<void>('/library-course', extra: current.course.ref);
      } else {
        openLibrary();
      }
    }

    return Column(
      key: const Key('home-reference-content'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: MediaQuery.sizeOf(context).width >= 640 ? 20 : 16,
      children: [
        RewardHud(
          rewards: rewards,
          onChallenges: features.activity
              ? () => context.go('/activity?section=challenges')
              : null,
          onShop: features.activity
              ? () => context.go('/activity?section=shop')
              : null,
        ),
        _Hero(
          goal: rewards?.dailyGoalMinutes,
          onContinue: features.library ? resume : null,
        ),
        MissionCard(
          rewards: rewards,
          onQuest: features.library
              ? (kind) {
                  if (kind == DailyQuestKind.note) {
                    context.go('/library');
                  } else {
                    resume();
                  }
                }
              : null,
        ),
        _Stats(count: count, average: average),
        _Heading(
          title: 'ادامه دوره',
          actionLabel: 'همه دوره‌ها',
          chevron: true,
          onTap: features.library ? openLibrary : null,
        ),
        if (current != null)
          _ContinueCard(course: current.course, lesson: lesson, onTap: resume)
        else
          GameCard(
            child: Text(
              state == null
                  ? 'کتابخانه هنوز به حساب متصل نیست.'
                  : state.stage == LibraryStage.loading
                  ? 'در حال دریافت دوره‌های شما…'
                  : state.stage == LibraryStage.failed
                  ? 'ارتباط با کتابخانه برقرار نیست.'
                  : 'درس قابل ادامه از حساب دریافت نشده است.',
            ),
          ),
        _WideLink(
          glyph: Gr8Glyph.compass,
          title: 'مسیرها و سطح‌های یادگیری',
          subtitle: 'از دوره‌های مستقل تا مسیرهای چنددوره‌ای',
          highlighted: true,
          onTap: () => context.go('/paths'),
        ),
        _Heading(
          title: 'کتابخانه من',
          actionLabel: 'مشاهده همه',
          onTap: features.library ? openLibrary : null,
        ),
        if (courses.isNotEmpty)
          _CourseRail(courses: courses)
        else
          GameCard(
            child: Text(
              libraryReady
                  ? 'هنوز دوره‌ای در کتابخانه نیست.'
                  : 'فهرست دوره‌ها پس از اتصال حساب نمایش داده می‌شود.',
            ),
          ),
        if (state?.stage == LibraryStage.failed)
          TextButton(
            onPressed: () =>
                context.read<LibraryListBloc>().load(const LibraryQuery()),
            child: const Text('تلاش دوباره'),
          ),
        _WideLink(
          glyph: Gr8Glyph.bell,
          title: 'چه خبر؟',
          subtitle: 'اطلاعیه‌ها و خبرهای تازه',
          onTap: features.activity
              ? () => context.go('/activity?section=notifications')
              : null,
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({this.goal, this.onContinue});

  final int? goal;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = MediaQuery.sizeOf(context).width;
        final wide = viewport >= 640;
        final mark =
            viewport >= 480 && MediaQuery.textScalerOf(context).scale(16) <= 24;
        final markSize = viewport >= 1024 ? 112.0 : 84.0;
        final headingSize = wide
            ? (viewport * .03).clamp(27.0, 38.0).toDouble()
            : (viewport * .058).clamp(24.0, 33.0).toDouble();
        return DecoratedBox(
          key: const Key('home-reference-hero'),
          decoration: BoxDecoration(
            color: BrandColors.ink,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: BrandColors.darkLine),
          ),
          child: Padding(
            padding: wide
                ? const EdgeInsets.all(26)
                : const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Gr8Icon(
                            Gr8Glyph.bookOpen,
                            size: 16,
                            color: BrandColors.darkMuted,
                          ),
                          SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              'فضای شخصی یادگیری',
                              style: TextStyle(
                                color: BrandColors.darkMuted,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Text(
                        'یادگیری‌ات را ادامه بده.',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: headingSize,
                          height: 1.55,
                          fontFamily: BrandAssets.enabled
                              ? BrandAssets.bodyFamily
                              : null,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        goal == null
                            ? 'اگه فرصت داری، برای یادگیری خودت وقت کنار بذار.'
                            : 'اگه فرصت داری، ${gameNumber(goal)} دقیقه برای یادگیری خودت کنار بذار.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: BrandColors.darkMuted,
                          fontSize: 13,
                          height: 1.9,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          FilledButton(
                            key: const Key('home-resume'),
                            style: FilledButton.styleFrom(
                              backgroundColor: BrandColors.accent,
                              foregroundColor: BrandColors.ink,
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 8,
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              textStyle: theme.textTheme.labelLarge?.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: onContinue,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(child: Text('ادامه یادگیری')),
                                SizedBox(width: 6),
                                Gr8Icon(Gr8Glyph.arrowLeft, size: 17),
                              ],
                            ),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: BrandColors.darkMuted,
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 7,
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              textStyle: theme.textTheme.labelLarge?.copyWith(
                                fontSize: 12,
                              ),
                            ),
                            onPressed: () => context.go('/paths'),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(child: Text('مسیرهای من')),
                                SizedBox(width: 5),
                                Gr8Icon(Gr8Glyph.chevronLeft, size: 16),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (mark) ...[
                  const SizedBox(width: 12),
                  Container(
                    key: const Key('home-reference-mark'),
                    width: markSize,
                    height: markSize,
                    decoration: BoxDecoration(
                      color: BrandColors.darkSurface,
                      border: Border.all(color: BrandColors.darkLine),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        const Gr8Icon(
                          Gr8Glyph.compass,
                          size: 42,
                          color: BrandColors.darkAccent,
                        ),
                        Text(
                          'GR8',
                          style: TextStyle(
                            color: BrandColors.darkAccent,
                            fontFamily: BrandAssets.enabled
                                ? BrandAssets.numberFamily
                                : null,
                            fontSize: 12,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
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
}

class _Stats extends StatelessWidget {
  const _Stats({this.count, this.average});

  final int? count;
  final int? average;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns =
          MediaQuery.sizeOf(context).width > 600 &&
              constraints.maxWidth > 460 &&
              MediaQuery.textScalerOf(context).scale(16) <= 24
          ? 4
          : 2;
      final width = (constraints.maxWidth - (columns - 1) * 9) / columns;
      return Wrap(
        key: const Key('home-reference-stats'),
        spacing: 9,
        runSpacing: 9,
        children: [
          for (final metric in [
            (Gr8Glyph.bookOpen, gameNumber(count), 'دوره فعال', false),
            (
              Gr8Glyph.check,
              average == null ? '—' : '${gameNumber(average)}٪',
              'میانگین پیشرفت',
              false,
            ),
            (Gr8Glyph.video, '—', 'کلاس زنده پیش‌رو', true),
            (Gr8Glyph.graduationCap, '—', 'گواهی', true),
          ])
            SizedBox(
              width: width,
              child: GameCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 5,
                  children: [
                    GameBadge(metric.$1, warm: metric.$4),
                    Text(
                      metric.$2,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700, height: 1.5),
                    ),
                    Text(
                      metric.$3,
                      style: gameMuted(context)?.copyWith(fontSize: 10),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _Heading extends StatelessWidget {
  const _Heading({
    required this.title,
    required this.actionLabel,
    this.onTap,
    this.chevron = false,
  });

  final String title;
  final String actionLabel;
  final VoidCallback? onTap;
  final bool chevron;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 5),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontSize: 17, height: 1.7),
        ),
        TextButton(
          style: TextButton.styleFrom(
            minimumSize: Size.zero,
            padding: const EdgeInsets.symmetric(vertical: 5),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          onPressed: onTap,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(actionLabel),
              if (chevron) ...[
                const SizedBox(width: 6),
                const Gr8Icon(Gr8Glyph.chevronLeft, size: 15),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _CourseProgress extends StatelessWidget {
  const _CourseProgress({this.progress, this.compact = false});

  final int? progress;
  final bool compact;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (progress != null) ...[
        LinearProgressIndicator(
          value: progress! / 100,
          minHeight: 7,
          borderRadius: BorderRadius.circular(100),
          color: BrandColors.primary,
          backgroundColor: Theme.of(context).colorScheme.outlineVariant,
        ),
        const SizedBox(height: 5),
      ],
      Text(
        progress == null
            ? 'پیشرفت اعلام نشده'
            : '${gameNumber(progress)}٪ تکمیل‌شده',
        style: gameMuted(
          context,
        )?.copyWith(fontSize: compact ? 10 : 13, height: compact ? 1.75 : 1.95),
      ),
    ],
  );
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.course, this.lesson, required this.onTap});

  final LibraryCourse course;
  final LibraryLesson? lesson;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GameCard(
    key: const Key('home-reference-continue'),
    padding: 12,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final wide =
            MediaQuery.sizeOf(context).width > 600 &&
            constraints.maxWidth > 436;
        final copy = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              [
                'قدم بعدی',
                if (course.categoryLabel != null) course.categoryLabel!,
              ].join(' · '),
              style: gameMuted(context)?.copyWith(fontSize: 10),
            ),
            const SizedBox(height: 3),
            Text(
              course.title,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontSize: 16, height: 1.7),
            ),
            const SizedBox(height: 7),
            if (lesson != null)
              Text(
                lesson!.title,
                style: gameMuted(context)?.copyWith(fontSize: 13, height: 1.95),
              ),
            const SizedBox(height: 4),
            _CourseProgress(progress: course.progressPercent),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: onTap,
              icon: const Gr8Icon(Gr8Glyph.play, size: 18),
              label: const Text('ادامه دوره'),
            ),
          ],
        );
        if (wide) {
          return Row(
            children: [
              SizedBox(
                width: constraints.maxWidth * .42,
                child: CourseCover(
                  key: const Key('home-reference-continue-art'),
                  course: course,
                  height: 170,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: copy),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CourseCover(
              key: const Key('home-reference-continue-art'),
              course: course,
              height: 132,
            ),
            const SizedBox(height: 12),
            copy,
          ],
        );
      },
    ),
  );
}

class _CourseRail extends StatelessWidget {
  const _CourseRail({required this.courses});

  final List<LibraryCourse> courses;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final viewport = MediaQuery.sizeOf(context).width;
      final width = viewport >= 1024
          ? (constraints.maxWidth - 18) / 3
          : constraints.maxWidth * (viewport >= 640 ? .48 : .72);
      return SingleChildScrollView(
        key: const Key('home-reference-rail'),
        padding: const EdgeInsets.only(bottom: 6),
        scrollDirection: Axis.horizontal,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final course in courses.take(12))
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 9),
                child: SizedBox(
                  width: width,
                  child: GameCard(
                    padding: 10,
                    color: course.access == LibraryAccess.allowed
                        ? null
                        : Theme.of(context).scaffoldBackgroundColor,
                    onTap: () => context.push<void>(
                      '/library-course',
                      extra: course.ref,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 5,
                      children: [
                        CourseCover(course: course, height: 95),
                        const SizedBox(height: 5),
                        if (course.categoryLabel != null)
                          Text(
                            course.categoryLabel!,
                            style: gameMuted(context)?.copyWith(fontSize: 10),
                          ),
                        Text(
                          course.title,
                          maxLines: scale <= 1.5 ? 2 : null,
                          overflow: scale <= 1.5 ? TextOverflow.ellipsis : null,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(fontSize: 13, height: 1.65),
                        ),
                        if (course.access == LibraryAccess.allowed)
                          _CourseProgress(
                            progress: course.progressPercent,
                            compact: true,
                          )
                        else
                          Text('دسترسی محدود', style: gameMuted(context)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _WideLink extends StatelessWidget {
  const _WideLink({
    required this.glyph,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.highlighted = false,
  });

  final Gr8Glyph glyph;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => GameCard(
    color: highlighted ? Theme.of(context).colorScheme.primaryContainer : null,
    padding: highlighted ? 13 : 11,
    onTap: onTap,
    child: Row(
      children: [
        GameBadge(glyph, warm: !highlighted),
        SizedBox(width: highlighted ? 11 : 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: highlighted ? 4 : 3,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontSize: highlighted ? 14 : 12,
                  height: highlighted ? 1.6 : 1.75,
                ),
              ),
              Text(subtitle, style: gameMuted(context)?.copyWith(fontSize: 10)),
            ],
          ),
        ),
        const Gr8Icon(Gr8Glyph.chevronLeft),
      ],
    ),
  );
}
