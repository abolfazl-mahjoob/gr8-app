import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/learner_destinations.dart';
import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/layouts/gr8_workspace.dart';
import '../../../design_system/tokens/brand_assets.dart';
import '../../../design_system/tokens/brand_colors.dart';
import '../../../design_system/tokens/brand_metrics.dart';
import '../domain/library.dart';
import '../domain/library_validation.dart';
import 'course_workspace.dart';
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

String _kindLabel(LessonKind kind) => switch (kind) {
  LessonKind.video => 'ویدیو',
  LessonKind.audio => 'صوت',
  LessonKind.document => 'سند',
  LessonKind.text => 'متن',
  LessonKind.assessment => 'ارزیابی',
  LessonKind.live => 'کلاس زنده',
  LessonKind.other => 'درس',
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
  const LibraryPage({required this.source, super.key});
  final LibrarySource source;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LibraryListBloc(source)..load(const LibraryQuery()),
    child: const _LibraryScreen(),
  );
}

class _LibraryScreen extends StatefulWidget {
  const _LibraryScreen();

  @override
  State<_LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<_LibraryScreen> {
  final _query = TextEditingController();
  LibraryFilter _filter = LibraryFilter.all;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _submit() => context.read<LibraryListBloc>().load(
    LibraryQuery(term: _query.text.trim(), filter: _filter),
  );

  @override
  Widget build(BuildContext context) => Gr8Workspace(
    title: 'کتابخانه',
    destinations: learnerDestinations(context, '/library'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _LibraryHero(),
        const SizedBox(height: 16),
        _LibraryTile(
          glyph: Gr8Glyph.wallet,
          title: 'اشتراک‌های من',
          subtitle: 'وضعیت و اعتبار دسترسی‌ها',
          onTap: () => context.push<void>('/subscriptions'),
        ),
        if (context.read<LearnerFeatures>().discovery) ...[
          const SizedBox(height: 8),
          _LibraryTile(
            glyph: Gr8Glyph.compass,
            title: 'مسیرها و سطح‌ها',
            subtitle: 'دیدن مسیرهای آموزشی',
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
        const SizedBox(height: 8),
        FilledButton(
          key: const Key('library-search'),
          onPressed: _submit,
          child: const Text('جست‌وجو'),
        ),
        const SizedBox(height: 16),
        const _LibraryResults(),
      ],
    ),
  );
}

class _LibraryHero extends StatelessWidget {
  const _LibraryHero();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(BrandMetrics.radiusLarge),
        gradient: const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [BrandColors.ink, BrandColors.darkSurface],
        ),
        border: Border.all(color: BrandColors.darkLine),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'فضای شخصی یادگیری',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: BrandColors.darkMuted,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'کتابخانه یادگیری من',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontFamily: BrandAssets.enabled
                          ? BrandAssets.displayFamily
                          : null,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'دوره‌ها، سرفصل‌ها و ادامه مسیر یادگیری‌ات.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: BrandColors.darkMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (MediaQuery.sizeOf(context).width >= 640 &&
                MediaQuery.textScalerOf(context).scale(16) <= 24) ...[
              const SizedBox(width: 16),
              const Gr8Icon(
                Gr8Glyph.library,
                size: 60,
                color: BrandColors.darkAccent,
              ),
            ],
          ],
        ),
      ),
    );
  }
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
                      (constraints.maxWidth - (columns - 1) * 12) / columns;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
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
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          final bloc = context.read<LibraryListBloc>();
          await context.push<void>('/library-course', extra: course.ref);
          if (context.mounted && !bloc.isClosed) {
            await bloc.load(bloc.state.query);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _GlyphTile(
                    course.access == LibraryAccess.allowed
                        ? Gr8Glyph.bookOpen
                        : Gr8Glyph.lock,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(course.title, style: theme.textTheme.titleMedium),
                        if (course.instructor != null)
                          Text(
                            course.instructor!,
                            style: theme.textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                  const Gr8Icon(Gr8Glyph.chevronLeft, size: 18),
                ],
              ),
              if (course.subtitle.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(course.subtitle, style: theme.textTheme.bodySmall),
              ],
              const SizedBox(height: 10),
              _AccessLine(access: course.access),
              if (course.progressPercent != null &&
                  course.access == LibraryAccess.allowed) ...[
                const SizedBox(height: 12),
                _Progress(percent: course.progressPercent!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class LibraryCoursePage extends StatelessWidget {
  const LibraryCoursePage({
    required this.source,
    required this.course,
    super.key,
  });
  final LibrarySource source;
  final CourseRef course;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LibraryLoadBloc<LibraryCourseDetail>(
      () async => LibraryValidation.courseDetail(
        course,
        await source.readCourse(course),
      ),
    )..load(),
    child: _LibraryDetailShell<LibraryCourseDetail>(
      title: 'جزئیات دوره',
      render: (context, value) => _CourseContent(value: value),
    ),
  );
}

class _CourseContent extends StatelessWidget {
  const _CourseContent({required this.value});
  final LibraryCourseDetail value;

  @override
  Widget build(BuildContext context) {
    final course = value.course;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(
          glyph: Gr8Glyph.bookOpen,
          title: course.title,
          subtitle: course.subtitle,
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _AccessLine(access: course.access),
                if (course.access != LibraryAccess.allowed) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'برای مشاهده درس‌ها، دسترسی معتبر از سرور لازم است.',
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => context.push<void>('/subscriptions'),
                    child: const Text('بررسی اشتراک‌ها'),
                  ),
                ] else ...[
                  if (course.progressPercent != null) ...[
                    const SizedBox(height: 14),
                    _Progress(percent: course.progressPercent!),
                  ],
                  if (value.resume case final resume?) ...[
                    const SizedBox(height: 14),
                    FilledButton(
                      key: const Key('library-resume'),
                      onPressed: () => _openLesson(context, resume),
                      child: const Text('ادامه یادگیری'),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
        if (course.access == LibraryAccess.allowed) ...[
          const SizedBox(height: 20),
          Text('سرفصل‌ها', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          if (value.sections.isEmpty)
            const _Status(
              title: 'سرفصلی در دسترس نیست',
              glyph: Gr8Glyph.bookOpen,
            ),
          for (final section in value.sections) ...[
            _SectionCard(section: section),
            const SizedBox(height: 10),
          ],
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
  const _SectionCard({required this.section});
  final LibrarySection section;

  @override
  State<_SectionCard> createState() => _SectionCardState();
}

class _SectionCardState extends State<_SectionCard> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextButton(
            onPressed: () => setState(() => _expanded = !_expanded),
            child: Row(
              children: [
                Expanded(child: Text(widget.section.title)),
                Text('${widget.section.lessons.length} درس'),
                const SizedBox(width: 8),
                RotatedBox(
                  quarterTurns: _expanded ? 3 : 0,
                  child: const Gr8Icon(Gr8Glyph.chevronLeft, size: 17),
                ),
              ],
            ),
          ),
          if (_expanded)
            for (final lesson in widget.section.lessons) ...[
              const Divider(height: 12),
              _LibraryTile(
                glyph: lesson.access != LibraryAccess.allowed
                    ? Gr8Glyph.lock
                    : lesson.completed == true
                    ? Gr8Glyph.check
                    : lessonGlyph(lesson.kind),
                title: lesson.title,
                subtitle: [
                  _kindLabel(lesson.kind),
                  if (lesson.durationSeconds != null)
                    '${(lesson.durationSeconds! / 60).ceil()} دقیقه',
                  if (lesson.access != LibraryAccess.allowed)
                    _accessLabel(lesson.access),
                ].join(' · '),
                onTap: lesson.access == LibraryAccess.allowed
                    ? () => _openLesson(context, lesson.ref)
                    : null,
              ),
            ],
        ],
      ),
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
              subtitle: _kindLabel(metadata.kind),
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
  });
  final Gr8Glyph glyph;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            _GlyphTile(glyph),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.labelLarge),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            if (onTap != null) const Gr8Icon(Gr8Glyph.chevronLeft, size: 18),
          ],
        ),
      ),
    ),
  );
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
        children: [const Text('پیشرفت دوره'), Text('$percent٪')],
      ),
      const SizedBox(height: 6),
      LinearProgressIndicator(
        value: percent / 100,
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
