import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/learner_destinations.dart';
import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/layouts/gr8_lazy_rows.dart';
import '../../../design_system/layouts/gr8_workspace.dart';
import '../../../design_system/tokens/brand_colors.dart';
import '../../gamification/presentation/game_components.dart';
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final features = context.read<LearnerFeatures>();
    return Gr8Workspace.slivers(
      title: 'فضای یادگیری',
      destinations: [
        ...learnerDestinations(context, '/library'),
        Gr8Destination(
          label: 'اشتراک‌های من',
          glyph: Gr8Glyph.wallet,
          showInBottomNavigation: false,
          showInSidebar: false,
          onTap: () => context.push<void>('/subscriptions'),
        ),
      ],
      actions: [
        if (features.discovery)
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
          onPressed: features.activity
              ? () => context.go('/activity?section=notifications')
              : null,
        ),
      ],
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            key: const Key('reference-library-content'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: MediaQuery.sizeOf(context).width >= 640 ? 20 : 16,
            children: [
              widget.rewardHeader,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Container(
                    key: const Key('reference-library-heading-icon'),
                    width: 39,
                    height: 39,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Gr8Icon(
                      Gr8Glyph.bookOpen,
                      color: colors.primary,
                      size: 26,
                    ),
                  ),
                  Text(
                    'کتابخانه یادگیری من',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontSize: 24,
                      height: 1.7,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'دسترسی و پیشرفت هر دوره به‌صورت مستقل از حساب دریافت می‌شود.',
                    style: gameMuted(context)?.copyWith(fontSize: 13, height: 1.95),
                  ),
                ],
              ),
              if (features.discovery)
                _LibraryPathEntry(
                  key: const Key('reference-library-paths'),
                  title: 'مسیرها و سطح‌ها',
                  subtitle: 'دیدن مراحل بعدی و بسته‌ها',
                  onTap: () => context.go('/paths'),
                ),
              DecoratedBox(
                key: const Key('reference-library-search'),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                              Gr8Icon(Gr8Glyph.search, color: colors.onSurfaceVariant),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Semantics(
                                  label: 'جست‌وجوی دوره',
                                  child: TextField(
                                    key: const Key('library-query'),
                                    controller: _query,
                                    maxLength: 100,
                                    textInputAction: TextInputAction.search,
                                    onSubmitted: (_) => _submit(),
                                    onChanged: _scheduleSearch,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.onSurface,
                                      fontSize: 12,
                                    ),
                                    decoration: const InputDecoration(
                                      hintText: 'دنبال چه دوره‌ای هستی؟',
                                      counterText: '',
                                      isDense: true,
                                      filled: false,
                                      contentPadding: EdgeInsets.zero,
                                      constraints: BoxConstraints(),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      disabledBorder: InputBorder.none,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Wrap(
                        key: const Key('reference-library-filters'),
                        spacing: 7,
                        runSpacing: 7,
                        children: [
                          for (final filter in LibraryFilter.values)
                            Semantics(
                              selected: _filter == filter,
                              child: OutlinedButton(
                                key: ValueKey('library-filter-${filter.name}'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: _filter == filter
                                      ? colors.primary
                                      : colors.onSurfaceVariant,
                                  backgroundColor: _filter == filter
                                      ? colors.primaryContainer
                                      : colors.surface,
                                  side: BorderSide(
                                    color: _filter == filter
                                        ? const Color(0xFFB5C4E4)
                                        : colors.outlineVariant,
                                  ),
                                  shape: const StadiumBorder(),
                                  minimumSize: Size.zero,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 13,
                                    vertical: 9,
                                  ),
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  textStyle: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    height: 1.75,
                                  ),
                                ),
                                onPressed: () {
                                  if (_filter == filter) return;
                                  setState(() => _filter = filter);
                                  _submit();
                                },
                                child: Text(_filterLabel(filter)),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: MediaQuery.sizeOf(context).width >= 640 ? 20 : 16,
                  ),
                ),
                const _LibraryResults(),
              ],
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
                  if (state.stage == LibraryStage.loading) {
                    return const SliverToBoxAdapter(child: _Loading());
                  }
                  if (state.stage == LibraryStage.failed) {
                    return SliverToBoxAdapter(
                      child: _Status(
                        title: _errorLabel(state.error!),
                        glyph: Gr8Glyph.circleAlert,
                        action: () => bloc.load(state.query),
                      ),
                    );
                  }
                  if (state.courses.isEmpty) {
                    return SliverToBoxAdapter(
                      child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                      child: Column(
                        spacing: 12,
                        children: [
                          Gr8Icon(
                            Gr8Glyph.search,
                            size: 34,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const Text(
                            'دوره‌ای با این فیلتر پیدا نشد.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return SliverMainAxisGroup(
                  slivers: [
                    Gr8LazyRows(
                      key: const Key('reference-library-grid'),
                      itemCount: state.courses.length,
                      expandedOnly: true,
                      twoColumnsAt: 550,
                      spacing: 9,
                      itemBuilder: (context, index) {
                        final course = state.courses[index];
                        return _CourseCard(key: ValueKey(course.ref), course: course);
                      },
                    ),
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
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
                ),
              ),
            ],
          );
        },
      );
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({required this.course, super.key});
  final LibraryCourse course;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final allowed = course.access == LibraryAccess.allowed;
    return GameCard(
      padding: 10,
      radius: 16,
      color: allowed ? null : theme.scaffoldBackgroundColor,
      onTap: () async {
        final bloc = context.read<LibraryListBloc>();
        await context.push<void>(
          '/library-course',
          extra: courseCoverPreview(course),
        );
        if (context.mounted && !bloc.isClosed) {
          await bloc.load(bloc.state.query);
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final large = MediaQuery.textScalerOf(context).scale(16) > 24;
          final copy = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 5,
            children: [
              if (course.categoryLabel != null)
                Text(
                  course.categoryLabel!,
                  style: gameMuted(context)?.copyWith(fontSize: 10),
                ),
              Text(
                course.title,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontSize: 13,
                  height: 1.65,
                ),
              ),
              if (allowed && course.progressPercent != null)
                LinearProgressIndicator(
                  value: course.progressPercent! / 100,
                  minHeight: 7,
                  borderRadius: BorderRadius.circular(100),
                  color: BrandColors.primary,
                  backgroundColor: colors.outlineVariant,
                ),
              Text(
                allowed
                    ? course.progressPercent == null
                          ? 'پیشرفت اعلام نشده'
                          : '${gameNumber(course.progressPercent)}٪ تکمیل شده'
                    : _accessLabel(course.access),
                style: gameMuted(context)?.copyWith(
                  fontSize: 10,
                  color: allowed ? null : colors.onSurface,
                ),
              ),
            ],
          );
          if (large || constraints.maxWidth < 180) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CourseCover(course: course, height: 95, animateCover: true),
                const SizedBox(height: 9),
                copy,
              ],
            );
          }
          return Row(
            children: [
              SizedBox(
                width: 81,
                child: CourseCover(
                  key: ValueKey(('library-cover', course.ref)),
                  course: course,
                  height: 86,
                  animateCover: true,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: copy),
              const SizedBox(width: 10),
              Gr8Icon(
                allowed ? Gr8Glyph.chevronLeft : Gr8Glyph.lock,
                size: 17,
                color: colors.onSurfaceVariant,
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
    this.preview,
    this.canReviewCertificate = false,
    this.rewardHeader = const LibraryRewardHeader(),
    super.key,
  });
  final LibrarySource source;
  final CourseRef course;
  final bool pathOnly;
  final CourseCoverPreview? preview;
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
      loading: !pathOnly && preview?.ref == course
          ? _CoursePresentation(
              preview: preview,
              rewardHeader: rewardHeader,
              canReviewCertificate: canReviewCertificate,
            )
          : null,
      render: (context, value) =>
          pathOnly && value.course.access == LibraryAccess.allowed
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: MediaQuery.sizeOf(context).width >= 640 ? 20 : 16,
              children: [
                rewardHeader,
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
                ),
              ],
            )
          : _CoursePresentation(
              value: value,
              preview: preview,
              rewardHeader: rewardHeader,
              canReviewCertificate: canReviewCertificate,
              animateCover: !pathOnly,
            ),
    ),
  );
}

/// Keep the artwork Hero mounted in the same slot while the server read
/// moves from pending to ready. Only already-visible artwork is previewed.
class _CoursePresentation extends StatelessWidget {
  const _CoursePresentation({
    this.value,
    this.preview,
    required this.rewardHeader,
    required this.canReviewCertificate,
    this.animateCover = true,
  });

  final LibraryCourseDetail? value;
  final CourseCoverPreview? preview;
  final LibraryRewardHeader rewardHeader;
  final bool canReviewCertificate;
  final bool animateCover;

  @override
  Widget build(BuildContext context) {
    final detail = value;
    final gap = MediaQuery.sizeOf(context).width >= 640 ? 20.0 : 16.0;
    return Column(
      spacing: gap,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        rewardHeader,
        Column(
          key: const Key('reference-course-detail'),
          spacing: gap,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _CourseBackButton(),
            if (detail != null)
              CourseCover(
                key: const Key('reference-course-cover'),
                course: detail.course,
                height: 160,
                radius: 20,
                animateCover: animateCover,
              )
            else if (preview != null)
              CourseCover.preview(
                key: const Key('reference-course-cover'),
                preview: preview!,
                height: 160,
              ),
            if (detail == null)
              const _Loading()
            else
              _CourseContent(
                value: detail,
                canReviewCertificate: canReviewCertificate,
              ),
          ],
        ),
      ],
    );
  }
}

class _CourseBackButton extends StatelessWidget {
  const _CourseBackButton();

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: Theme.of(context).colorScheme.primary,
        minimumSize: Size.zero,
        padding: const EdgeInsets.symmetric(vertical: 5),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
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
    final gap = MediaQuery.sizeOf(context).width >= 640 ? 20.0 : 16.0;
    return Column(
      spacing: gap,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          course.title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontSize: 24,
            height: 1.7,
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
                      style: theme.textTheme.labelLarge?.copyWith(height: 1.8),
                    ),
                  ),
                  const SizedBox(width: 8),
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
                FilledButton(
                  style: _detailButtonStyle(),
                  onPressed: () => context.push<void>('/subscriptions'),
                  child: const Text('بررسی اشتراک‌ها'),
                ),
              ],
              if (context.read<LearnerFeatures>().discovery)
                OutlinedButton(
                  style: _detailButtonStyle(),
                  onPressed: () => context.go('/paths'),
                  child: const Wrap(
                    spacing: 8,
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('مشاهده کل مسیر و سطح‌ها'),
                      Gr8Icon(Gr8Glyph.arrowLeft, size: 17),
                    ],
                  ),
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
                  style: _detailButtonStyle(),
                  onPressed: value.resume == null
                      ? null
                      : () => _openLesson(context, value.resume!),
                  icon: const Gr8Icon(Gr8Glyph.play, size: 18),
                  label: const Text('ادامه یادگیری'),
                ),
              ],
            ),
          ),
          _LibraryPathEntry(
            key: const Key('reference-course-path'),
            title: 'مسیر یادگیری تعاملی',
            subtitle: 'قدم‌به‌قدم · درس‌های مجاز حساب',
            iconSize: 26,
            onTap: () => _open(context, '/library-path'),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              'سرفصل‌ها',
              style: theme.textTheme.titleLarge?.copyWith(
                fontSize: 17,
                height: 1.7,
              ),
            ),
          ),
          if (value.sections.isEmpty)
            const _Status(
              title: 'سرفصلی در دسترس نیست',
              glyph: Gr8Glyph.bookOpen,
            ),
          for (final section in value.sections)
            _SectionCard(key: ValueKey(section.id), section: section),
          _LibraryTile(
            title: 'گواهی پایان دوره',
            subtitle: canReviewCertificate
                ? 'بررسی شرایط و دریافت'
                : 'اطلاعات گواهی هنوز در دسترس نیست',
            glyph: Gr8Glyph.graduationCap,
            toneIndex: 3,
            onTap: canReviewCertificate
                ? () => _open(context, '/library-study')
                : null,
          ),
          GameCard(
            radius: 16,
            padding: 15,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 3, bottom: 7),
                  child: Text(
                    'منابع و لینک‌های درس',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 16,
                      height: 1.7,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  'لینک واقعی فقط پس از دریافت محتوای مجاز از سرور.',
                  style: gameMuted(
                    context,
                  )?.copyWith(fontSize: 13, height: 1.95),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

ButtonStyle _detailButtonStyle() => const ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size(0, 44)),
  padding: WidgetStatePropertyAll(
    EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  ),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  textStyle: WidgetStatePropertyAll(
    TextStyle(fontSize: 13, fontWeight: FontWeight.w700, height: 1.55),
  ),
);

class _LibraryPathEntry extends StatelessWidget {
  const _LibraryPathEntry({
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.iconSize = 20,
    super.key,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      color: colors.primaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: const BorderSide(color: Color(0xFFB5C4E4)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              Container(
                width: 39,
                height: 39,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Gr8Icon(
                  Gr8Glyph.compass,
                  size: iconSize,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontSize: 14,
                        height: 1.6,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: gameMuted(context)?.copyWith(fontSize: 10),
                    ),
                  ],
                ),
              ),
              Gr8Icon(Gr8Glyph.chevronLeft, color: colors.onSurface),
            ],
          ),
        ),
      ),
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
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return GameCard(
      radius: 16,
      padding: 15,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Semantics(
            expanded: _expanded,
            child: TextButton(
              key: ValueKey('section-toggle-${widget.section.id}'),
              onPressed: () => setState(() => _expanded = !_expanded),
              style: TextButton.styleFrom(
                foregroundColor: colors.onSurface,
                minimumSize: Size.zero,
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _expanded ? Icons.arrow_drop_down : Icons.arrow_left,
                    size: 16,
                    color: colors.onSurface,
                  ),
                  Expanded(
                    child: Text(
                      '${widget.section.title} · '
                      '${gameNumber(widget.section.lessons.length)} درس',
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(5, 13, 5, 5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, lesson)
                      in widget.section.lessons.indexed) ...[
                    if (index > 0)
                      Divider(height: 1, color: colors.outlineVariant),
                    _LibraryTile(
                      glyph: lesson.access != LibraryAccess.allowed
                          ? Gr8Glyph.lock
                          : _detailLessonGlyph(lesson.kind),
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
            ),
        ],
      ),
    );
  }
}

Gr8Glyph _detailLessonGlyph(LessonKind kind) => switch (kind) {
  LessonKind.video => Gr8Glyph.video,
  LessonKind.audio => Gr8Glyph.headphones,
  LessonKind.document || LessonKind.text => Gr8Glyph.bookOpen,
  LessonKind.assessment => Gr8Glyph.check,
  LessonKind.live => Gr8Glyph.video,
  LessonKind.other => Gr8Glyph.wallet,
};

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
  const _LibraryDetailShell({
    required this.title,
    required this.render,
    this.loading,
  });
  final String title;
  final Widget? loading;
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
        if (state.stage == LibraryStage.loading) {
          return loading ?? const _Loading();
        }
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
    this.embedded = false,
    this.completed = false,
    this.toneIndex = 0,
  });
  final Gr8Glyph glyph;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool embedded;
  final bool completed;
  final int toneIndex;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final warm = toneIndex == 2 || toneIndex == 3;
    final content = Row(
      children: [
        Container(
          width: 39,
          height: 39,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: warm ? const Color(0xFFFFF6D8) : colors.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Gr8Icon(
            glyph,
            color: warm ? const Color(0xFF795300) : colors.primary,
            size: embedded ? 19 : 20,
          ),
        ),
        SizedBox(width: embedded ? 9 : 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 3,
            children: [
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(fontSize: 12, height: 1.75),
              ),
              Text(subtitle, style: gameMuted(context)?.copyWith(fontSize: 10)),
            ],
          ),
        ),
        SizedBox(width: embedded ? 9 : 10),
        Gr8Icon(
          completed
              ? Gr8Glyph.check
              : embedded && onTap == null
              ? Gr8Glyph.lock
              : Gr8Glyph.chevronLeft,
          color: completed ? colors.primary : colors.onSurfaceVariant,
          size: embedded ? 17 : 20,
        ),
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
    return GameCard(radius: 16, padding: 11, onTap: onTap, child: content);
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
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = Theme.of(
      context,
    ).textTheme.labelLarge?.copyWith(fontSize: 12);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 7,
          children: [
            Text('پیشرفت دوره', style: style),
            Text('${gameNumber(percent)}٪', style: style),
          ],
        ),
        LinearProgressIndicator(
          key: const Key('reference-course-progress-bar'),
          value: percent / 100,
          minHeight: 7,
          borderRadius: BorderRadius.circular(100),
          color: BrandColors.primary,
          backgroundColor: colors.outlineVariant,
          semanticsLabel: 'پیشرفت دوره',
        ),
      ],
    );
  }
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
