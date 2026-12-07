import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/components/gr8_brand_mark.dart';
import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/tokens/brand_colors.dart';
import '../domain/playback.dart';
import 'playback_bloc.dart';
import 'player_controls.dart';

class PlayerPage extends StatefulWidget {
  const PlayerPage({required this.createBloc, super.key});

  final PlaybackBloc Function() createBloc;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> with WidgetsBindingObserver {
  late PlaybackBloc _bloc;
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
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(_bloc.block(PlaybackProblem.unavailable));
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
  Widget build(BuildContext context) =>
      BlocBuilder<PlaybackBloc, PlaybackState>(
        bloc: _bloc,
        builder: (context, state) => PlayerExperience(
          key: ObjectKey(_bloc),
          state: state,
          surface: _bloc.driver?.surface() ?? const SizedBox.expand(),
          onToggle: () => unawaited(_bloc.toggle()),
          onSeek: (value) => unawaited(_bloc.seek(value)),
          onRate: (value) => unawaited(_bloc.setRate(value)),
          onVolume: (value) => unawaited(_bloc.setVolume(value)),
          onResume: () => unawaited(_bloc.resume()),
          onRetry: () => unawaited(_retry()),
        ),
      );
}

/// One immersive layout. The watermark belongs to the video stack, not the
/// controls, so focus mode and hiding the deck cannot remove it.
class PlayerExperience extends StatefulWidget {
  const PlayerExperience({
    required this.state,
    required this.surface,
    required this.onToggle,
    required this.onSeek,
    required this.onRate,
    required this.onVolume,
    required this.onResume,
    required this.onRetry,
    super.key,
  });

  final PlaybackState state;
  final Widget surface;
  final VoidCallback onToggle;
  final ValueChanged<Duration> onSeek;
  final ValueChanged<double> onRate;
  final ValueChanged<double> onVolume;
  final VoidCallback onResume;
  final VoidCallback onRetry;

  @override
  State<PlayerExperience> createState() => _PlayerExperienceState();
}

class _PlayerExperienceState extends State<PlayerExperience> {
  bool _focusMode = false;
  bool _controls = true;
  bool _deckFocused = false;
  Timer? _hide;
  Timer? _move;
  int _watermarkPosition = 0;

  static const _positions = [
    Alignment(-0.74, -0.65),
    Alignment(0.65, -0.25),
    Alignment(-0.55, -0.05),
    Alignment(0.55, -0.65),
  ];

  @override
  void initState() {
    super.initState();
    _move = Timer.periodic(const Duration(seconds: 13), (_) {
      if (!mounted || widget.state.stage != PlaybackStage.ready) return;
      setState(() => _watermarkPosition = (_watermarkPosition + 1) % 4);
    });
    _schedule();
  }

  @override
  void didUpdateWidget(covariant PlayerExperience oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state.frame.playing != oldWidget.state.frame.playing ||
        widget.state.stage != oldWidget.state.stage) {
      if (!widget.state.frame.playing) _controls = true;
      _schedule();
    }
  }

  void _schedule() {
    _hide?.cancel();
    if (widget.state.frame.playing && !_deckFocused) {
      _hide = Timer(const Duration(seconds: 4), () {
        if (mounted && !_deckFocused) setState(() => _controls = false);
      });
    }
  }

  void _reveal() {
    if (!_controls) setState(() => _controls = true);
    _schedule();
  }

  void _toggleFocus() {
    setState(() => _focusMode = !_focusMode);
    _reveal();
  }

  void _skip(int seconds) {
    _reveal();
    widget.onSeek(widget.state.frame.position + Duration(seconds: seconds));
  }

  @override
  void dispose() {
    _hide?.cancel();
    _move?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final ready = state.stage == PlaybackStage.ready;
    final frame = state.frame;
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: const ColorScheme.dark(
          primary: BrandColors.accent,
          surface: BrandColors.ink,
          onSurface: Colors.white,
        ),
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFF080B13),
        body: SafeArea(
          child: CallbackShortcuts(
            bindings: ready
                ? {
                    const SingleActivator(LogicalKeyboardKey.keyJ): () =>
                        _skip(-10),
                    const SingleActivator(LogicalKeyboardKey.keyL): () =>
                        _skip(10),
                    const SingleActivator(LogicalKeyboardKey.keyF):
                        _toggleFocus,
                    const SingleActivator(LogicalKeyboardKey.escape): () {
                      if (_focusMode) _toggleFocus();
                    },
                  }
                : const {},
            child: Focus(
              autofocus: true,
              onKeyEvent: (_, event) {
                if (ready && event is KeyDownEvent) _reveal();
                return KeyEventResult.ignored;
              },
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 900;
                  final compact = constraints.maxHeight < 460;
                  return Column(
                    children: [
                      if (!_focusMode || !ready)
                        _PlayerHeader(title: ready ? state.title : 'پلیر GR8'),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.all(wide && !_focusMode ? 22 : 0),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                              wide && !_focusMode ? 20 : 0,
                            ),
                            child: MouseRegion(
                              onHover: (_) => _reveal(),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (ready)
                                    Center(
                                      child: AspectRatio(
                                        aspectRatio:
                                            frame.aspectRatio.isFinite &&
                                                frame.aspectRatio > 0
                                            ? frame.aspectRatio
                                                  .clamp(0.25, 4)
                                                  .toDouble()
                                            : 16 / 9,
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            widget.surface,
                                            IgnorePointer(
                                              child: Padding(
                                                padding: const EdgeInsets.all(
                                                  14,
                                                ),
                                                child: AnimatedAlign(
                                                  alignment:
                                                      _positions[_watermarkPosition],
                                                  duration: const Duration(
                                                    milliseconds: 350,
                                                  ),
                                                  child: DecoratedBox(
                                                    decoration: BoxDecoration(
                                                      color: Colors.black
                                                          .withValues(
                                                            alpha: 0.35,
                                                          ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            5,
                                                          ),
                                                    ),
                                                    child: Padding(
                                                      padding:
                                                          const EdgeInsets.all(
                                                            6,
                                                          ),
                                                      child: Text(
                                                        state.watermark,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                          color: Colors.white70,
                                                          fontSize: 12,
                                                        ),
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
                                  if (ready)
                                    GestureDetector(
                                      behavior: HitTestBehavior.translucent,
                                      onTap: _reveal,
                                      onDoubleTapDown: (details) {
                                        final box = context.findRenderObject();
                                        if (box is RenderBox) {
                                          _skip(
                                            details.localPosition.dx <
                                                    box.size.width / 2
                                                ? -10
                                                : 10,
                                          );
                                        }
                                      },
                                      onDoubleTap: () {},
                                    ),
                                  if (ready && frame.buffering)
                                    const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  if (!ready)
                                    Center(
                                      child: _PlaybackNotice(
                                        state: state,
                                        onRetry: widget.onRetry,
                                      ),
                                    ),
                                  if (ready && _controls && !compact)
                                    Align(
                                      alignment: Alignment.bottomCenter,
                                      child: _deck(state),
                                    ),
                                  if (ready && _focusMode && _controls)
                                    Align(
                                      alignment: Alignment.topLeft,
                                      child: IconButton(
                                        tooltip: 'خروج از حالت تمرکز',
                                        color: Colors.white,
                                        onPressed: _toggleFocus,
                                        icon: const Gr8Icon(Gr8Glyph.x),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (ready && _controls && compact) _deck(state),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _deck(PlaybackState state) => Focus(
    onFocusChange: (focused) {
      _deckFocused = focused;
      _schedule();
    },
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1050),
        child: PlayerControls(
          title: state.title,
          position: state.frame.position,
          duration: state.frame.duration,
          playing: state.frame.playing,
          rate: state.frame.rate,
          volume: state.frame.volume,
          onToggle: widget.onToggle,
          onSeek: widget.onSeek,
          onRate: widget.onRate,
          onVolume: widget.onVolume,
          onFocus: _toggleFocus,
          resume: state.resume,
          onResume: widget.onResume,
        ),
      ),
    ),
  );
}

class _PlayerHeader extends StatelessWidget {
  const _PlayerHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    child: Row(
      children: [
        IconButton(
          tooltip: 'بازگشت',
          onPressed: () async {
            if (!await Navigator.of(context).maybePop() && context.mounted) {
              GoRouter.maybeOf(context)?.go('/library');
            }
          },
          icon: const Gr8Icon(Gr8Glyph.arrowRight, color: Colors.white),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const Gr8BrandMark(width: 62, onDarkSurface: true),
      ],
    ),
  );
}

class _PlaybackNotice extends StatelessWidget {
  const _PlaybackNotice({required this.state, required this.onRetry});

  final PlaybackState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (state.stage == PlaybackStage.loading) ...[
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          const Text(
            'در حال بررسی مجوز پخش',
            style: TextStyle(color: Colors.white),
          ),
        ] else ...[
          const Gr8Icon(Gr8Glyph.lock, size: 32, color: BrandColors.accent),
          const SizedBox(height: 16),
          Text(
            switch (state.problem) {
              PlaybackProblem.denied => 'دسترسی به این ویدیو مجاز نیست',
              PlaybackProblem.expired => 'مجوز پخش منقضی شده است',
              _ => 'پخش ویدیو متوقف شد',
            },
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: onRetry,
            child: const Text('بررسی دوباره دسترسی'),
          ),
        ],
      ],
    ),
  );
}
