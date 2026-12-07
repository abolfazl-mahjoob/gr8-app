import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/learner_destinations.dart';
import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/layouts/gr8_workspace.dart';
import '../../../design_system/tokens/brand_assets.dart';
import '../../../design_system/tokens/brand_colors.dart';
import '../../../design_system/tokens/brand_metrics.dart';
import '../domain/discovery.dart';
import 'discovery_bloc.dart';

class DiscoveryPage extends StatelessWidget {
  const DiscoveryPage({
    required this.source,
    required this.mode,
    this.anchor,
    super.key,
  });

  final DiscoverySource source;
  final DiscoveryMode mode;
  final DiscoveryEntry? anchor;

  @override
  Widget build(BuildContext context) {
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
  Widget build(BuildContext context) => Gr8Workspace(
    title: _title,
    destinations: learnerDestinations(context, _route),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.mode == DiscoveryMode.browse) ...[
          const _HomeHero(),
          const SizedBox(height: 16),
          _DiscoveryLink(
            glyph: Gr8Glyph.compass,
            title: 'مسیرها و سطح‌های یادگیری',
            subtitle: 'از دوره‌های مستقل تا مسیرهای چنددوره‌ای',
            onTap: () => context.go('/paths'),
          ),
          const SizedBox(height: 10),
          _DiscoveryLink(
            glyph: Gr8Glyph.bookOpen,
            title: 'برای یادگیری بعدی',
            subtitle: 'پیشنهاد بر اساس موضوع و سطح انتخابی تو',
            onTap: () => context.go('/recommendations'),
          ),
          const SizedBox(height: 20),
          _SectionHeading(
            title: 'کشف دوره‌ها',
            action: TextButton(
              onPressed: () => context.go('/search'),
              child: const Text('مشاهده همه'),
            ),
          ),
        ] else if (widget.mode == DiscoveryMode.related) ...[
          _BackToSearch(),
          const SizedBox(height: 12),
          _PageHeading(
            glyph: Gr8Glyph.bookOpen,
            title: _title,
            subtitle: widget.anchor?.title ?? '',
          ),
          const SizedBox(height: 16),
        ] else ...[
          _PageHeading(
            glyph: widget.mode == DiscoveryMode.paths
                ? Gr8Glyph.compass
                : widget.mode == DiscoveryMode.recommendations
                ? Gr8Glyph.bookOpen
                : Gr8Glyph.search,
            title: _title,
            subtitle: switch (widget.mode) {
              DiscoveryMode.paths =>
                'موضوعی را پیدا کن و مسیر یادگیری‌ات را انتخاب کن.',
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
        const _Results(),
      ],
    ),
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

class _HomeHero extends StatelessWidget {
  const _HomeHero();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: BrandColors.ink,
        borderRadius: BorderRadius.circular(BrandMetrics.radiusLarge),
        border: Border.all(color: BrandColors.darkLine),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            crossAxisAlignment: CrossAxisAlignment.center,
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
                      'یادگیری‌ات را ادامه بده.',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontSize: constraints.maxWidth >= 600 ? 33 : 24,
                        fontWeight: FontWeight.w700,
                        fontFamily: BrandAssets.enabled
                            ? BrandAssets.displayFamily
                            : null,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'دوره و مسیر آموزشی بعدی‌ات را پیدا کن.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: BrandColors.darkMuted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: BrandColors.accent,
                        foregroundColor: BrandColors.ink,
                      ),
                      onPressed: () => context.go('/search'),
                      child: const Text('کشف دوره‌ها'),
                    ),
                  ],
                ),
              ),
              if (constraints.maxWidth >= 400 &&
                  MediaQuery.textScalerOf(context).scale(16) <= 24) ...[
                const SizedBox(width: 14),
                Container(
                  width: constraints.maxWidth >= 700 ? 112 : 84,
                  height: constraints.maxWidth >= 700 ? 112 : 84,
                  decoration: BoxDecoration(
                    color: BrandColors.darkSurface,
                    border: Border.all(color: BrandColors.darkLine),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Center(
                    child: Gr8Icon(
                      Gr8Glyph.compass,
                      size: 42,
                      color: BrandColors.darkAccent,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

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

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.action});

  final String title;
  final Widget action;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      action,
    ],
  );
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
  Widget build(BuildContext context) =>
      BlocBuilder<DiscoveryBloc, DiscoveryState>(
        builder: (context, state) {
          final bloc = context.read<DiscoveryBloc>();
          switch (state.stage) {
            case DiscoveryStage.prompt:
              return const _DiscoveryStatus(
                glyph: Gr8Glyph.search,
                title: 'از یک موضوع شروع کن',
                description: 'موضوع مورد علاقه‌ات را وارد کن.',
              );
            case DiscoveryStage.loading:
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(28),
                  child: CircularProgressIndicator(),
                ),
              );
            case DiscoveryStage.failed:
              return _DiscoveryStatus(
                glyph: Gr8Glyph.circleAlert,
                title: _error(state.error!),
                description: 'دوباره تلاش کن.',
                action: OutlinedButton(
                  key: const Key('discovery-retry'),
                  onPressed: () => bloc.load(state.query),
                  child: const Text('تلاش دوباره'),
                ),
              );
            case DiscoveryStage.ready:
              if (state.entries.isEmpty) {
                return const _DiscoveryStatus(
                  glyph: Gr8Glyph.search,
                  title: 'نتیجه‌ای پیدا نشد',
                  description: 'موضوع یا فیلترهای دیگری را امتحان کن.',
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
                          (constraints.maxWidth - (columns - 1) * 10) / columns;
                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final entry in state.entries)
                            SizedBox(
                              width: width,
                              child: _EntryCard(entry: entry),
                            ),
                        ],
                      );
                    },
                  ),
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
                          state.pageError == null
                              ? 'مشاهده بیشتر'
                              : 'تلاش دوباره',
                        ),
                      ),
                  ],
                ],
              );
          }
        },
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
