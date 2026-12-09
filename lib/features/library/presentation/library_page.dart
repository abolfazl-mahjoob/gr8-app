import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/learner_destinations.dart';
import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/layouts/gr8_workspace.dart';
import '../../gamification/presentation/game_components.dart';
import '../../gamification/presentation/game_surfaces.dart';
import '../domain/library.dart';
import '../domain/library_validation.dart';
import 'course_cover.dart';
import 'course_path.dart';
import 'course_workspace.dart';
import 'library_reward_header.dart';
import 'library_bloc.dart';

String _accessLabel(LibraryAccess access) => switch (access) {
  LibraryAccess.allowed => 'دسترسی فعال',
  LibraryAccess.denied => 'دسترسی محدود',
  LibraryAccess.expired => 'دسترسی منقضی شده',
};

String _errorLabel(LibraryError error) => switch (error) {
  LibraryError.denied => 'دسترسی به این محتوا مجاز نیست.',
  LibraryError.expired => 'دسترسی یا نشست منقضی شده است.',
  LibraryError.rateLimited => 'درخواست‌ها زیاد است. کمی بعد تلاش کن.',
  LibraryError.invalidResponse => 'پاسخ کتابخانه قابل استفاده نیست.',
  LibraryError.unavailable => 'ارتباط با کتابخانه برقرار نیست.',
};

String _filterLabel(LibraryFilter filter) => switch (filter) {
  LibraryFilter.all => 'همه',
  LibraryFilter.active => 'در حال یادگیری',
  LibraryFilter.completed => 'تکمیل‌شده',
};

String _subscriptionLabel(SubscriptionStatus status) => switch (status) {
  SubscriptionStatus.active => 'فعال',
  SubscriptionStatus.pending => 'در انتظار',
  SubscriptionStatus.expired => 'منقضی',
  SubscriptionStatus.cancelled => 'لغو شده',
};

class LibraryPage extends StatelessWidget {
  const LibraryPage({
    required this.source,
    this.rewardHeader = const LibraryRewardHeader(),
    super.key,
  });
  final LibrarySource source;
  final LibraryRewardHeader rewardHeader;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LibraryListBloc(source)..load(const LibraryQuery()),
    child: _LibraryScreen(rewardHeader: rewardHeader),
  );
}

class _LibraryScreen extends StatefulWidget {
  const _LibraryScreen({required this.rewardHeader});
  final LibraryRewardHeader rewardHeader;

  @override
  State<_LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<_LibraryScreen> {
  final _query = TextEditingController();
  LibraryFilter _filter = LibraryFilter.all;
  Timer? _searchDelay;

  @override
  void dispose() {
    _searchDelay?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _submit() {
    _searchDelay?.cancel();
    context.read<LibraryListBloc>().load(
      LibraryQuery(term: _query.text.trim(), filter: _filter),
    );
  }

  void _scheduleSearch(String value) {
    _searchDelay?.cancel();
    _searchDelay = Timer(const Duration(milliseconds: 350), _submit);
  }

  @override
  Widget build(BuildContext context) => Gr8Workspace(
    title: 'دوره‌های من',
    destinations: learnerDestinations(context, '/library'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        widget.rewardHeader,
        const SizedBox(height: 16),
        const _Heading(
          glyph: Gr8Glyph.bookOpen,
          title: 'کتابخانه یادگیری من',
          subtitle:
              'دسترسی و پیشرفت هر دوره به‌صورت مستقل از حساب دریافت می‌شود.',
        ),
        if (context.read<LearnerFeatures>().discovery) ...[
          const SizedBox(height: 12),
          _LibraryTile(
            glyph: Gr8Glyph.compass,
            title: 'مسیرها و سطح‌ها',
            subtitle: 'دیدن مراحل بعدی و بسته‌ها',
            highlighted: true,
            onTap: () => context.go('/paths'),
          ),
        ],
        const SizedBox(height: 16),
        TextField(
          key: const Key('library-query'),
          controller: _query,
          maxLength: 100,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _submit(),
          onChanged: _scheduleSearch,
          decoration: InputDecoration(
            labelText: 'جست‌وجوی دوره‌های من',
            counterText: '',
            prefixIcon: const Gr8Icon(Gr8Glyph.search),
            suffixIcon: IconButton(
              tooltip: 'پاک کردن جست‌وجو',
              onPressed: () {
                _query.clear();
                _submit();
              },
              icon: const Gr8Icon(Gr8Glyph.x),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final filter in LibraryFilter.values)
              ChoiceChip(
                key: ValueKey('library-filter-${filter.name}'),
                label: Text(_filterLabel(filter)),
                selected: _filter == filter,
                showCheckmark: false,
                onSelected: (selected) {
                  if (!selected || _filter == filter) return;
                  setState(() => _filter = filter);
                  _submit();
                },
              ),
          ],
        ),
        const SizedBox(height: 12),
        const _LibraryResults(),
        const SizedBox(height: 12),
        _LibraryTile(
          glyph: Gr8Glyph.wallet,
          title: 'اشتراک‌های من',
          subtitle: 'وضعیت و اعتبار دسترسی‌ها',
          onTap: () => context.push<void>('/subscriptions'),
        ),
      ],
    ),
  );
}

class _LibraryResults extends StatelessWidget {
  const _LibraryResults();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<LibraryListBloc, LibraryListState>(
        builder: (context, state) {
          final bloc = context.read<LibraryListBloc>();
          if (state.stage == LibraryStage.loading) return const _Loading();
          if (state.stage == LibraryStage.failed) {
            return _Status(
              title: _errorLabel(state.error!),
              glyph: Gr8Glyph.circleAlert,
              action: () => bloc.load(state.query),
            );
          }
          if (state.courses.isEmpty) {
            return const _Status(
              title: 'دوره‌ای پیدا نشد',
              glyph: Gr8Glyph.search,
              description: 'فیلتر یا عبارت دیگری را امتحان کن.',
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns =
                      constraints.maxWidth >= 700 &&
                          MediaQuery.textScalerOf(context).scale(16) <= 24
                      ? 2
                      : 1;
                  final width =
                      (constraints.maxWidth - (columns - 1) * 9) / columns;
                  return Wrap(
                    spacing: 9,
                    runSpacing: 9,
                    children: [
                      for (final course in state.courses)
                        SizedBox(
                          width: width,
                          child: _CourseCard(course: course),
                        ),
                    ],
                  );
                },
              ),
              if (state.pageError case final error?) ...[
                const SizedBox(height: 8),
                Text(_errorLabel(error)),
              ],
              if (state.nextCursor != null) ...[
                const SizedBox(height: 12),
                if (state.loadingMore)
                  const LinearProgressIndicator()
                else
                  OutlinedButton(
                    key: const Key('library-next'),
                    onPressed: bloc.next,
                    child: Text(
                      state.pageError == null ? 'مشاهده بیشتر' : 'تلاش دوباره',
                    ),
                  ),
              ],
            ],
          );
        },
      );
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({required this.course});
  final LibraryCourse course;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GameCard(
      padding: 10,
      radius: 17,
      onTap: () async {
        final bloc = context.read<LibraryListBloc>();
        await context.push<void>('/library-course', extra: course.ref);
        if (context.mounted && !bloc.isClosed) {
          await bloc.load(bloc.state.query);
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final large = MediaQuery.textScalerOf(context).scale(16) > 24;
          final copy = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (course.categoryLabel != null)
                Text(course.categoryLabel!, style: gameMuted(context)),
              Text(course.title, style: theme.textTheme.titleMedium),
              if (course.access == LibraryAccess.allowed &&
                  course.progressPercent != null) ...[
                const SizedBox(height: 6),
                LinearProgressIndicator(value: course.progressPercent! / 100),
                const SizedBox(height: 5),
                Text(
                  '${gameNumber(course.progressPercent)}٪ تکمیل شده',
                  style: gameMuted(context),
                ),
              ] else
                Text(
                  course.access == LibraryAccess.allowed
                      ? 'پیشرفت اعلام نشده'
                      : _accessLabel(course.access),
                  style: gameMuted(context),
                ),
            ],
          );
          if (large || constraints.maxWidth < 230) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CourseCover(course: course, height: 95),
                const SizedBox(height: 9),
                copy,
              ],
            );
          }
          return Row(
            children: [
              SizedBox(
                width: 81,
                child: CourseCover(course: course, height: 86),
              ),
              const SizedBox(width: 10),
              Expanded(child: copy),
              const SizedBox(width: 7),
              Gr8Icon(
                course.access == LibraryAccess.allowed
                    ? Gr8Glyph.chevronLeft
                    : Gr8Glyph.lock,
                size: 17,
              ),
            ],
          );
        },
      ),
    );
  }
}

class LibraryCoursePage extends StatelessWidget {
  const LibraryCoursePage({
    required this.source,
    required this.course,
    this.pathOnly = false,
    this.canReviewCertificate = false,
    this.rewardHeader = const LibraryRewardHeader(),
    super.key,
  });
  final LibrarySource source;
  final CourseRef course;
  final bool pathOnly;
  final bool canReviewCertificate;
  final LibraryRewardHeader rewardHeader;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LibraryLoadBloc<LibraryCourseDetail>(
      () async => LibraryValidation.courseDetail(
        course,
        await source.readCourse(course),
      ),
    )..load(),
    child: _LibraryDetailShell<LibraryCourseDetail>(
      title: pathOnly ? 'مسیر یادگیری' : 'جزئیات دوره',
      render: (context, value) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          rewardHeader,
          const SizedBox(height: 12),
          if (pathOnly && value.course.access == LibraryAccess.allowed)
            CoursePath(
              detail: value,
              onLesson: (ref) => _openLesson(context, ref),
              onList: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/library-course', extra: course);
                }
              },
            )
          else
            _CourseContent(
              value: value,
              canReviewCertificate: canReviewCertificate,
            ),
        ],
      ),
    ),
  );
}

class _CourseContent extends StatelessWidget {
  const _CourseContent({
    required this.value,
    required this.canReviewCertificate,
  });
  final LibraryCourseDetail value;
  final bool canReviewCertificate;

  Future<void> _open(BuildContext context, String route) async {
    final bloc = context.read<LibraryLoadBloc<LibraryCourseDetail>>();
    await context.push<void>(route, extra: value.course.ref);
    if (context.mounted && !bloc.isClosed) await bloc.load();
  }

  @override
  Widget build(BuildContext context) {
    final course = value.course;
    final theme = Theme.of(context);
    final allowed = course.access == LibraryAccess.allowed;
    final colors = theme.colorScheme;
    final gap = MediaQuery.sizeOf(context).width >= 1024 ? 20.0 : 16.0;
    return Column(
      key: const Key('reference-course-detail'),
      spacing: gap,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: colors.primary,
              padding: EdgeInsets.zero,
              textStyle: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/library');
              }
            },
            icon: const Gr8Icon(Gr8Glyph.arrowRight, size: 17),
            label: const Text('دوره‌ها'),
          ),
        ),
        CourseCover(
          key: const Key('reference-course-cover'),
          course: course,
          height: 160,
          radius: 20,
        ),
        Text(
          course.title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          [
            course.subtitle,
            if (course.durationLabel != null) course.durationLabel!,
          ].where((text) => text.isNotEmpty).join(' · '),
          style: gameMuted(context)?.copyWith(fontSize: 13, height: 1.95),
        ),
        GameCard(
          key: const Key('reference-course-access'),
          radius: 16,
          padding: 14,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 9,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      allowed
                          ? 'دسترسی به دوره فعال است'
                          : _accessLabel(course.access),
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                  Gr8Icon(
                    allowed ? Gr8Glyph.check : Gr8Glyph.lock,
                    size: 20,
                    color: colors.onSurface,
                  ),
                ],
              ),
              if (!allowed) ...[
                const Text(
                  'برای مشاهده درس‌ها، دسترسی معتبر از سرور لازم است.',
                ),
                OutlinedButton(
                  onPressed: () => context.push<void>('/subscriptions'),
                  child: const Text('بررسی اشتراک‌ها'),
                ),
              ],
              if (context.read<LearnerFeatures>().discovery)
                OutlinedButton(
                  onPressed: () => context.go('/paths'),
                  child: const Text('مشاهده کل مسیر و سطح‌ها'),
                ),
            ],
          ),
        ),
        if (allowed) ...[
          GameCard(
            key: const Key('reference-course-progress'),
            radius: 16,
            padding: 15,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                if (course.progressPercent != null)
                  _Progress(percent: course.progressPercent!)
                else
                  const Text('پیشرفت دوره هنوز دریافت نشده است.'),
                FilledButton.icon(
                  key: const Key('library-resume'),
                  onPressed: value.resume == null
                      ? null
                      : () => _openLesson(context, value.resume!),
                  icon: const Gr8Icon(Gr8Glyph.play, size: 18),
                  label: const Text('ادامه یادگیری'),
                ),
              ],
            ),
          ),
          GameCard(
            key: const Key('reference-course-path'),
            radius: 17,
            padding: 13,
            color: colors.primaryContainer,
            onTap: () => _open(context, '/library-path'),
            child: Row(
              children: [
                Container(
                  width: 39,
                  height: 39,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: colors.surface,
                  ),
                  alignment: Alignment.center,
                  child: Gr8Icon(
                    Gr8Glyph.compass,
                    color: colors.primary,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(
                        'مسیر یادگیری تعاملی',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        'قدم‌به‌قدم · درس‌های مجاز حساب',
                        style: gameMuted(context)?.copyWith(fontSize: 10),
                      ),
                    ],
                  ),
                ),
                const Gr8Icon(Gr8Glyph.chevronLeft, size: 20),
              ],
            ),
          ),
          Text(
            'سرفصل‌ها',
            style: theme.textTheme.titleLarge?.copyWith(fontSize: 17),
          ),
          if (value.sections.isEmpty)
            const _Status(
              title: 'سرفصلی در دسترس نیست',
              glyph: Gr8Glyph.bookOpen,
            ),
          for (final section in value.sections)
            _SectionCard(key: ValueKey(section.id), section: section),
          GameLink(
            title: 'گواهی پایان دوره',
            subtitle: canReviewCertificate
                ? 'بررسی شرایط و دریافت'
                : 'اطلاعات گواهی هنوز در دسترس نیست',
            glyph: Gr8Glyph.graduationCap,
            warm: true,
            onTap: canReviewCertificate
                ? () => _open(context, '/library-study')
                : null,
          ),
          GameCard(
            radius: 16,
            padding: 15,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'منابع و لینک‌های درس',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'لینک واقعی فقط پس از دریافت محتوای مجاز از سرور.',
                  style: gameMuted(context)?.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

Future<void> _openLesson(BuildContext context, LessonRef ref) async {
  final bloc = context.read<LibraryLoadBloc<LibraryCourseDetail>>();
  await context.push<void>('/library-lesson', extra: ref);
  if (context.mounted && !bloc.isClosed) await bloc.load();
}

class _SectionCard extends StatefulWidget {
  const _SectionCard({required this.section, super.key});
  final LibrarySection section;

  @override
  State<_SectionCard> createState() => _SectionCardState();
}

class _SectionCardState extends State<_SectionCard> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) => GameCard(
    radius: 16,
    padding: 15,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextButton(
          key: ValueKey('section-toggle-${widget.section.id}'),
          onPressed: () => setState(() => _expanded = !_expanded),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            padding: EdgeInsets.zero,
            textStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          child: Row(
            children: [
              Expanded(child: Text(widget.section.title)),
              Text('${gameNumber(widget.section.lessons.length)} درس'),
              const SizedBox(width: 7),
              RotatedBox(
                quarterTurns: _expanded ? 3 : 0,
                child: const Gr8Icon(Gr8Glyph.chevronLeft, size: 17),
              ),
            ],
          ),
        ),
        if (_expanded) const SizedBox(height: 8),
        if (_expanded)
          for (final (index, lesson) in widget.section.lessons.indexed) ...[
            if (index > 0) const Divider(height: 1),
            _LibraryTile(
              glyph: lesson.access != LibraryAccess.allowed
                  ? Gr8Glyph.lock
                  : lessonGlyph(lesson.kind),
              title: lesson.title,
              subtitle: lessonMeta(lesson),
              embedded: true,
              toneIndex: index % 4,
              completed:
                  lesson.completed == true &&
                  lesson.access == LibraryAccess.allowed,
              onTap: lesson.access == LibraryAccess.allowed
                  ? () => _openLesson(context, lesson.ref)
                  : null,
            ),
          ],
      ],
    ),
  );
}

class LibraryLessonPage extends StatelessWidget {
  const LibraryLessonPage({
    required this.source,
    required this.lesson,
    super.key,
  });
  final LibrarySource source;
  final LessonRef lesson;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LibraryLoadBloc<LibraryLessonDetail>(
      () async => LibraryValidation.lessonDetail(
        lesson,
        await source.readLesson(lesson),
      ),
    )..load(),
    child: _LibraryDetailShell<LibraryLessonDetail>(
      title: 'درس',
      render: (context, value) {
        final metadata = value.lesson;
        if (value.access != LibraryAccess.allowed || metadata == null) {
          return _Status(
            title: _accessLabel(value.access),
            glyph: Gr8Glyph.lock,
            description: 'دسترسی این درس باید دوباره از سرور تأیید شود.',
            action: context.read<LibraryLoadBloc<LibraryLessonDetail>>().load,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Heading(
              glyph: Gr8Glyph.bookOpen,
              title: metadata.title,
              subtitle: lessonKindLabel(metadata.kind),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _AccessLine(access: value.access),
                    if (metadata.completed == true) ...[
                      const SizedBox(height: 8),
                      const Text('تکمیل‌شده'),
                    ],
                    if (value.resumePositionSeconds case final seconds?) ...[
                      const SizedBox(height: 8),
                      Text('آخرین موقعیت ثبت‌شده: $seconds ثانیه'),
                    ],
                    const SizedBox(height: 12),
                    if (metadata.kind == LessonKind.video &&
                        context.read<LearnerFeatures>().video)
                      FilledButton(
                        onPressed: () async {
                          await context.push<void>('/player', extra: lesson);
                          if (context.mounted) {
                            await context
                                .read<LibraryLoadBloc<LibraryLessonDetail>>()
                                .load();
                          }
                        },
                        child: const Text('مشاهده ویدیو'),
                      )
                    else
                      const Text('نمایش محتوای درس در این نسخه در دسترس نیست.'),
                    if (metadata.kind == LessonKind.video &&
                        context.read<LearnerFeatures>().offline) ...[
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: () => context.push<void>(
                          '/download-lesson',
                          extra: lesson,
                        ),
                        child: const Text('دانلود برای پخش آفلاین'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class LibrarySubscriptionsPage extends StatelessWidget {
  const LibrarySubscriptionsPage({required this.source, super.key});
  final LibrarySource source;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LibraryLoadBloc<List<LibrarySubscription>>(
      () async =>
          LibraryValidation.subscriptions(await source.readSubscriptions()),
    )..load(),
    child: _LibraryDetailShell<List<LibrarySubscription>>(
      title: 'اشتراک‌های من',
      render: (context, values) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Heading(
            glyph: Gr8Glyph.wallet,
            title: 'اشتراک‌های من',
            subtitle: 'وضعیت اشتراک از سرور دریافت می‌شود.',
          ),
          const SizedBox(height: 12),
          if (values.isEmpty)
            const _Status(
              title: 'اشتراکی ثبت نشده است',
              glyph: Gr8Glyph.wallet,
            ),
          for (final item in values) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(_subscriptionLabel(item.status)),
                    if (item.endsAt case final end?) ...[
                      const SizedBox(height: 8),
                      Text(
                        'پایان اعتبار: ${MaterialLocalizations.of(context).formatFullDate(end.toLocal())}',
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          const Text(
            'دسترسی هر دوره مستقل از وضعیت اشتراک، توسط سرور بررسی می‌شود.',
          ),
        ],
      ),
    ),
  );
}

class _LibraryDetailShell<T> extends StatelessWidget {
  const _LibraryDetailShell({required this.title, required this.render});
  final String title;
  final Widget Function(BuildContext, T) render;

  @override
  Widget build(BuildContext context) => Gr8Workspace(
    title: title,
    destinations: learnerDestinations(context, '/library'),
    leading: Gr8IconAction(
      glyph: Gr8Glyph.arrowRight,
      tooltip: 'بازگشت',
      onPressed: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/library');
        }
      },
    ),
    actions: [
      Gr8IconAction(
        glyph: Gr8Glyph.refreshCw,
        tooltip: 'به‌روزرسانی',
        onPressed: context.read<LibraryLoadBloc<T>>().load,
      ),
    ],
    child: BlocBuilder<LibraryLoadBloc<T>, LibraryLoadState<T>>(
      builder: (context, state) {
        if (state.stage == LibraryStage.loading) return const _Loading();
        if (state.stage == LibraryStage.failed) {
          return _Status(
            title: _errorLabel(state.error!),
            glyph: Gr8Glyph.circleAlert,
            action: context.read<LibraryLoadBloc<T>>().load,
          );
        }
        return render(context, state.value as T);
      },
    ),
  );
}

class _Heading extends StatelessWidget {
  const _Heading({
    required this.glyph,
    required this.title,
    required this.subtitle,
  });
  final Gr8Glyph glyph;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _GlyphTile(glyph),
      const SizedBox(height: 10),
      Text(title, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 6),
      Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
    ],
  );
}

class _GlyphTile extends StatelessWidget {
  const _GlyphTile(this.glyph);
  final Gr8Glyph glyph;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: SizedBox.square(
        dimension: 46,
        child: Center(child: Gr8Icon(glyph, color: colors.primary, size: 23)),
      ),
    );
  }
}

class _LibraryTile extends StatelessWidget {
  const _LibraryTile({
    required this.glyph,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.highlighted = false,
    this.embedded = false,
    this.completed = false,
    this.toneIndex = 0,
  });
  final Gr8Glyph glyph;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool highlighted;
  final bool embedded;
  final bool completed;
  final int toneIndex;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (background, foreground) = switch (toneIndex) {
      1 => (const Color(0xFFE9E2FA), const Color(0xFF554472)),
      2 => (const Color(0xFFFBE6D7), const Color(0xFF82522F)),
      3 => (const Color(0xFFFAEDC7), const Color(0xFF82602E)),
      _ => (colors.primaryContainer, colors.onPrimaryContainer),
    };
    final content = Row(
      children: [
        Container(
          width: 39,
          height: 39,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Gr8Icon(glyph, color: foreground, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontSize: embedded ? 12 : 13,
                ),
              ),
              if (embedded) const SizedBox(height: 3),
              Text(
                subtitle,
                style: gameMuted(context)?.copyWith(
                  fontSize: embedded ? 10 : 12,
                ),
              ),
            ],
          ),
        ),
        if (completed)
          Gr8Icon(Gr8Glyph.check, color: colors.primary, size: 17)
        else if (onTap != null)
          const Gr8Icon(Gr8Glyph.chevronLeft, size: 17)
        else if (embedded)
          const Gr8Icon(Gr8Glyph.lock, size: 17),
      ],
    );
    if (embedded) {
      return InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: content,
        ),
      );
    }
    return GameCard(
      radius: highlighted ? 17 : 16,
      color: highlighted ? colors.primaryContainer : null,
      onTap: onTap,
      child: content,
    );
  }
}

class _AccessLine extends StatelessWidget {
  const _AccessLine({required this.access});
  final LibraryAccess access;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final allowed = access == LibraryAccess.allowed;
    final color = allowed ? colors.primary : colors.onSurfaceVariant;
    return Row(
      children: [
        Gr8Icon(
          allowed ? Gr8Glyph.shieldCheck : Gr8Glyph.lock,
          color: color,
          size: 18,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(_accessLabel(access), style: TextStyle(color: color)),
        ),
      ],
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.percent});
  final int percent;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        children: [const Text('پیشرفت دوره'), Text('${gameNumber(percent)}٪')],
      ),
      const SizedBox(height: 6),
      LinearProgressIndicator(
        value: percent / 100,
        minHeight: 7,
        borderRadius: BorderRadius.circular(100),
        semanticsLabel: 'پیشرفت دوره',
      ),
    ],
  );
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(28),
      child: CircularProgressIndicator(),
    ),
  );
}

class _Status extends StatelessWidget {
  const _Status({
    required this.title,
    required this.glyph,
    this.description,
    this.action,
  });
  final String title;
  final Gr8Glyph glyph;
  final String? description;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          _GlyphTile(glyph),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (description != null) ...[
            const SizedBox(height: 6),
            Text(description!, textAlign: TextAlign.center),
          ],
          if (action != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: action, child: const Text('تلاش دوباره')),
          ],
        ],
      ),
    ),
  );
}
