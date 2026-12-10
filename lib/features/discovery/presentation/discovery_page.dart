import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/learner_destinations.dart';
import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/layouts/gr8_lazy_rows.dart';
import '../../../design_system/layouts/gr8_workspace.dart';
import '../../../design_system/tokens/brand_colors.dart';
import '../../gamification/presentation/game_components.dart';
import '../../auth/domain/identity.dart';
import '../../communication/domain/activity.dart';
import '../../library/domain/library.dart';
import '../domain/discovery.dart';
import 'discovery_bloc.dart';
import 'learning_home_page.dart';

class DiscoveryPage extends StatelessWidget {
  const DiscoveryPage({
    required this.source,
    required this.mode,
    this.anchor,
    this.library,
    this.activity,
    this.currentIdentity,
    this.identityChanges,
    super.key,
  });

  final DiscoverySource source;
  final DiscoveryMode mode;
  final DiscoveryEntry? anchor;
  final LibrarySource? library;
  final ActivityAccess? activity;
  final SessionIdentity? Function()? currentIdentity;
  final Stream<void>? identityChanges;

  @override
  Widget build(BuildContext context) {
    if (mode == DiscoveryMode.browse) {
      return LearningHomePage(
        library: library,
        activity: activity,
        currentIdentity: currentIdentity,
        identityChanges: identityChanges,
      );
    }
    final query = DiscoveryQuery(
      mode: mode,
      kind: mode == DiscoveryMode.paths
          ? DiscoveryKind.path
          : DiscoveryKind.course,
      anchor: anchor?.reference,
    );
    return BlocProvider(
      create: (_) => DiscoveryBloc(source, query)..load(query),
      child: _DiscoveryScreen(mode: mode, anchor: anchor),
    );
  }
}

class _DiscoveryScreen extends StatefulWidget {
  const _DiscoveryScreen({required this.mode, this.anchor});

  final DiscoveryMode mode;
  final DiscoveryEntry? anchor;

  @override
  State<_DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<_DiscoveryScreen> {
  final _term = TextEditingController();
  DiscoveryKind _kind = DiscoveryKind.course;
  DiscoveryLevel _level = DiscoveryLevel.any;

  @override
  void initState() {
    super.initState();
    if (widget.mode == DiscoveryMode.paths) _kind = DiscoveryKind.path;
  }

  @override
  void dispose() {
    _term.dispose();
    super.dispose();
  }

  void _submit() => context.read<DiscoveryBloc>().load(
    DiscoveryQuery(
      mode: widget.mode,
      kind: _kind,
      term: _term.text.trim(),
      level: _kind == DiscoveryKind.course ? _level : DiscoveryLevel.any,
    ),
  );

  String get _route => switch (widget.mode) {
    DiscoveryMode.browse => '/home',
    DiscoveryMode.search => '/search',
    DiscoveryMode.paths => '/paths',
    DiscoveryMode.recommendations => '/recommendations',
    DiscoveryMode.related => '/search',
  };

  String get _title => switch (widget.mode) {
    DiscoveryMode.browse => 'فضای یادگیری',
    DiscoveryMode.search => 'جست‌وجو',
    DiscoveryMode.paths => 'مسیرهای یادگیری',
    DiscoveryMode.recommendations => 'پیشنهادهای آموزشی',
    DiscoveryMode.related => 'دوره‌های مشابه',
  };

  @override
  Widget build(BuildContext context) => Gr8Workspace.slivers(
    title: _title,
    destinations: learnerDestinations(context, _route),
    slivers: [
      SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.mode == DiscoveryMode.related) ...[
              _BackToSearch(),
              const SizedBox(height: 12),
              _PageHeading(
                glyph: Gr8Glyph.bookOpen,
                title: _title,
                subtitle: widget.anchor?.title ?? '',
              ),
              const SizedBox(height: 16),
            ] else ...[
              if (widget.mode == DiscoveryMode.paths)
                const _PathHero()
              else
                _PageHeading(
                  glyph: widget.mode == DiscoveryMode.paths
                      ? Gr8Glyph.compass
                      : widget.mode == DiscoveryMode.recommendations
                      ? Gr8Glyph.bookOpen
                      : Gr8Glyph.search,
                  title: _title,
                  subtitle: switch (widget.mode) {
                    DiscoveryMode.paths =>
                      'از یک مهارت تا مجموعه‌ای از دوره‌های به‌هم‌پیوسته؛ با پیشرفت مستقل هر دوره.',
                    DiscoveryMode.recommendations =>
                      'موضوع و سطح را انتخاب کن؛ پیشنهادها بر همین انتخاب‌ها استوارند.',
                    _ => 'دوره، مدرس یا مسیر آموزشی مورد نظرت را پیدا کن.',
                  },
                ),
              const SizedBox(height: 14),
              if (widget.mode == DiscoveryMode.search)
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                          for (final kind in DiscoveryKind.values)
                            ChoiceChip(
                              key: ValueKey('discovery-kind-${kind.name}'),
                              label: Text(
                                _kindLabel(kind),
                                style: Theme.of(context).textTheme.labelLarge,
                              ),
                              selected: _kind == kind,
                              showCheckmark: false,
                              onSelected: (selected) {
                                if (!selected || kind == _kind) return;
                                setState(() {
                                  _kind = kind;
                                  _level = DiscoveryLevel.any;
                                });
                                _submit();
                              },
                            ),
                        ],
                      ),
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('discovery-query'),
                      controller: _term,
                      maxLength: 100,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        prefixIcon: const Gr8Icon(Gr8Glyph.search),
                        labelText: 'موضوع یا عنوان',
                        hintText: widget.mode == DiscoveryMode.paths
                            ? 'دنبال چه مسیری هستی؟'
                            : 'دنبال چه دوره‌ای هستی؟',
                        counterText: '',
                        suffixIcon: IconButton(
                          tooltip: 'پاک کردن جست‌وجو',
                          onPressed: () {
                            _term.clear();
                            _submit();
                          },
                          icon: const Gr8Icon(Gr8Glyph.x),
                        ),
                      ),
                    ),
                    if (_kind == DiscoveryKind.course) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 7,
                        runSpacing: 6,
                        children: [
                          for (final level in DiscoveryLevel.values)
                            ChoiceChip(
                              key: ValueKey('discovery-level-${level.name}'),
                              label: Text(
                                _levelLabel(level),
                                style: Theme.of(context).textTheme.labelLarge,
                              ),
                              selected: _level == level,
                              showCheckmark: false,
                              onSelected: (selected) {
                                if (!selected || _level == level) return;
                                setState(() => _level = level);
                                _submit();
                              },
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),
                    FilledButton(
                      key: const Key('discovery-submit'),
                      onPressed: _submit,
                      child: Text(
                        widget.mode == DiscoveryMode.recommendations
                            ? 'دریافت پیشنهادها'
                            : 'جست‌وجو',
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                  const SizedBox(height: 10),
                ],
              ),
            ),
            const _Results(),
          ],
        );
      }

      String _kindLabel(DiscoveryKind kind) => switch (kind) {
        DiscoveryKind.course => 'دوره‌ها',
        DiscoveryKind.instructor => 'مدرس‌ها',
        DiscoveryKind.path => 'مسیرها',
      };

      String _levelLabel(DiscoveryLevel level) => switch (level) {
        DiscoveryLevel.any => 'همه سطح‌ها',
        DiscoveryLevel.beginner => 'مقدماتی',
        DiscoveryLevel.intermediate => 'متوسط',
        DiscoveryLevel.advanced => 'پیشرفته',
      };

      class _PageHeading extends StatelessWidget {
        const _PageHeading({
          required this.glyph,
          required this.title,
          required this.subtitle,
        });

        final Gr8Glyph glyph;
        final String title;
        final String subtitle;

        @override
        Widget build(BuildContext context) {
          final theme = Theme.of(context);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _GlyphTile(glyph: glyph),
              const SizedBox(height: 8),
              Text(
                title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          );
        }
      }

      class _GlyphTile extends StatelessWidget {
        const _GlyphTile({required this.glyph});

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
              dimension: 48,
              child: Center(child: Gr8Icon(glyph, color: colors.primary, size: 24)),
            ),
          );
        }
      }

      class _DiscoveryLink extends StatelessWidget {
        const _DiscoveryLink({
          required this.glyph,
          required this.title,
          required this.subtitle,
          required this.onTap,
        });

        final Gr8Glyph glyph;
        final String title;
        final String subtitle;
        final VoidCallback onTap;

        @override
        Widget build(BuildContext context) => Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Row(
                children: [
                  _GlyphTile(glyph: glyph),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: Theme.of(context).textTheme.labelLarge),
                        Text(
                          subtitle,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Gr8Icon(Gr8Glyph.chevronLeft, size: 18),
                ],
              ),
            ),
          ),
        );
      }

      String _error(DiscoveryError error) => switch (error) {
        DiscoveryError.unavailable => 'دسترسی به کاتالوگ فعلاً برقرار نیست.',
        DiscoveryError.denied => 'دسترسی به این محتوا مجاز نیست.',
        DiscoveryError.rateLimited => 'درخواست‌ها زیاد است. کمی بعد تلاش کن.',
        DiscoveryError.invalidResponse => 'پاسخ کاتالوگ قابل استفاده نیست.',
      };

      class _Results extends StatelessWidget {
        const _Results();

        @override
        Widget build(
          BuildContext context,
        ) => BlocBuilder<DiscoveryBloc, DiscoveryState>(
          builder: (context, state) {
            final bloc = context.read<DiscoveryBloc>();
            switch (state.stage) {
              case DiscoveryStage.prompt:
                return const SliverToBoxAdapter(
                  child: _DiscoveryStatus(
                    glyph: Gr8Glyph.search,
                    title: 'از یک موضوع شروع کن',
                    description: 'موضوع مورد علاقه‌ات را وارد کن.',
                  ),
                );
              case DiscoveryStage.loading:
                return const SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                );
              case DiscoveryStage.failed:
                return SliverToBoxAdapter(
                  child: _DiscoveryStatus(
                    glyph: Gr8Glyph.circleAlert,
                    title: _error(state.error!),
                    description: 'دوباره تلاش کن.',
                    action: OutlinedButton(
                      key: const Key('discovery-retry'),
                      onPressed: () => bloc.load(state.query),
                      child: const Text('تلاش دوباره'),
                    ),
                  ),
                );
              case DiscoveryStage.ready:
                if (state.entries.isEmpty) {
                  return const SliverToBoxAdapter(
                    child: _DiscoveryStatus(
                      glyph: Gr8Glyph.search,
                      title: 'نتیجه‌ای پیدا نشد',
                      description: 'موضوع یا فیلترهای دیگری را امتحان کن.',
                    ),
                  );
                }
                return SliverMainAxisGroup(
                  slivers: [
                    if (state.query.mode == DiscoveryMode.paths)
                      SliverToBoxAdapter(child: _PathResults(entries: state.entries))
                    else
                      Gr8LazyRows(
                        itemCount: state.entries.length,
                        twoColumnsAt: 700,
                        itemBuilder: (context, index) =>
                            _EntryCard(entry: state.entries[index]),
                      ),
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                    if (state.pageError case final error?) ...[
                      const SizedBox(height: 10),
                      Text(_error(error)),
                    ],
                    if (state.nextCursor != null) ...[
                      const SizedBox(height: 12),
                      if (state.loadingMore)
                        const LinearProgressIndicator()
                      else
                        OutlinedButton(
                          key: const Key('discovery-next'),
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
      }
    },
  );
}

class _PathHero extends StatelessWidget {
  const _PathHero();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final small = width <= 359;
    final headingSize = (width * .03).clamp(23.0, 34.0).toDouble();
    return GameCard(
      key: const Key('reference-track-hero'),
      radius: 16,
      padding: 18,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'برنامه شخصی · مسیر مرحله‌ای',
                  style: gameMuted(context)?.copyWith(fontSize: 10),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text(
                    'مسیرهای یادگیری',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontSize: headingSize,
                      height: 1.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  'از یک مهارت تا مجموعه‌ای از دوره‌های به‌هم‌پیوسته؛ '
                  'با پیشرفت مستقل هر دوره.',
                  style: gameMuted(context)?.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            key: const Key('reference-track-emblem'),
            width: small ? 44 : 60,
            height: small ? 44 : 60,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: Gr8Icon(
              Gr8Glyph.compass,
              size: small ? 24 : 34,
              color: colors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PathResults extends StatefulWidget {
  const _PathResults({required this.entries});

  final List<DiscoveryEntry> entries;

  @override
  State<_PathResults> createState() => _PathResultsState();
}

class _PathResultsState extends State<_PathResults> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final matches = widget.entries.where((entry) => entry.id == _selected);
    final selected = matches.isEmpty ? widget.entries.first : matches.first;
    final path = selected.path;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final gap = width >= 640 ? 20.0 : 16.0;
    final nextId = path?.nextStageId;
    final next = path?.stages.where((stage) => stage.id == nextId);
    final nextStage = next == null || next.isEmpty ? null : next.first;
    final allDone =
        path != null &&
        path.stages.isNotEmpty &&
        path.completedStages == path.stages.length &&
        path.progressPercent == 100;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (final entry in widget.entries)
              Semantics(
                selected: entry.id == selected.id,
                child: OutlinedButton(
                  key: ValueKey('path-${entry.id}'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: entry.id == selected.id
                        ? colors.primaryContainer
                        : colors.surface,
                    foregroundColor: entry.id == selected.id
                        ? colors.primary
                        : colors.onSurfaceVariant,
                    side: BorderSide(
                      color: entry.id == selected.id
                          ? const Color(0xFFB5C4E4)
                          : colors.outlineVariant,
                    ),
                    shape: const StadiumBorder(),
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(
                      vertical: 9,
                      horizontal: 13,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () => setState(() => _selected = entry.id),
                  child: Text(entry.title),
                ),
              ),
          ],
        ),
        GameCard(
          key: const Key('reference-track-overview'),
          radius: 21,
          padding: width <= 600 ? 12 : 15,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(
                selected.title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 19,
                  height: 1.65,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                selected.summary,
                style: gameMuted(context)?.copyWith(fontSize: 13),
              ),
              if (path != null) ...[
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 7,
                  children: [
                    Text(
                      path.progressPercent == null
                          ? 'پیشرفت اعلام نشده'
                          : '${gameNumber(path.progressPercent)}٪ پیشرفت مسیر',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colors.primary,
                        fontSize: 10,
                      ),
                    ),
                    if (path.completedStages != null)
                      Text(
                        '${gameNumber(path.completedStages)} از '
                        '${gameNumber(path.stages.length)} دوره',
                        style: gameMuted(context)?.copyWith(fontSize: 10),
                      ),
                  ],
                ),
                if (path.progressPercent case final progress?)
                  _TrackProgress(
                    key: const Key('reference-track-progress'),
                    progress: progress,
                    label: 'پیشرفت مسیر',
                  ),
              ],
              if (nextStage != null)
                _TrackNext(stage: nextStage)
              else if (allDone)
                Row(
                  children: [
                    Gr8Icon(Gr8Glyph.check, size: 18, color: colors.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'تمام مراحل این مسیر کامل شده‌اند.',
                        style: TextStyle(color: colors.primary),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        if (path == null)
          const Text('ترتیب مراحل این مسیر هنوز از کاتالوگ دریافت نشده است.')
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, stage) in path.stages.indexed) ...[
                  _PathStageCard(
                    stage: stage,
                    next: stage.id == path.nextStageId,
                  ),
                  if (index < path.stages.length - 1)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(start: 36),
                        child: Container(
                          key: ValueKey('track-connector-${stage.id}'),
                          width: 3,
                          height: 24,
                          color: colors.outlineVariant,
                        ),
                      ),
                    ),
                ],
                if (path.stages.isEmpty) const Text('مرحله‌ای در دسترس نیست'),
              ],
            ),
          ),
        Text(
          'دسترسی مالی و پیش‌نیاز آموزشی مستقل‌اند؛ '
          'دسترسی واقعی هنگام ورود به دوره بررسی می‌شود.',
          style: gameMuted(context)?.copyWith(fontSize: 10),
        ),
      ],
    );
  }
}

bool _stageOpen(DiscoveryPathStage stage) =>
    stage.hasFinancialAccess == true && stage.prerequisitesMet == true;

void _openPathCourse(BuildContext context, DiscoveryPathStage stage) {
  final reference = stage.courseReference;
  if (reference == null) return;
  // A path stage only links to the existing revalidated catalog preview.
  // Financial or educational metadata never opens a protected lesson.
  context.push<void>(
    '/course-preview',
    extra: DiscoveryEntry(
      id: stage.courseId,
      kind: DiscoveryKind.course,
      title: stage.title,
      summary: stage.label,
      reference: reference,
    ),
  );
}

ButtonStyle _trackActionStyle() => const ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size(0, 44)),
  padding: WidgetStatePropertyAll(
    EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  ),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  textStyle: WidgetStatePropertyAll(
    TextStyle(fontSize: 13, fontWeight: FontWeight.w700, height: 1.6),
  ),
);

class _TrackProgress extends StatelessWidget {
  const _TrackProgress({
    required this.progress,
    required this.label,
    super.key,
  });

  final int progress;
  final String label;

  @override
  Widget build(BuildContext context) => LinearProgressIndicator(
    value: progress / 100,
    minHeight: 7,
    borderRadius: BorderRadius.circular(100),
    color: BrandColors.primary,
    backgroundColor: Theme.of(context).colorScheme.outlineVariant,
    semanticsLabel: label,
  );
}

class _TrackNext extends StatelessWidget {
  const _TrackNext({required this.stage});

  final DiscoveryPathStage stage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final open = _stageOpen(stage);
    return DecoratedBox(
      key: const Key('reference-track-next'),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stack =
                constraints.maxWidth < 300 ||
                MediaQuery.textScalerOf(context).scale(16) > 24;
            final button = OutlinedButton(
              key: const Key('reference-track-next-action'),
              style: _trackActionStyle(),
              onPressed: stage.courseReference == null
                  ? null
                  : () => _openPathCourse(context, stage),
              child: Text(open ? 'ادامه' : 'شرایط دسترسی'),
            );
            final description = Row(
              children: [
                Gr8Icon(open ? Gr8Glyph.play : Gr8Glyph.lock, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    spacing: 4,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ایستگاه بعدی', style: gameMuted(context)),
                      Text(stage.title, style: theme.textTheme.labelLarge),
                    ],
                  ),
                ),
              ],
            );
            return stack
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: [description, button],
                  )
                : Row(
                    children: [
                      Expanded(child: description),
                      const SizedBox(width: 8),
                      button,
                    ],
                  );
          },
        ),
      ),
    );
  }
}

class _PathStageCard extends StatelessWidget {
  const _PathStageCard({required this.stage, required this.next});

  final DiscoveryPathStage stage;
  final bool next;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final open = _stageOpen(stage);
    final done = stage.progressPercent == 100;
    final knownLocked =
        stage.hasFinancialAccess == false || stage.prerequisitesMet == false;
    final muted = gameMuted(context)?.copyWith(fontSize: 10);
    final buttonLabel = done
        ? 'مرور دوره'
        : open
        ? 'ورود به دوره'
        : stage.hasFinancialAccess == true && knownLocked
        ? 'مشاهده پیش‌نیاز'
        : 'جزئیات دوره';
    final action = stage.courseReference == null
        ? null
        : () => _openPathCourse(context, stage);
    final button = open
        ? FilledButton(
            key: ValueKey('path-stage-${stage.id}'),
            style: _trackActionStyle(),
            onPressed: action,
            child: Text(buttonLabel),
          )
        : OutlinedButton(
            key: ValueKey('path-stage-${stage.id}'),
            style: _trackActionStyle(),
            onPressed: action,
            child: Text(buttonLabel),
          );
    return DecoratedBox(
      key: ValueKey('reference-track-stage-${stage.id}'),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: next ? colors.primary : colors.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              key: ValueKey('reference-track-node-${stage.id}'),
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: done
                    ? colors.primaryContainer
                    : open
                    ? BrandColors.primary
                    : theme.scaffoldBackgroundColor,
                shape: BoxShape.circle,
                border: Border.all(
                  width: 2,
                  color: done || open ? colors.primary : colors.outlineVariant,
                ),
              ),
              child: Gr8Icon(
                done
                    ? Gr8Glyph.check
                    : open
                    ? Gr8Glyph.play
                    : knownLocked
                    ? Gr8Glyph.lock
                    : Gr8Glyph.info,
                size: 25,
                color: done
                    ? colors.primary
                    : open
                    ? BrandColors.onPrimary
                    : colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  Text(
                    stage.lessonCount == null
                        ? stage.label
                        : '${stage.label} · ${gameNumber(stage.lessonCount)} درس',
                    style: muted,
                  ),
                  Text(
                    stage.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 15,
                      height: 1.7,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (stage.hasFinancialAccess case final access?)
                        _StageStatus(
                          glyph: access ? Gr8Glyph.check : Gr8Glyph.wallet,
                          label: access ? 'دسترسی مالی فعال' : 'نیاز به خرید',
                        ),
                      if (stage.prerequisitesMet case final met?)
                        _StageStatus(
                          glyph: met ? Gr8Glyph.check : Gr8Glyph.lock,
                          label: met ? 'پیش‌نیاز تکمیل' : 'پیش‌نیاز ناتمام',
                        ),
                    ],
                  ),
                  if (stage.progressPercent case final progress?) ...[
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 7,
                      children: [
                        Text('${gameNumber(progress)}٪ تکمیل', style: muted),
                        Text(
                          done
                              ? 'تکمیل‌شده'
                              : open
                              ? 'آماده یادگیری'
                              : knownLocked
                              ? 'قفل'
                              : 'دسترسی نامشخص',
                          style: muted,
                        ),
                      ],
                    ),
                    _TrackProgress(
                      key: ValueKey('reference-track-bar-${stage.id}'),
                      progress: progress,
                      label: 'پیشرفت ${stage.title}',
                    ),
                  ],
                  button,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StageStatus extends StatelessWidget {
  const _StageStatus({required this.glyph, required this.label});

  final Gr8Glyph glyph;
  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).scaffoldBackgroundColor,
      borderRadius: BorderRadius.circular(9),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 7),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Gr8Icon(glyph, size: 15),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontSize: 11),
            ),
          ),
        ],
      ),
    ),
  );
}

class _DiscoveryStatus extends StatelessWidget {
  const _DiscoveryStatus({
    required this.glyph,
    required this.title,
    required this.description,
    this.action,
  });

  final Gr8Glyph glyph;
  final String title;
  final String description;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          _GlyphTile(glyph: glyph),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(description, textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    ),
  );
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry});

  final DiscoveryEntry entry;

  Gr8Glyph get _glyph => switch (entry.kind) {
    DiscoveryKind.course => Gr8Glyph.bookOpen,
    DiscoveryKind.path => Gr8Glyph.compass,
    DiscoveryKind.instructor => Gr8Glyph.user,
  };

  Future<void> _open(BuildContext context) async {
    if (entry.kind == DiscoveryKind.course && entry.reference != null) {
      await context.push<void>('/course-preview', extra: entry);
      return;
    }
    await showDialog<void>(
      context: context,
      useRootNavigator: false,
      builder: (context) => AlertDialog(
        title: Text(entry.title),
        content: SingleChildScrollView(child: Text(entry.summary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('بستن'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _GlyphTile(glyph: _glyph),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (entry.category != null)
                      Text(
                        entry.category!,
                        style: muted?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    Text(entry.title, style: theme.textTheme.labelLarge),
                    if (entry.summary.isNotEmpty)
                      Text(entry.summary, style: muted),
                    if (entry.instructor != null ||
                        entry.durationMinutes != null ||
                        entry.lessonCount != null) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        children: [
                          if (entry.instructor != null)
                            Text(entry.instructor!, style: muted),
                          if (entry.durationMinutes != null)
                            Text(
                              '${entry.durationMinutes} دقیقه',
                              style: muted,
                            ),
                          if (entry.lessonCount != null)
                            Text('${entry.lessonCount} درس', style: muted),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Gr8Icon(Gr8Glyph.chevronLeft, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _BackToSearch extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton(
      onPressed: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/search');
        }
      },
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Gr8Icon(Gr8Glyph.arrowRight, size: 17),
          SizedBox(width: 8),
          Flexible(child: Text('بازگشت')),
        ],
      ),
    ),
  );
}

class DiscoveryCoursePage extends StatelessWidget {
  const DiscoveryCoursePage({
    required this.source,
    required this.selected,
    super.key,
  });

  final DiscoverySource source;
  final DiscoveryEntry selected;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => DiscoveryDetailBloc(source, selected)..load(),
    child: Gr8Workspace(
      title: 'جزئیات دوره',
      destinations: learnerDestinations(context, '/search'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _BackToSearch(),
          const SizedBox(height: 10),
          BlocBuilder<DiscoveryDetailBloc, DiscoveryDetailState>(
            builder: (context, state) {
              if (state.stage == DiscoveryStage.loading) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(28),
                    child: CircularProgressIndicator(),
                  ),
                );
              }
              final detail = state.detail;
              if (detail == null) {
                return _DiscoveryStatus(
                  glyph: Gr8Glyph.circleAlert,
                  title: _error(state.error ?? DiscoveryError.invalidResponse),
                  description: 'جزئیات دوره از کاتالوگ دریافت می‌شود.',
                  action: OutlinedButton(
                    onPressed: context.read<DiscoveryDetailBloc>().load,
                    child: const Text('تلاش دوباره'),
                  ),
                );
              }
              final entry = detail.entry;
              final theme = Theme.of(context);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PageHeading(
                    glyph: Gr8Glyph.bookOpen,
                    title: entry.title,
                    subtitle: entry.summary,
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'درباره دوره',
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(detail.description),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 14,
                            runSpacing: 6,
                            children: [
                              if (entry.category != null) Text(entry.category!),
                              if (entry.instructor != null)
                                Text(entry.instructor!),
                              if (entry.durationMinutes != null)
                                Text('${entry.durationMinutes} دقیقه'),
                              if (entry.lessonCount != null)
                                Text('${entry.lessonCount} درس'),
                            ],
                          ),
                          if (detail.goals.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            Text(
                              'هدف‌های یادگیری',
                              style: theme.textTheme.titleLarge,
                            ),
                            for (final goal in detail.goals)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text('• $goal'),
                              ),
                          ],
                          if (detail.prerequisites.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            Text(
                              'پیش‌نیازها',
                              style: theme.textTheme.titleLarge,
                            ),
                            for (final prerequisite in detail.prerequisites)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(prerequisite),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _DiscoveryLink(
                    glyph: Gr8Glyph.bookOpen,
                    title: 'دوره‌های مشابه',
                    subtitle: 'پیشنهادهای مرتبط با همین دوره',
                    onTap: () => context.push<void>('/related', extra: entry),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}
