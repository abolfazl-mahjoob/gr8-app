import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/security/learner_lifecycle.dart';
import '../../../design_system/components/gr8_icon.dart';
import '../data/page_image.dart';
import '../domain/document.dart';
import '../domain/reader_text.dart';
import 'reader_bloc.dart';

enum _Paper { light, dark, sepia }

enum _Tool { read, select, ink }

enum _Flow { horizontal, vertical }

const _colors = [
  Color(0xFFF9D86D),
  Color(0xFF80D6A4),
  Color(0xFFF2A5BD),
  Color(0xFF91AEFF),
  Color(0xFFF1B183),
];

/// Owns the authorized reader for the selected lesson. A key change in the
/// workspace disposes the old document and clears its decoded image.
class ReaderPage extends StatefulWidget {
  const ReaderPage({required this.createBloc, this.onFocus, super.key});
  final ReaderBloc Function() createBloc;
  final VoidCallback? onFocus;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> with WidgetsBindingObserver {
  late ReaderBloc _bloc;
  bool _retrying = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bloc = widget.createBloc();
    unawaited(_bloc.start());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (shouldEndLearnerSession(state)) {
      unawaited(_bloc.block(DocumentProblem.unavailable));
    }
  }

  Future<void> _retry() async {
    if (_retrying) return;
    _retrying = true;
    await _bloc.close();
    if (!mounted) return;
    setState(() {
      _bloc = widget.createBloc();
      _retrying = false;
    });
    unawaited(_bloc.start());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (!_retrying) unawaited(_bloc.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<ReaderBloc, ReaderState>(
    bloc: _bloc,
    builder: (context, state) {
      if (state.stage == ReaderStage.blocked) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Gr8Icon(Gr8Glyph.lock, size: 30),
                const SizedBox(height: 12),
                Text(switch (state.problem) {
                  DocumentProblem.denied => 'دسترسی به سند مجاز نیست',
                  DocumentProblem.expired => 'مجوز مطالعه منقضی شده است',
                  DocumentProblem.corrupt => 'صحت سند تأیید نشد',
                  _ => 'مطالعه متوقف شده است',
                }),
                OutlinedButton(
                  onPressed: _retry,
                  child: const Text('بررسی دوباره دسترسی'),
                ),
              ],
            ),
          ),
        );
      }
      if (state.info == null) {
        return const Center(child: CircularProgressIndicator());
      }
      return _ReaderSurface(
        key: ObjectKey(_bloc),
        state: state,
        bloc: _bloc,
        onFocus: widget.onFocus,
      );
    },
  );
}

class _ReaderSurface extends StatefulWidget {
  const _ReaderSurface({
    required this.state,
    required this.bloc,
    this.onFocus,
    super.key,
  });
  final ReaderState state;
  final ReaderBloc bloc;
  final VoidCallback? onFocus;

  @override
  State<_ReaderSurface> createState() => _ReaderSurfaceState();
}

class _ReaderSurfaceState extends State<_ReaderSurface> {
  final _transform = TransformationController();
  _Paper _paper = _Paper.light;
  _Tool _tool = _Tool.read;
  MarkColor _color = MarkColor.yellow;
  int? _first;
  int? _last;
  List<ReaderPoint> _points = [];
  bool _hideTools = false;
  bool _notesOpen = false;
  bool _spread = false;
  _Flow _flow = _Flow.horizontal;
  double? _pagePreview;
  Timer? _hideTimer;
  ui.Image? _detailImage;
  NativeRenderRegion? _detailRegion;
  int _detailRevision = 0;
  Timer? _detailTimer;
  Size? _detailPageSize;
  Size? _detailViewportSize;
  double _detailDpr = 1;
  bool _interacting = false;

  ReaderState get state => widget.state;
  ReaderBloc get bloc => widget.bloc;

  @override
  void initState() {
    super.initState();
    _transform.addListener(_scheduleDetail);
    _scheduleHide();
  }

  @override
  void didUpdateWidget(covariant _ReaderSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (state.page != oldWidget.state.page || state.image == null) {
      _first = null;
      _last = null;
      _points = [];
      _pagePreview = null;
      _clearDetail();
      _transform.value = Matrix4.identity();
    }
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    if (_tool != _Tool.read || _first != null || _notesOpen) return;
    _hideTimer = Timer(const Duration(seconds: 6), () {
      if (mounted && _tool == _Tool.read && _first == null && !_notesOpen) {
        setState(() => _hideTools = true);
      }
    });
  }

  void _reveal() {
    if (_hideTools) setState(() => _hideTools = false);
    _scheduleHide();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _clearDetail();
    bloc.cancelSearch();
    _transform.removeListener(_scheduleDetail);
    _transform.dispose();
    super.dispose();
  }

  void _clearDetail() {
    _detailTimer?.cancel();
    _detailPageSize = null;
    _detailViewportSize = null;
    ++_detailRevision;
    _detailImage?.dispose();
    _detailImage = null;
    _detailRegion = null;
  }

  void _scheduleDetail() {
    _detailTimer?.cancel();
    ++_detailRevision;
    final page = _detailPageSize;
    final viewport = _detailViewportSize;
    if (_interacting || page == null || viewport == null) return;
    _detailTimer = Timer(const Duration(milliseconds: 150), () {
      unawaited(_renderViewport(page, viewport, _detailDpr));
    });
  }

  Future<void> _renderViewport(Size page, Size viewport, double dpr) async {
    if (!mounted || state.info?.pdfBinding == null || _tool != _Tool.read) {
      return;
    }
    final scale = _transform.value.getMaxScaleOnAxis();
    if (scale <= 1.05) return;
    final origin = Offset(
      (viewport.width - page.width) / 2,
      (viewport.height - page.height) / 2,
    );
    final topLeft = _transform.toScene(Offset.zero) - origin;
    final bottomRight =
        _transform.toScene(Offset(viewport.width, viewport.height)) - origin;
    final left = (topLeft.dx / page.width).clamp(0.0, 1.0).toDouble();
    final top = (topLeft.dy / page.height).clamp(0.0, 1.0).toDouble();
    final right = (bottomRight.dx / page.width).clamp(0.0, 1.0).toDouble();
    final bottom = (bottomRight.dy / page.height).clamp(0.0, 1.0).toDouble();
    if (right <= left || bottom <= top) return;
    final region = planNativeRegion(
      visible: PageBox(left, top, right, bottom),
      aspect: page.width / page.height,
      requestedWidth: page.width * dpr * scale,
    );
    if (region.fullWidth <= (state.image?.width ?? 0)) return;
    final revision = ++_detailRevision;
    final number = state.page;
    bool active() =>
        mounted && revision == _detailRevision && state.page == number;
    final detail = await bloc.renderDetail(number, region, active);
    if (!active()) {
      detail?.dispose();
      return;
    }
    if (detail == null) return;
    setState(() {
      _detailImage?.dispose();
      _detailImage = detail;
      _detailRegion = region;
    });
  }

  void _page(int value) {
    _reveal();
    if (!state.saving) unawaited(bloc.goTo(value));
  }

  int? _word(Offset position, Size size, {required bool extend}) {
    if (size.width <= 0 || size.height <= 0) return null;
    return readerWordAt(
      state.words,
      position.dx / size.width,
      position.dy / size.height,
      pageWidth: size.width,
      extend: extend,
    );
  }

  void _select(Offset position, Size size, {required bool start}) {
    final word = _word(position, size, extend: !start);
    if (word == null) return;
    setState(() {
      _hideTools = false;
      _tool = _Tool.select;
      if (start || _first == null) {
        _first = word;
        _last = word;
      } else if ((word - _first!).abs() < 500) {
        _last = word;
      }
    });
    _hideTimer?.cancel();
  }

  void _ink(Offset position, Size size, {bool start = false}) {
    if (size.width <= 0 || size.height <= 0) return;
    final point = ReaderPoint(
      (position.dx / size.width).clamp(0, 1).toDouble(),
      (position.dy / size.height).clamp(0, 1).toDouble(),
    );
    setState(() {
      if (start) _points = [];
      if (_points.length < 2000) _points = [..._points, point];
    });
  }

  Future<void> _finishInk() async {
    final points = _points;
    if (points.length >= 2) {
      await bloc.mark(MarkKind.ink, color: _color, points: points);
    }
    if (mounted) setState(() => _points = []);
  }

  void _clearSelection() {
    setState(() {
      _first = null;
      _last = null;
      _tool = _Tool.read;
    });
    _scheduleHide();
  }

  Future<void> _mark(MarkKind kind, {String note = ''}) async {
    final first = _first;
    final last = _last;
    await bloc.mark(kind, color: _color, first: first, last: last, note: note);
    if (mounted && !bloc.state.saveFailed) _clearSelection();
  }

  Future<void> _note() async {
    final page = state.page;
    final value = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const _NoteEditor(),
    );
    if (!mounted ||
        bloc.state.stage != ReaderStage.ready ||
        bloc.state.page != page ||
        value == null ||
        value.trim().isEmpty) {
      return;
    }
    await _mark(MarkKind.note, note: value.trim());
  }

  Future<void> _search() async {
    final hit = await showDialog<ReaderHit>(
      context: context,
      builder: (context) => _SearchDialog(bloc: bloc),
    );
    if (!mounted || hit == null) return;
    await bloc.goTo(hit.page);
    if (mounted &&
        bloc.state.stage == ReaderStage.ready &&
        bloc.state.page == hit.page &&
        hit.last < bloc.state.words.length) {
      setState(() {
        _first = hit.first;
        _last = hit.last;
        _tool = _Tool.select;
        _hideTools = false;
      });
    }
  }

  Future<void> _editNote(ReaderMark mark) async {
    final value = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _NoteEditor(initial: mark.note),
    );
    if (!mounted ||
        bloc.state.stage == ReaderStage.blocked ||
        value == null ||
        value.trim().isEmpty) {
      return;
    }
    await bloc.editNote(mark.id, value);
  }

  Future<void> _contents() async {
    final page = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.72,
          child: BlocBuilder<ReaderBloc, ReaderState>(
            bloc: bloc,
            builder: (context, value) {
              final info = value.info;
              if (value.stage == ReaderStage.blocked || info == null) {
                return const Center(child: Text('دسترسی متوقف شد'));
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'فهرست سند',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (info.chapters.isNotEmpty)
                    SizedBox(
                      height: 48,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        children: [
                          for (final chapter in info.chapters)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: ActionChip(
                                label: Text(chapter.title),
                                onPressed: () =>
                                    Navigator.pop(context, chapter.page),
                              ),
                            ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: info.pages.length,
                      itemBuilder: (context, index) {
                        final page = info.pages[index];
                        return ListTile(
                          key: ValueKey(page.number),
                          leading: _PagePreview(bloc: bloc, page: page.number),
                          title: Text('صفحه ${page.number}'),
                          selected: page.number == value.page,
                          onTap: () => Navigator.pop(context, page.number),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
    if (mounted && page != null) _page(page);
  }

  Future<void> _showNotes() async {
    final page = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.64,
          child: BlocBuilder<ReaderBloc, ReaderState>(
            bloc: bloc,
            builder: (context, value) {
              if (value.stage == ReaderStage.blocked) {
                return const SizedBox.shrink();
              }
              return _MarksList(
                marks: value.marks,
                saving: value.saving,
                onPage: (page) => Navigator.pop(context, page),
                onRemove: (id) => unawaited(bloc.remove(id)),
                onEdit: (mark) {
                  Navigator.pop(context);
                  unawaited(_editNote(mark));
                },
              );
            },
          ),
        ),
      ),
    );
    if (mounted && page != null) _page(page);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        _build(context, constraints.maxWidth >= 900),
  );

  Widget _build(BuildContext context, bool wideNotes) {
    final theme = Theme.of(context);
    final image = state.image;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            _page(state.page + 1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            _page(state.page - 1),
      },
      child: Focus(
        autofocus: true,
        child: MouseRegion(
          onHover: (_) => _reveal(),
          child: Column(
            children: [
              if (!_hideTools || _first != null)
                Material(
                  color: theme.colorScheme.surface,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    child: Wrap(
                      spacing: 2,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _icon(Gr8Glyph.search, 'جست‌وجوی متن', _search),
                        _icon(Gr8Glyph.bookOpen, 'فهرست صفحات', _contents),
                        _icon(Gr8Glyph.bookmark, 'نشانک صفحه', () {
                          final existing = state.marks.where(
                            (mark) =>
                                mark.page == state.page &&
                                mark.kind == MarkKind.bookmark,
                          );
                          if (existing.isEmpty) {
                            unawaited(bloc.mark(MarkKind.bookmark));
                          } else {
                            unawaited(bloc.remove(existing.first.id));
                          }
                        }),
                        _icon(Gr8Glyph.highlighter, 'انتخاب متن', () {
                          setState(
                            () => _tool = _tool == _Tool.select
                                ? _Tool.read
                                : _Tool.select,
                          );
                          _reveal();
                        }),
                        _icon(Gr8Glyph.penLine, 'قلم', () {
                          setState(() {
                            _tool = _tool == _Tool.ink ? _Tool.read : _Tool.ink;
                            _first = null;
                            _last = null;
                          });
                          _reveal();
                        }),
                        _icon(Gr8Glyph.penLine, 'یادداشت صفحه', _note),
                        _icon(Gr8Glyph.note, 'یادداشت‌ها', () {
                          if (wideNotes) {
                            setState(() => _notesOpen = !_notesOpen);
                          } else {
                            unawaited(_showNotes());
                          }
                        }),
                        _icon(Gr8Glyph.rotateCw, 'جهت ورق زدن', () {
                          setState(
                            () => _flow = _flow == _Flow.horizontal
                                ? _Flow.vertical
                                : _Flow.horizontal,
                          );
                          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                            SnackBar(
                              content: Text(
                                _flow == _Flow.horizontal
                                    ? 'ورق زدن افقی'
                                    : 'ورق زدن عمودی',
                              ),
                            ),
                          );
                        }),
                        if (wideNotes && state.info?.pdfBinding != null)
                          _icon(
                            Gr8Glyph.bookOpen,
                            _spread ? 'نمایش تک‌صفحه‌ای' : 'نمایش دوصفحه‌ای',
                            () {
                              setState(() {
                                _spread = !_spread;
                                _clearDetail();
                                _transform.value = Matrix4.identity();
                              });
                              _reveal();
                            },
                          ),
                        _icon(
                          Gr8Glyph.palette,
                          'رنگ کاغذ',
                          () => setState(
                            () => _paper =
                                _Paper.values[(_paper.index + 1) %
                                    _Paper.values.length],
                          ),
                        ),
                        if (widget.onFocus != null)
                          _icon(
                            Gr8Glyph.maximize,
                            'تمرکز مطالعه',
                            widget.onFocus!,
                          ),
                      ],
                    ),
                  ),
                ),
              if (state.saving) const LinearProgressIndicator(),
              if (state.saveFailed)
                const Padding(
                  padding: EdgeInsets.all(6),
                  child: Text('ذخیره تأیید نشد؛ دوباره تلاش کنید.'),
                ),
              if (_first != null && _last != null)
                Material(
                  color: theme.colorScheme.surfaceContainerHighest,
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 3,
                    children: [
                      for (final color in MarkColor.values)
                        IconButton(
                          tooltip: 'رنگ ${color.index + 1}',
                          onPressed: state.saving
                              ? null
                              : () {
                                  setState(() => _color = color);
                                  unawaited(_mark(MarkKind.highlight));
                                },
                          icon: CircleAvatar(
                            radius: 9,
                            backgroundColor: _colors[color.index],
                          ),
                        ),
                      TextButton(
                        onPressed: state.saving
                            ? null
                            : () => unawaited(_mark(MarkKind.underline)),
                        child: const Text('زیرخط'),
                      ),
                      TextButton(
                        onPressed: state.saving ? null : _note,
                        child: const Text('یادداشت'),
                      ),
                      _icon(Gr8Glyph.x, 'لغو انتخاب', _clearSelection),
                    ],
                  ),
                ),
              if (_tool == _Tool.ink)
                Material(
                  color: theme.colorScheme.surfaceContainerHighest,
                  child: Wrap(
                    children: [
                      for (final color in MarkColor.values)
                        IconButton(
                          tooltip: 'رنگ قلم ${color.index + 1}',
                          onPressed: () => setState(() => _color = color),
                          icon: CircleAvatar(
                            radius: 8,
                            backgroundColor: _colors[color.index],
                          ),
                        ),
                      TextButton(
                        onPressed: _clearSelection,
                        child: const Text('پایان نوشتن'),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: ColoredBox(
                        color: _paper == _Paper.dark
                            ? const Color(0xFF121722)
                            : theme.colorScheme.surfaceContainerLow,
                        child: image == null
                            ? const Center(child: CircularProgressIndicator())
                            : _readerView(image),
                      ),
                    ),
                    if (_notesOpen && wideNotes)
                      SizedBox(
                        width: 240,
                        child: _MarksList(
                          marks: state.marks,
                          saving: state.saving,
                          onPage: _page,
                          onRemove: (id) => unawaited(bloc.remove(id)),
                          onEdit: _editNote,
                        ),
                      ),
                  ],
                ),
              ),
              if (!_hideTools)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  child: Row(
                    children: [
                      _icon(
                        Gr8Glyph.chevronRight,
                        'صفحه قبل',
                        state.page > 1 ? () => _page(state.page - 1) : null,
                      ),
                      Expanded(
                        child: Slider(
                          min: 1,
                          max: max(2, state.info!.pages.length).toDouble(),
                          value: _pagePreview ?? state.page.toDouble(),
                          onChanged:
                              state.info!.pages.length <= 1 || state.saving
                              ? null
                              : (value) => setState(() => _pagePreview = value),
                          onChangeEnd:
                              state.info!.pages.length <= 1 || state.saving
                              ? null
                              : (value) {
                                  setState(() => _pagePreview = null);
                                  _page(value.round());
                                },
                        ),
                      ),
                      Text(
                        '${_pagePreview?.round() ?? state.page} / ${state.info!.pages.length}',
                      ),
                      _icon(
                        Gr8Glyph.chevronLeft,
                        'صفحه بعد',
                        state.page < state.info!.pages.length
                            ? () => _page(state.page + 1)
                            : null,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _icon(Gr8Glyph glyph, String label, VoidCallback? action) =>
      IconButton(tooltip: label, onPressed: action, icon: Gr8Icon(glyph));

  Widget _readerView(ui.Image image) => LayoutBuilder(
    builder: (context, constraints) {
      final info = state.info!;
      final facing = facingPageNumber(state.page, info.pages.length);
      if (!_spread ||
          info.pdfBinding == null ||
          constraints.maxWidth < 820 ||
          facing == null) {
        return _paperView(image);
      }
      final active = Expanded(child: _paperView(image));
      final other = Expanded(
        child: _FacingPage(
          key: ValueKey((bloc, state.page, facing)),
          bloc: bloc,
          number: facing,
          watermark: info.watermark,
          paper: _paper,
          marks: state.marks.where((mark) => mark.page == facing).toList(),
          onActivate: state.saving ? null : () => _page(facing),
        ),
      );
      return Row(
        textDirection: TextDirection.rtl,
        children: [
          if (state.page.isOdd) active else other,
          const SizedBox(width: 8),
          if (state.page.isOdd) other else active,
        ],
      );
    },
  );

  Widget _paperView(ui.Image image) {
    final selected =
        _first == null ||
            _last == null ||
            max(_first!, _last!) >= state.words.length
        ? <PageBox>[]
        : state.words
              .sublist(min(_first!, _last!), max(_first!, _last!) + 1)
              .map((word) => word.box)
              .toList();
    final marks = state.marks.where((mark) => mark.page == state.page).toList();
    return LayoutBuilder(
      builder: (context, constraints) {
        final ratio = image.width / image.height;
        final width = min(
          max(1.0, constraints.maxWidth - 16),
          max(1.0, constraints.maxHeight - 16) * ratio,
        );
        final height = width / ratio;
        final size = Size(width, height);
        final paper = _paperFilter(_paper);
        final detail = _detailImage;
        final region = _detailRegion?.box;
        Widget content = Stack(
          fit: StackFit.expand,
          children: [
            _OwnedImage(image: image),
            if (detail != null && region != null)
              Positioned(
                left: region.left * width,
                top: region.top * height,
                width: (region.right - region.left) * width,
                height: (region.bottom - region.top) * height,
                child: _OwnedImage(image: detail),
              ),
          ],
        );
        if (paper != null) {
          content = ColorFiltered(colorFilter: paper, child: content);
        }
        return InteractiveViewer(
          transformationController: _transform,
          panEnabled: _tool == _Tool.read,
          scaleEnabled: _tool == _Tool.read,
          minScale: 1,
          maxScale: 5,
          onInteractionStart: (_) {
            _interacting = true;
            if (_detailImage != null || state.info?.pdfBinding != null) {
              setState(_clearDetail);
            }
          },
          onInteractionEnd: (details) {
            _interacting = false;
            if (state.info?.pdfBinding != null && _tool == _Tool.read) {
              _detailPageSize = size;
              _detailViewportSize = constraints.biggest;
              _detailDpr = MediaQuery.devicePixelRatioOf(context);
              _scheduleDetail();
            }
            if (_tool != _Tool.read ||
                _transform.value.getMaxScaleOnAxis() > 1.05) {
              return;
            }
            final velocity = details.velocity.pixelsPerSecond;
            final component = _flow == _Flow.horizontal
                ? velocity.dx
                : -velocity.dy;
            final other = _flow == _Flow.horizontal ? velocity.dy : velocity.dx;
            if (component.abs() > 350 && component.abs() > other.abs()) {
              _page(state.page + (component > 0 ? 1 : -1));
            }
          },
          child: Center(
            child: SizedBox(
              key: const Key('reader-page-surface'),
              width: width,
              height: height,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  _reveal();
                  if (_tool == _Tool.select) {
                    _select(details.localPosition, size, start: true);
                  }
                },
                onLongPressStart: (details) {
                  if (_tool != _Tool.ink) {
                    _select(details.localPosition, size, start: true);
                  }
                },
                onLongPressMoveUpdate: (details) {
                  if (_tool != _Tool.ink) {
                    _select(details.localPosition, size, start: false);
                  }
                },
                onPanStart: _tool == _Tool.read
                    ? null
                    : (details) {
                        if (_tool == _Tool.ink) {
                          _ink(details.localPosition, size, start: true);
                        } else {
                          _select(details.localPosition, size, start: true);
                        }
                      },
                onPanUpdate: _tool == _Tool.read
                    ? null
                    : (details) {
                        if (_tool == _Tool.ink) {
                          _ink(details.localPosition, size);
                        } else {
                          _select(details.localPosition, size, start: false);
                        }
                      },
                onPanEnd: _tool == _Tool.ink
                    ? (_) => unawaited(_finishInk())
                    : null,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    content,
                    IgnorePointer(
                      child: CustomPaint(
                        painter: _MarksPainter(
                          marks,
                          selected,
                          _points,
                          _color,
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Center(
                          child: Transform.rotate(
                            angle: -0.35,
                            child: Text(
                              state.info!.watermark,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0x52607495),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

ColorFilter? _paperFilter(_Paper paper) => switch (paper) {
  _Paper.light => null,
  _Paper.sepia => const ColorFilter.matrix([
    0.9,
    0.05,
    0,
    0,
    15,
    0.05,
    0.88,
    0,
    0,
    6,
    0,
    0.05,
    0.78,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ]),
  _Paper.dark => const ColorFilter.matrix([
    -0.82,
    0,
    0,
    0,
    220,
    0,
    -0.80,
    0,
    0,
    225,
    0,
    0,
    -0.76,
    0,
    235,
    0,
    0,
    0,
    1,
    0,
  ]),
};

/// The facing page is a bounded read-only preview until explicitly activated.
/// Both pages keep the same watermark and immutable normalized mark geometry.
class _FacingPage extends StatefulWidget {
  const _FacingPage({
    required this.bloc,
    required this.number,
    required this.watermark,
    required this.paper,
    required this.marks,
    required this.onActivate,
    super.key,
  });

  final ReaderBloc bloc;
  final int number;
  final String watermark;
  final _Paper paper;
  final List<ReaderMark> marks;
  final VoidCallback? onActivate;

  @override
  State<_FacingPage> createState() => _FacingPageState();
}

class _FacingPageState extends State<_FacingPage> {
  ui.Image? _image;
  bool _loading = true;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final image = await widget.bloc.facingPage(widget.number, () => mounted);
    if (!mounted) {
      image?.dispose();
      return;
    }
    setState(() {
      _image = image;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    if (image == null) {
      return Center(
        child: _loading
            ? const CircularProgressIndicator()
            : TextButton(
                onPressed: widget.onActivate,
                child: Text('صفحه ${widget.number}'),
              ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final ratio = image.width / image.height;
        final width = min(
          max(1.0, constraints.maxWidth - 16),
          max(1.0, constraints.maxHeight - 16) * ratio,
        );
        Widget artwork = _OwnedImage(image: image);
        final paper = _paperFilter(widget.paper);
        if (paper != null) {
          artwork = ColorFiltered(colorFilter: paper, child: artwork);
        }
        return Center(
          child: Semantics(
            button: true,
            label: 'انتخاب صفحه ${widget.number}',
            child: FocusableActionDetector(
              enabled: widget.onActivate != null,
              shortcuts: const {
                SingleActivator(LogicalKeyboardKey.select): ActivateIntent(),
              },
              actions: {
                ActivateIntent: CallbackAction<ActivateIntent>(
                  onInvoke: (_) {
                    widget.onActivate?.call();
                    return null;
                  },
                ),
              },
              onShowFocusHighlight: (value) => setState(() => _focused = value),
              child: GestureDetector(
                onTap: widget.onActivate,
                child: SizedBox(
                  width: width,
                  height: width / ratio,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      artwork,
                      IgnorePointer(
                        child: CustomPaint(
                          painter: _MarksPainter(
                            widget.marks,
                            const [],
                            const [],
                            MarkColor.yellow,
                          ),
                        ),
                      ),
                      if (_focused)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: Theme.of(context).colorScheme.primary,
                                  width: 3,
                                ),
                              ),
                            ),
                          ),
                        ),
                      Center(
                        child: Transform.rotate(
                          angle: -0.35,
                          child: Text(
                            widget.watermark,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0x52607495),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// RawImage never goes through the global image cache. Hold a clone while the
/// render object is mounted, independently of the BLoC's current page lifetime.
class _OwnedImage extends StatefulWidget {
  const _OwnedImage({required this.image});
  final ui.Image image;
  @override
  State<_OwnedImage> createState() => _OwnedImageState();
}

class _OwnedImageState extends State<_OwnedImage> {
  late ui.Image _image;
  @override
  void initState() {
    super.initState();
    _image = widget.image.clone();
  }

  @override
  void didUpdateWidget(covariant _OwnedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.image, oldWidget.image)) {
      final old = _image;
      _image = widget.image.clone();
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
  }

  @override
  void dispose() {
    _image.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RawImage(image: _image, fit: BoxFit.fill);
}

class _MarksPainter extends CustomPainter {
  const _MarksPainter(this.marks, this.selected, this.ink, this.color);
  final List<ReaderMark> marks;
  final List<PageBox> selected;
  final List<ReaderPoint> ink;
  final MarkColor color;

  @override
  void paint(Canvas canvas, Size size) {
    Rect rect(PageBox box) => Rect.fromLTRB(
      box.left * size.width,
      box.top * size.height,
      box.right * size.width,
      box.bottom * size.height,
    );
    void stroke(List<ReaderPoint> points, Color color) {
      if (points.length < 2) return;
      final path = Path()
        ..moveTo(points.first.x * size.width, points.first.y * size.height);
      for (final point in points.skip(1)) {
        path.lineTo(point.x * size.width, point.y * size.height);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round,
      );
    }

    for (final mark in marks) {
      final color = _colors[mark.color.index];
      if (mark.kind == MarkKind.ink) {
        stroke(mark.points, color);
      } else {
        for (final box in mark.boxes) {
          final area = rect(box);
          if (mark.kind == MarkKind.underline) {
            canvas.drawLine(
              area.bottomLeft,
              area.bottomRight,
              Paint()
                ..color = color
                ..strokeWidth = 2,
            );
          } else {
            canvas.drawRect(
              area,
              Paint()..color = color.withValues(alpha: 0.42),
            );
          }
        }
      }
    }
    for (final box in selected) {
      canvas.drawRect(rect(box), Paint()..color = const Color(0x554A7BFF));
    }
    stroke(ink, _colors[color.index]);
  }

  @override
  bool shouldRepaint(covariant _MarksPainter oldDelegate) =>
      !listEquals(oldDelegate.marks, marks) ||
      !listEquals(oldDelegate.selected, selected) ||
      !listEquals(oldDelegate.ink, ink) ||
      oldDelegate.color != color;
}

class _PagePreview extends StatefulWidget {
  const _PagePreview({required this.bloc, required this.page});
  final ReaderBloc bloc;
  final int page;
  @override
  State<_PagePreview> createState() => _PagePreviewState();
}

class _PagePreviewState extends State<_PagePreview> {
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final image = await widget.bloc.preview(widget.page, () => mounted);
    if (!mounted) {
      image?.dispose();
      return;
    }
    setState(() => _image = image);
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 40,
    height: 52,
    child: _image == null
        ? const Gr8Icon(Gr8Glyph.fileText)
        : _OwnedImage(image: _image!),
  );
}

class _MarksList extends StatelessWidget {
  const _MarksList({
    required this.marks,
    required this.saving,
    required this.onPage,
    required this.onRemove,
    required this.onEdit,
  });
  final List<ReaderMark> marks;
  final bool saving;
  final ValueChanged<int> onPage;
  final ValueChanged<String> onRemove;
  final ValueChanged<ReaderMark> onEdit;

  @override
  Widget build(BuildContext context) => ListView.builder(
    padding: const EdgeInsets.all(12),
    itemCount: marks.isEmpty ? 2 : marks.length + 1,
    itemBuilder: (context, index) {
      if (index == 0) {
        return Text(
          'یادداشت‌ها و نشانک‌ها',
          style: Theme.of(context).textTheme.titleMedium,
        );
      }
      if (marks.isEmpty) {
        return const Padding(
          padding: EdgeInsets.all(16),
          child: Text('هنوز نشانه‌ای ثبت نشده است.'),
        );
      }
      final mark = marks[index - 1];
      return Card(
        key: ValueKey(mark.id),
        child: ListTile(
          leading: CircleAvatar(
            radius: 6,
            backgroundColor: _colors[mark.color.index],
          ),
          title: Text(
            mark.note.isNotEmpty
                ? mark.note
                : switch (mark.kind) {
                    MarkKind.highlight => 'هایلایت',
                    MarkKind.underline => 'زیرخط',
                    MarkKind.bookmark => 'نشانک',
                    MarkKind.ink => 'دست‌نویس',
                    MarkKind.note => 'یادداشت',
                  },
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text('صفحه ${mark.page}'),
          onTap: () => onPage(mark.page),
          trailing: PopupMenuButton<String>(
            enabled: !saving,
            tooltip: 'گزینه‌های نشانه',
            onSelected: (action) {
              if (action == 'edit') {
                onEdit(mark);
              } else if (action == 'delete') {
                onRemove(mark.id);
              }
            },
            itemBuilder: (_) => [
              if (mark.kind == MarkKind.note)
                const PopupMenuItem(
                  value: 'edit',
                  child: Text('ویرایش یادداشت'),
                ),
              const PopupMenuItem(value: 'delete', child: Text('حذف نشانه')),
            ],
            icon: const Gr8Icon(Gr8Glyph.ellipsis),
          ),
        ),
      );
    },
  );
}

class _NoteEditor extends StatefulWidget {
  const _NoteEditor({this.initial = ''});
  final String initial;
  @override
  State<_NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<_NoteEditor> {
  late final _controller = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('افزودن یادداشت', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            minLines: 3,
            maxLines: 5,
            maxLength: 2000,
            decoration: const InputDecoration(
              hintText: 'یادداشت خود را بنویسید',
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, _controller.text),
            child: const Text('ذخیره یادداشت'),
          ),
        ],
      ),
    ),
  );
}

class _SearchDialog extends StatefulWidget {
  const _SearchDialog({required this.bloc});
  final ReaderBloc bloc;
  @override
  State<_SearchDialog> createState() => _SearchDialogState();
}

class _SearchDialogState extends State<_SearchDialog> {
  final _controller = TextEditingController();
  bool _busy = false;
  ReaderSearchResult? _result;

  Future<void> _run() async {
    if (_busy || _controller.text.trim().isEmpty) return;
    setState(() {
      _busy = true;
      _result = null;
    });
    final result = await widget.bloc.search(_controller.text);
    if (mounted) {
      setState(() {
        _busy = false;
        _result = result;
      });
    }
  }

  @override
  void dispose() {
    widget.bloc.cancelSearch();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<ReaderBloc, ReaderState>(
    bloc: widget.bloc,
    builder: (context, state) => AlertDialog(
      title: const Text('جست‌وجو در سند'),
      content: SizedBox(
        width: 360,
        height: 320,
        child: state.stage == ReaderStage.blocked
            ? const Center(child: Text('دسترسی متوقف شد'))
            : Column(
                children: [
                  TextField(
                    controller: _controller,
                    maxLength: 100,
                    autofocus: true,
                    onSubmitted: (_) => unawaited(_run()),
                    decoration: const InputDecoration(
                      hintText: 'عبارت مورد نظر',
                    ),
                  ),
                  FilledButton(
                    onPressed: _busy ? null : _run,
                    child: const Text('جست‌وجو'),
                  ),
                  if (_busy) const LinearProgressIndicator(),
                  if (_result case final result?)
                    Expanded(
                      child: ListView(
                        children: [
                          if (!result.complete)
                            const Text('نتایج محدود یا ناقص است.'),
                          if (result.hits.isEmpty) const Text('متنی یافت نشد.'),
                          for (final hit in result.hits)
                            ListTile(
                              title: Text(hit.preview),
                              subtitle: Text('صفحه ${hit.page}'),
                              onTap: () => Navigator.pop(context, hit),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
      ),
    ),
  );
}
