import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/learner_destinations.dart';
import '../../../core/security/learner_lifecycle.dart';
import '../../../design_system/components/gr8_brand_mark.dart';
import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/theme/brand_theme_control.dart';
import '../../assessment/domain/assessment.dart';
import '../../assessment/presentation/assessment_bloc.dart';
import '../../assessment/presentation/assessment_page.dart';
import '../../learning/domain/learning.dart';
import '../../learning/presentation/learning_bloc.dart';
import '../../documents/domain/document.dart';
import '../../documents/presentation/reader_bloc.dart';
import '../../documents/presentation/reader_page.dart';
import '../../live/presentation/live_page.dart';
import '../../player/data/media_kit_engine.dart';
import '../../player/domain/video_playback.dart';
import '../../player/presentation/playback_bloc.dart';
import '../../player/presentation/player_page.dart';
import '../domain/library.dart';
import '../domain/library_validation.dart';
import 'library_bloc.dart';
import 'lesson_support.dart';

Gr8Glyph lessonGlyph(LessonKind kind) => switch (kind) {
  LessonKind.video => Gr8Glyph.play,
  LessonKind.audio => Gr8Glyph.headphones,
  LessonKind.document => Gr8Glyph.fileText,
  LessonKind.text => Gr8Glyph.bookOpen,
  LessonKind.assessment => Gr8Glyph.note,
  LessonKind.live => Gr8Glyph.monitorSmartphone,
  LessonKind.other => Gr8Glyph.library,
};

String lessonKindLabel(LessonKind kind) => switch (kind) {
  LessonKind.video => 'ویدیو',
  LessonKind.audio => 'پادکست',
  LessonKind.document => 'جزوه / سند',
  LessonKind.text => 'متن',
  LessonKind.assessment => 'آزمون',
  LessonKind.live => 'کلاس زنده',
  LessonKind.other => 'درس',
};

/// One course route; the selected lesson owns a single protected content
/// session. Presentation switching does not create another player/reader.
class CourseWorkspacePage extends StatelessWidget {
  const CourseWorkspacePage({
    required this.library,
    required this.course,
    this.initialLesson,
    this.video,
    this.audio,
    this.documents,
    this.learning,
    this.assessment,
    this.live,
    super.key,
  });

  final LibrarySource library;
  final CourseRef course;
  final LessonRef? initialLesson;
  final MediaPlaybackAccess? video;
  final MediaPlaybackAccess? audio;
  final DocumentAccess? documents;
  final LearningAccess? learning;
  final AssessmentAccess? assessment;
  final LiveClient? live;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LibraryLoadBloc<LibraryCourseDetail>(
      () async => LibraryValidation.courseDetail(
        course,
        await library.readCourse(course),
      ),
    )..load(),
    child:
        BlocBuilder<
          LibraryLoadBloc<LibraryCourseDetail>,
          LibraryLoadState<LibraryCourseDetail>
        >(
          builder: (context, state) {
            final data = state.value;
            if (state.stage == LibraryStage.ready &&
                data != null &&
                data.course.access == LibraryAccess.allowed) {
              return _Workspace(
                key: ValueKey(course),
                data: data,
                initialLesson: initialLesson,
                library: library,
                video: video,
                audio: audio,
                documents: documents,
                learning: learning,
                assessment: assessment,
                live: live,
              );
            }
            return Scaffold(
              appBar: AppBar(title: const Text('دوره آموزشی')),
              body: Center(
                child: state.stage == LibraryStage.loading
                    ? const CircularProgressIndicator()
                    : Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Gr8Icon(Gr8Glyph.lock, size: 34),
                            const SizedBox(height: 10),
                            Text(
                              data?.course.access == LibraryAccess.expired
                                  ? 'دسترسی منقضی شده'
                                  : data?.course.access == LibraryAccess.denied
                                  ? 'دسترسی محدود'
                                  : 'ارتباط با دوره برقرار نیست.',
                            ),
                            OutlinedButton(
                              onPressed: context
                                  .read<LibraryLoadBloc<LibraryCourseDetail>>()
                                  .load,
                              child: const Text('تلاش دوباره'),
                            ),
                            if (data != null)
                              TextButton(
                                onPressed: () =>
                                    context.push<void>('/subscriptions'),
                                child: const Text('بررسی اشتراک‌ها'),
                              ),
                          ],
                        ),
                      ),
              ),
            );
          },
        ),
  );
}

class _Workspace extends StatefulWidget {
  const _Workspace({
    required this.data,
    required this.library,
    this.initialLesson,
    this.video,
    this.audio,
    this.documents,
    this.learning,
    this.assessment,
    this.live,
    super.key,
  });
  final LibraryCourseDetail data;
  final LibrarySource library;
  final LessonRef? initialLesson;
  final MediaPlaybackAccess? video;
  final MediaPlaybackAccess? audio;
  final DocumentAccess? documents;
  final LearningAccess? learning;
  final AssessmentAccess? assessment;
  final LiveClient? live;

  @override
  State<_Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<_Workspace> with WidgetsBindingObserver {
  LearningBloc? _learning;
  StreamSubscription<LearningState>? _learningStates;
  LibraryLesson? _selected;
  bool _focus = false;
  final _collapsed = <String>{};
  final _position = ValueNotifier<Duration?>(null);

  List<LibraryLesson> get _lessons => [
    for (final section in widget.data.sections) ...section.lessons,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startLearning();
    final initial = widget.initialLesson;
    if (initial != null) {
      for (final lesson in _lessons) {
        if (lesson.ref == initial && lesson.access == LibraryAccess.allowed) {
          _selected = lesson;
        }
      }
    }
  }

  void _startLearning() {
    final access = widget.learning;
    if (access == null) return;
    final bloc = LearningBloc(access, widget.data.course.ref, _lessons);
    _learning = bloc;
    _learningStates = bloc.stream.listen((state) {
      if (mounted) setState(() {});
    });
    unawaited(bloc.start());
  }

  Future<void> _retryLearning() async {
    final previous = _learning;
    if (previous == null || previous.state.stage != LearningStage.blocked) {
      return;
    }
    _learning = null;
    await _learningStates?.cancel();
    await previous.close();
    if (!mounted) return;
    setState(_startLearning);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (shouldEndLearnerSession(state)) {
      unawaited(_learning?.block(LearningProblem.unavailable));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_learningStates?.cancel());
    unawaited(_learning?.close());
    _position.dispose();
    super.dispose();
  }

  void _sync() {
    final bloc = _learning;
    if (bloc != null) unawaited(bloc.sync());
  }

  void _select(LibraryLesson lesson) {
    if (lesson.access != LibraryAccess.allowed ||
        !_lessons.any(
          (item) =>
              item.ref == lesson.ref && item.access == LibraryAccess.allowed,
        )) {
      return;
    }
    if (_selected?.ref == lesson.ref) return;
    _learning?.reopenLesson(lesson.ref);
    _sync();
    _position.value = null;
    setState(() {
      _selected = lesson;
      _focus = false;
    });
  }

  void _toggleFocus() => setState(() => _focus = !_focus);

  Future<void> _exit() async {
    _sync();
    if (!await Navigator.of(context).maybePop() && mounted) {
      context.go('/library');
    }
  }

  void _back(bool compact) {
    if (_focus) {
      _toggleFocus();
    } else if (compact && _selected != null) {
      _sync();
      setState(() => _selected = null);
    } else {
      unawaited(_exit());
    }
  }

  LibraryLesson? _adjacent(int delta) {
    final lessons = _lessons;
    final index = lessons.indexWhere((lesson) => lesson.ref == _selected?.ref);
    if (index < 0) return null;
    final next = index + delta;
    if (next < 0 ||
        next >= lessons.length ||
        lessons[next].access != LibraryAccess.allowed) {
      return null;
    }
    return lessons[next];
  }

  Future<void> _sheet() async {
    final selected = await showModalBottomSheet<LibraryLesson>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.75,
          child: _Syllabus(
            data: widget.data,
            selected: _selected?.ref,
            onSelect: (lesson) => Navigator.pop(context, lesson),
            learning: _learning,
            onRetryLearning: _retryLearning,
          ),
        ),
      ),
    );
    if (mounted && selected != null) _select(selected);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxWidth < 850;
      final selected = _selected;
      final liveSelected =
          selected?.kind == LessonKind.live && widget.live != null;
      final side = !compact && !_focus && !liveSelected;
      final showList = compact && selected == null;
      final colors = Theme.of(context).colorScheme;
      return Scaffold(
        backgroundColor: colors.surface,
        body: SafeArea(
          child: Column(
            children: [
              if (!_focus)
                Material(
                  color: colors.surface,
                  child: SizedBox(
                    height: 60,
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'بازگشت',
                          onPressed: () => _back(compact),
                          icon: const Gr8Icon(Gr8Glyph.arrowRight),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            selected?.title ?? widget.data.course.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        if (!compact)
                          IconButton(
                            tooltip: 'به‌روزرسانی دوره',
                            onPressed: context
                                .read<LibraryLoadBloc<LibraryCourseDetail>>()
                                .load,
                            icon: const Gr8Icon(Gr8Glyph.refreshCw),
                          ),
                        if (BrandThemeControl.maybeOf(context)
                            case final control?)
                          IconButton(
                            tooltip: 'تغییر پوسته',
                            onPressed: () =>
                                control.onToggle(Theme.of(context).brightness),
                            icon: Gr8Icon(
                              BrandThemeControl.toggleGlyph(
                                Theme.of(context).brightness,
                              ),
                            ),
                          ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Gr8BrandMark(width: 64),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: IconButton(
                    tooltip: 'خروج از حالت تمرکز',
                    onPressed: _toggleFocus,
                    icon: const Gr8Icon(Gr8Glyph.minimize),
                  ),
                ),
              const Divider(height: 1),
              Expanded(
                key: const ValueKey('course-content-layout'),
                child: Row(
                  textDirection: TextDirection.rtl,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Keep the content child at the same element position
                    // when the sidebar is hidden or the window is resized.
                    SizedBox(
                      width: side
                          ? (constraints.maxWidth >= 1200 ? 320 : 270)
                          : 0,
                      child: side
                          ? DecoratedBox(
                              decoration: BoxDecoration(
                                border: Border(
                                  left: BorderSide(
                                    color: colors.outlineVariant,
                                  ),
                                ),
                              ),
                              child: _Syllabus(
                                data: widget.data,
                                selected: selected?.ref,
                                onSelect: _select,
                                collapsed: _collapsed,
                                learning: _learning,
                                onRetryLearning: _retryLearning,
                              ),
                            )
                          : null,
                    ),
                    Expanded(
                      child: showList
                          ? _Syllabus(
                              data: widget.data,
                              selected: null,
                              onSelect: _select,
                              collapsed: _collapsed,
                              learning: _learning,
                              onRetryLearning: _retryLearning,
                            )
                          : selected == null
                          ? _welcome()
                          : KeyedSubtree(
                              key: ValueKey(selected.ref),
                              child: _lessonBody(selected),
                            ),
                    ),
                  ],
                ),
              ),
              if (selected != null && !_focus && !liveSelected)
                Material(
                  color: colors.surface,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextButton.icon(
                            onPressed: _sheet,
                            icon: const Gr8Icon(Gr8Glyph.library),
                            label: Text(
                              compact ? 'سرفصل‌ها' : widget.data.course.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        if (selected.kind == LessonKind.video &&
                            context.read<LearnerFeatures>().offline)
                          IconButton(
                            tooltip: 'دانلود درس',
                            onPressed: () => context.push<void>(
                              '/download-lesson',
                              extra: selected.ref,
                            ),
                            icon: const Gr8Icon(Gr8Glyph.download),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );

  Widget _lessonBody(LibraryLesson lesson) => LayoutBuilder(
    builder: (context, viewport) {
      final previous = _adjacent(-1);
      final next = _adjacent(1);
      void selectPrevious() {
        if (previous != null) _select(previous);
      }

      void selectNext() {
        if (next != null) _select(next);
      }

      final height = viewport.maxHeight;
      final contentHeight = !_focus && height > 400 ? height - 56 : height;
      return SingleChildScrollView(
        primary: false,
        key: const Key('lesson-body-scroll'),
        physics: _focus ? const NeverScrollableScrollPhysics() : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: contentHeight, child: _content(lesson)),
            Offstage(
              offstage: _focus,
              child: ExcludeFocus(
                excluding: _focus,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: LessonSupport(
                    lesson: lesson,
                    learning: _learning,
                    position: _position,
                    onPrevious: previous == null ? null : selectPrevious,
                    onNext: next == null ? null : selectNext,
                    onPath: () {
                      _sync();
                      context.push<void>(
                        '/library-path',
                        extra: widget.data.course.ref,
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _welcome() {
    LibraryLesson? next;
    for (final lesson in _lessons) {
      if (lesson.access == LibraryAccess.allowed &&
          (next == null ||
              lesson.ref ==
                  (_learning?.state.snapshot?.next ?? widget.data.resume))) {
        next = lesson;
      }
    }
    final target = next;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Gr8Icon(Gr8Glyph.bookOpen, size: 48),
            const SizedBox(height: 12),
            Text(
              widget.data.course.title,
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            const Text('یک درس را از سرفصل‌ها انتخاب کنید.'),
            if (target != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => _select(target),
                child: const Text('ادامه یادگیری'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _content(LibraryLesson lesson) {
    if (lesson.kind == LessonKind.live && widget.live != null) {
      return LivePage(
        library: widget.library,
        client: widget.live!,
        lesson: lesson.ref,
        focused: _focus,
        onFocus: _toggleFocus,
        onLeave: () => setState(() {
          _selected = null;
          _focus = false;
        }),
      );
    }
    if (lesson.kind == LessonKind.assessment && widget.assessment != null) {
      return AssessmentPage(
        createBloc: () =>
            AssessmentBloc(widget.library, widget.assessment!, lesson.ref),
        onResult: _sync,
      );
    }
    if (lesson.kind == LessonKind.document && widget.documents != null) {
      return ReaderPage(
        createBloc: () =>
            ReaderBloc(widget.library, widget.documents!, lesson.ref),
        onFocus: _toggleFocus,
      );
    }
    final access = lesson.kind == LessonKind.video
        ? widget.video
        : lesson.kind == LessonKind.audio
        ? widget.audio
        : null;
    if (access != null) {
      final audio = lesson.kind == LessonKind.audio;
      return PlayerPage(
        embedded: true,
        audio: audio,
        onFocus: _toggleFocus,
        createBloc: () => PlaybackBloc(
          library: widget.library,
          access: access,
          lesson: lesson.ref,
          kind: lesson.kind,
          onPosition: (position) {
            _learning?.observe(lesson.ref, position);
            if (mounted &&
                _selected?.ref == lesson.ref &&
                _position.value?.inSeconds != position.inSeconds) {
              _position.value = Duration(seconds: position.inSeconds);
            }
          },
          driver: audio ? MediaKitEngine.createAudio : MediaKitEngine.create,
        ),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Gr8Icon(lessonGlyph(lesson.kind), size: 36),
            const SizedBox(height: 12),
            Text(
              lesson.title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            const Text(
              'نمایش محتوای درس در این نسخه در دسترس نیست.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _Syllabus extends StatefulWidget {
  const _Syllabus({
    required this.data,
    required this.selected,
    required this.onSelect,
    this.collapsed,
    this.learning,
    this.onRetryLearning,
  });
  final LibraryCourseDetail data;
  final LessonRef? selected;
  final ValueChanged<LibraryLesson> onSelect;
  final Set<String>? collapsed;
  final LearningBloc? learning;
  final VoidCallback? onRetryLearning;

  @override
  State<_Syllabus> createState() => _SyllabusState();
}

class _SyllabusState extends State<_Syllabus> {
  final _local = <String>{};
  Set<String> get _collapsed => widget.collapsed ?? _local;

  @override
  Widget build(BuildContext context) {
    final bloc = widget.learning;
    if (bloc == null) return _build(context, null);
    return BlocBuilder<LearningBloc, LearningState>(
      bloc: bloc,
      builder: (context, state) => _build(context, state),
    );
  }

  Widget _build(BuildContext context, LearningState? learning) {
    final theme = Theme.of(context);
    final snapshot = learning?.snapshot;
    final progress = learning == null
        ? widget.data.course.progressPercent
        : snapshot?.percent;
    return ListView(
      key: const Key('course-syllabus'),
      padding: const EdgeInsets.all(12),
      children: [
        Text(widget.data.course.title, style: theme.textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(widget.data.course.subtitle, style: theme.textTheme.bodySmall),
        if (progress != null) ...[
          const SizedBox(height: 12),
          Text('پیشرفت دوره: $progress٪'),
          const SizedBox(height: 6),
          LinearProgressIndicator(value: progress / 100),
        ],
        if (learning != null)
          _LearningSummary(
            state: learning,
            bloc: widget.learning!,
            onRetry: widget.onRetryLearning,
          ),
        const SizedBox(height: 18),
        Text('سرفصل‌ها', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final section in widget.data.sections) ...[
          Card(
            child: Column(
              children: [
                ListTile(
                  title: Text(section.title),
                  subtitle: Text('${section.lessons.length} درس'),
                  trailing: RotatedBox(
                    quarterTurns: _collapsed.contains(section.id) ? 0 : 3,
                    child: const Gr8Icon(Gr8Glyph.chevronLeft),
                  ),
                  onTap: () => setState(() {
                    if (!_collapsed.add(section.id)) {
                      _collapsed.remove(section.id);
                    }
                  }),
                ),
                if (!_collapsed.contains(section.id))
                  for (final lesson in section.lessons)
                    _LessonTile(
                      key: ValueKey(lesson.ref),
                      lesson: lesson,
                      progress: snapshot?.progress(lesson.ref),
                      authoritativeProgress: learning != null,
                      selected: widget.selected == lesson.ref,
                      onSelect: () => widget.onSelect(lesson),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 6),
        ],
        if (widget.data.sections.isEmpty) const Text('سرفصلی در دسترس نیست'),
      ],
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile({
    required this.lesson,
    required this.selected,
    required this.onSelect,
    this.progress,
    this.authoritativeProgress = false,
    super.key,
  });
  final LibraryLesson lesson;
  final LessonProgress? progress;
  final bool authoritativeProgress;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final allowed = lesson.access == LibraryAccess.allowed;
    return Padding(
      padding: const EdgeInsets.fromLTRB(5, 0, 5, 5),
      child: ListTile(
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        selected: selected,
        selectedTileColor: colors.primaryContainer,
        leading: Gr8Icon(allowed ? lessonGlyph(lesson.kind) : Gr8Glyph.lock),
        title: Text(lesson.title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          [
            lessonKindLabel(lesson.kind),
            if (lesson.durationSeconds != null)
              '${(lesson.durationSeconds! / 60).ceil()} دقیقه',
            if (!allowed) 'دسترسی محدود',
          ].join(' · '),
        ),
        trailing:
            (authoritativeProgress ? progress?.completed : lesson.completed) ==
                true
            ? Gr8Icon(Gr8Glyph.check, color: colors.primary)
            : selected
            ? Gr8Icon(Gr8Glyph.chevronLeft, color: colors.primary)
            : null,
        enabled: allowed,
        onTap: allowed ? onSelect : null,
      ),
    );
  }
}

class _LearningSummary extends StatelessWidget {
  const _LearningSummary({
    required this.state,
    required this.bloc,
    this.onRetry,
  });
  final LearningState state;
  final LearningBloc bloc;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final snapshot = state.snapshot;
    if (snapshot == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: state.stage == LearningStage.blocked
            ? OutlinedButton(
                onPressed: onRetry,
                child: const Text('بررسی دوباره پیشرفت'),
              )
            : const LinearProgressIndicator(),
      );
    }
    final certificate = snapshot.certificate;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${snapshot.completedCount} از ${snapshot.requiredCount} درس الزامی',
              ),
              if (state.syncing) const LinearProgressIndicator(),
              if (state.pending)
                const Text('موقعیت مطالعه در انتظار همگام‌سازی است.'),
              if (state.problem != null)
                Text(learningProblemLabel(state.problem)),
              for (final lesson in state.conflicts) ...[
                const Text('موقعیت جدیدتری در سرور ثبت شده است.'),
                TextButton(
                  onPressed: state.syncing || state.problem != null
                      ? null
                      : () => bloc.acknowledgeConflict(lesson),
                  child: const Text('پذیرش موقعیت سرور'),
                ),
              ],
              if (state.suspended.isNotEmpty)
                const Text('برای همگام‌سازی دوباره، درس را مجدداً باز کنید.'),
              OutlinedButton.icon(
                onPressed: state.syncing ? null : bloc.sync,
                icon: const Gr8Icon(Gr8Glyph.refreshCw, size: 16),
                label: const Text('همگام‌سازی پیشرفت'),
              ),
              const Divider(),
              Row(
                children: [
                  const Gr8Icon(Gr8Glyph.shieldCheck),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(switch (certificate.stage) {
                      CertificateStage.issued => 'گواهینامه صادر شده',
                      CertificateStage.eligible =>
                        'واجد شرایط دریافت گواهینامه',
                      CertificateStage.revoked => 'گواهینامه لغو شده',
                      CertificateStage.unavailable =>
                        'شرایط گواهینامه هنوز تکمیل نشده',
                    }),
                  ),
                ],
              ),
              if (certificate.stage == CertificateStage.issued) ...[
                const SizedBox(height: 8),
                Text(certificate.title!),
                Text(
                  MaterialLocalizations.of(
                    context,
                  ).formatCompactDate(certificate.issuedAt!.toLocal()),
                ),
                SelectableText(certificate.reference!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
