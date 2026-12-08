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
import '../../library/domain/library.dart';
import '../../library/domain/library_validation.dart';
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

String _fa(int? value) => value == null
    ? '—'
    : value.toString().split('').map((digit) {
        final index = int.tryParse(digit);
        return index == null ? digit : '۰۱۲۳۴۵۶۷۸۹'[index];
      }).join();

TextStyle? _muted(BuildContext context) => Theme.of(context).textTheme.bodySmall
    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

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
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RewardHud(rewards: rewards, activity: features.activity),
        const SizedBox(height: 16),
        _Hero(
          goal: rewards?.dailyGoalMinutes,
          onContinue: features.library ? resume : null,
        ),
        const SizedBox(height: 16),
        _MissionCard(rewards: rewards),
        const SizedBox(height: 16),
        _Stats(count: count, average: average),
        const SizedBox(height: 16),
        _Heading(
          title: 'ادامه دوره',
          actionLabel: 'همه دوره‌ها',
          onTap: features.library ? openLibrary : null,
        ),
        const SizedBox(height: 8),
        if (current != null)
          _ContinueCard(course: current.course, lesson: lesson, onTap: resume)
        else
          _Card(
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
        const SizedBox(height: 16),
        _WideLink(
          glyph: Gr8Glyph.compass,
          title: 'مسیرها و سطح‌های یادگیری',
          subtitle: 'از دوره‌های مستقل تا مسیرهای چنددوره‌ای',
          highlighted: true,
          onTap: () => context.go('/paths'),
        ),
        const SizedBox(height: 16),
        _Heading(
          title: 'کتابخانه من',
          actionLabel: 'مشاهده همه',
          onTap: features.library ? openLibrary : null,
        ),
        const SizedBox(height: 8),
        if (courses.isNotEmpty)
          _CourseRail(courses: courses)
        else
          _Card(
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
        const SizedBox(height: 16),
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

class _Card extends StatelessWidget {
  const _Card({required this.child, this.onTap, this.color, this.padding = 13});

  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: color ?? colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: EdgeInsets.all(padding), child: child),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.glyph, {this.warm = false});

  final Gr8Glyph glyph;
  final bool warm;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 39,
      height: 39,
      decoration: BoxDecoration(
        color: warm
            ? BrandColors.accent.withValues(alpha: .22)
            : colors.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Gr8Icon(
        glyph,
        size: 21,
        color: warm
            ? (Theme.of(context).brightness == Brightness.dark
                  ? BrandColors.accent
                  : const Color(0xFF8A6100))
            : colors.primary,
      ),
    );
  }
}

class _RewardHud extends StatelessWidget {
  const _RewardHud({this.rewards, required this.activity});

  final RewardSummary? rewards;
  final bool activity;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Expanded(
        child: _Card(
          padding: 8,
          onTap: activity ? () => context.go('/activity') : null,
          child: Row(
            children: [
              for (final metric in [
                (
                  Gr8Glyph.flame,
                  rewards?.streakDays,
                  'روز',
                  const Color(0xFFE29043),
                ),
                (Gr8Glyph.zap, rewards?.xp, 'XP', const Color(0xFFD6AA39)),
                (
                  Gr8Glyph.star,
                  rewards?.level,
                  'سطح',
                  Theme.of(context).colorScheme.primary,
                ),
              ])
                Expanded(
                  child: Semantics(
                    label: '${metric.$3} ${_fa(metric.$2)}',
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        Gr8Icon(metric.$1, size: 18, color: metric.$4),
                        Text(
                          _fa(metric.$2),
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        Text(metric.$3, style: _muted(context)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      const SizedBox(width: 7),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 100),
        child: _Card(
          padding: 8,
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              Gr8Icon(
                Gr8Glyph.gem,
                color: Theme.of(context).colorScheme.primary,
              ),
              Text(_fa(rewards?.gemBalance)),
            ],
          ),
        ),
      ),
    ],
  );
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
        final wide = constraints.maxWidth >= 600;
        final mark =
            constraints.maxWidth >= 300 &&
            MediaQuery.textScalerOf(context).scale(16) <= 24;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: BrandColors.ink,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: BrandColors.darkLine),
          ),
          child: Padding(
            padding: EdgeInsets.all(wide ? 26 : 16),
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
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'فضای شخصی یادگیری',
                              style: TextStyle(color: BrandColors.darkMuted),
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
                          fontSize: wide ? 33 : 24,
                          fontFamily: BrandAssets.enabled
                              ? BrandAssets.displayFamily
                              : null,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        goal == null
                            ? 'اگه فرصت داری، برای یادگیری خودت وقت کنار بذار.'
                            : 'اگه فرصت داری، ${_fa(goal)} دقیقه برای یادگیری خودت کنار بذار.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: BrandColors.darkMuted,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          FilledButton(
                            key: const Key('home-resume'),
                            style: FilledButton.styleFrom(
                              backgroundColor: BrandColors.accent,
                              foregroundColor: BrandColors.ink,
                            ),
                            onPressed: onContinue,
                            child: const Text('ادامه یادگیری'),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => context.go('/paths'),
                            child: const Text('مسیرهای من'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (mark) ...[
                  const SizedBox(width: 12),
                  Container(
                    width: wide ? 112 : 64,
                    height: wide ? 112 : 74,
                    decoration: BoxDecoration(
                      color: BrandColors.darkSurface,
                      border: Border.all(color: BrandColors.darkLine),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Gr8Icon(
                          Gr8Glyph.compass,
                          size: 36,
                          color: BrandColors.accent,
                        ),
                        Text(
                          'GR8',
                          style: TextStyle(
                            color: BrandColors.darkMuted,
                            fontWeight: FontWeight.bold,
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

class _MissionCard extends StatelessWidget {
  const _MissionCard({this.rewards});

  final RewardSummary? rewards;

  @override
  Widget build(BuildContext context) {
    final quests = rewards?.dailyQuests;
    final goal = rewards?.dailyGoalMinutes;
    final bonus = rewards?.dailyQuestBonusXp;
    final done = quests
        ?.where((quest) => quest.progress == quest.target)
        .length;
    final colors = Theme.of(context).colorScheme;
    return _Card(
      padding: 15,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('یه قدم کوچیک هر روز', style: _muted(context)),
                    Text(
                      'مأموریت‌های امروز',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ],
                ),
              ),
              const _Badge(Gr8Glyph.star, warm: true),
            ],
          ),
          const SizedBox(height: 12),
          if (quests == null)
            Text(
              'مأموریت‌ها پس از دریافت وضعیت حساب نمایش داده می‌شوند.',
              style: _muted(context),
            )
          else ...[
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              children: [
                Text('${_fa(done)} از ${_fa(quests.length)} مأموریت'),
                if (bonus != null)
                  Text(
                    '${_fa(bonus)} XP پاداش تکمیل همه',
                    style: TextStyle(color: colors.primary),
                  ),
              ],
            ),
            const SizedBox(height: 7),
            LinearProgressIndicator(
              value: quests.isEmpty ? 0 : done! / quests.length,
            ),
            for (final quest in quests) ...[
              const SizedBox(height: 9),
              _Card(
                color: Theme.of(context).scaffoldBackgroundColor,
                padding: 10,
                child: Row(
                  children: [
                    _Badge(switch (quest.kind) {
                      DailyQuestKind.practice => Gr8Glyph.clock,
                      DailyQuestKind.lesson => Gr8Glyph.bookOpen,
                      DailyQuestKind.note => Gr8Glyph.note,
                    }, warm: quest.kind == DailyQuestKind.note),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            quest.title,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          Text(
                            '${_fa(quest.progress)} از ${_fa(quest.target)}',
                            style: _muted(context),
                          ),
                          const SizedBox(height: 5),
                          LinearProgressIndicator(
                            value: quest.progress / quest.target,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (quest.progress == quest.target)
                      Gr8Icon(Gr8Glyph.check, color: colors.onSurfaceVariant),
                  ],
                ),
              ),
            ],
          ],
          if (goal != null) ...[
            const SizedBox(height: 10),
            Text(
              'هدف روزانه انتخابی: ${_fa(goal)} دقیقه.',
              style: _muted(context),
            ),
          ],
        ],
      ),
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
          constraints.maxWidth >= 600 &&
              MediaQuery.textScalerOf(context).scale(16) <= 24
          ? 4
          : 2;
      final width = (constraints.maxWidth - (columns - 1) * 9) / columns;
      return Wrap(
        spacing: 9,
        runSpacing: 9,
        children: [
          for (final metric in [
            (Gr8Glyph.bookOpen, _fa(count), 'دوره فعال', false),
            (
              Gr8Glyph.check,
              average == null ? '—' : '${_fa(average)}٪',
              'میانگین پیشرفت',
              false,
            ),
            (Gr8Glyph.video, '—', 'کلاس زنده پیش‌رو', true),
            (Gr8Glyph.graduationCap, '—', 'گواهی', true),
          ])
            SizedBox(
              width: width,
              child: _Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Badge(metric.$1, warm: metric.$4),
                    const SizedBox(height: 5),
                    Text(
                      metric.$2,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Text(metric.$3, style: _muted(context)),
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
  const _Heading({required this.title, required this.actionLabel, this.onTap});

  final String title;
  final String actionLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      TextButton(onPressed: onTap, child: Text(actionLabel)),
    ],
  );
}

class _CourseCover extends StatelessWidget {
  const _CourseCover({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // The catalog projection does not currently supply licensed artwork.
    // Use the reference's graphical cover geometry, not an invented category.
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: colors.outlineVariant),
      ),
      padding: const EdgeInsets.all(10),
      child: Stack(
        children: [
          Align(
            alignment: AlignmentDirectional.topEnd,
            child: Text('GR8', style: _muted(context)),
          ),
          Center(
            child: Gr8Icon(Gr8Glyph.bookOpen, size: 42, color: colors.primary),
          ),
          Align(
            alignment: AlignmentDirectional.bottomStart,
            child: Text('یادگیری', style: _muted(context)),
          ),
        ],
      ),
    );
  }
}

class _CourseProgress extends StatelessWidget {
  const _CourseProgress({this.progress});

  final int? progress;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (progress != null) ...[
        LinearProgressIndicator(value: progress! / 100),
        const SizedBox(height: 4),
      ],
      Text(
        progress == null ? 'پیشرفت اعلام نشده' : '${_fa(progress)}٪ تکمیل‌شده',
        style: _muted(context),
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
  Widget build(BuildContext context) => _Card(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 600;
        final copy = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('قدم بعدی', style: _muted(context)),
            Text(course.title, style: Theme.of(context).textTheme.titleLarge),
            if (lesson != null) Text(lesson!.title, style: _muted(context)),
            const SizedBox(height: 8),
            _CourseProgress(progress: course.progressPercent),
            const SizedBox(height: 10),
            FilledButton(onPressed: onTap, child: const Text('ادامه دوره')),
          ],
        );
        if (wide) {
          return Row(
            children: [
              SizedBox(
                width: constraints.maxWidth * .42,
                child: const _CourseCover(height: 170),
              ),
              const SizedBox(width: 12),
              Expanded(child: copy),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _CourseCover(height: 132),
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
      final fraction = constraints.maxWidth >= 760
          ? (1 / 3)
          : constraints.maxWidth >= 600
          ? .48
          : .72;
      final width = (constraints.maxWidth - 18) * fraction;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final course in courses.take(12))
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 9),
                child: SizedBox(
                  width: width < 160 ? 160 : width,
                  child: _Card(
                    padding: 10,
                    onTap: () => context.push<void>(
                      '/library-course',
                      extra: course.ref,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _CourseCover(height: 95),
                        const SizedBox(height: 8),
                        Text(
                          course.title,
                          maxLines: scale <= 1.5 ? 2 : null,
                          overflow: scale <= 1.5 ? TextOverflow.ellipsis : null,
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 8),
                        if (course.access == LibraryAccess.allowed)
                          _CourseProgress(progress: course.progressPercent)
                        else
                          Text('دسترسی محدود', style: _muted(context)),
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
  Widget build(BuildContext context) => _Card(
    color: highlighted ? Theme.of(context).colorScheme.primaryContainer : null,
    onTap: onTap,
    child: Row(
      children: [
        _Badge(glyph, warm: !highlighted),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.labelLarge),
              Text(subtitle, style: _muted(context)),
            ],
          ),
        ),
        const Gr8Icon(Gr8Glyph.chevronLeft),
      ],
    ),
  );
}
