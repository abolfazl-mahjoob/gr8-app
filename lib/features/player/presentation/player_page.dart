import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/security/visual_protection_lab.dart';
import '../../../core/security/learner_lifecycle.dart';
import '../../../core/security/windows_capture_lease.dart';
import '../../../design_system/components/gr8_brand_mark.dart';
import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/tokens/brand_assets.dart';
import '../../../design_system/tokens/brand_colors.dart';
import '../domain/playback.dart';
import 'playback_bloc.dart';
import 'player_controls.dart';

class PlayerPage extends StatefulWidget {
  const PlayerPage({
    required this.createBloc,
    this.embedded = false,
    this.audio = false,
    this.onFocus,
    super.key,
  });

  final bool embedded;
  final bool audio;
  final VoidCallback? onFocus;

  final PlaybackBloc Function() createBloc;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> with WidgetsBindingObserver {
  late PlaybackBloc _bloc;
  late final WindowsCaptureLease _capture;
  bool _retrying = false;
  Future<void>? _retryClose;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _capture = WindowsCaptureLease(enabled: !widget.audio);
    _bloc = widget.createBloc();
    unawaited(_start());
  }

  Future<void> _start() async {
    final bloc = _bloc;
    final protected = await _capture.acquire();
    if (!mounted || !identical(bloc, _bloc)) return;
    if (!protected) {
      await bloc.block(PlaybackProblem.unavailable);
      return;
    }
    await bloc.start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (shouldEndLearnerSession(state)) {
      unawaited(_bloc.block(PlaybackProblem.unavailable));
    }
  }

  Future<void> _retry() async {
    if (_retrying) return;
    _retrying = true;
    await (_retryClose = _bloc.close());
    if (!mounted) return;
    setState(() {
      _bloc = widget.createBloc();
      _retrying = false;
      _retryClose = null;
    });
    unawaited(_start());
  }

  Future<void> _disposePlayback() async {
    try {
      if (_retrying) {
        await _retryClose;
      } else {
        await _bloc.close();
      }
    } finally {
      await _capture.release();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_disposePlayback());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<PlaybackBloc, PlaybackState>(
        bloc: _bloc,
        builder: (context, state) => PlayerExperience(
          key: ObjectKey(_bloc),
          embedded: widget.embedded,
          audio: widget.audio,
          externalFocus: widget.onFocus,
          state: state,
          surface: _bloc.driver?.surface() ?? const SizedBox.expand(),
          onToggle: () => unawaited(_bloc.toggle()),
          onSeek: (value) => unawaited(_bloc.seek(value)),
          onRate: (value) => unawaited(_bloc.setRate(value)),
          onVolume: (value) => unawaited(_bloc.setVolume(value)),
          onQuality: (value) => unawaited(_bloc.selectRendition(value)),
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
    this.onQuality,
    this.embedded = false,
    this.audio = false,
    this.externalFocus,
    super.key,
  });

  final bool embedded;
  final bool audio;
  final VoidCallback? externalFocus;
  final PlaybackState state;
  final Widget surface;
  final VoidCallback onToggle;
  final ValueChanged<Duration> onSeek;
  final ValueChanged<double> onRate;
  final ValueChanged<double> onVolume;
  final VoidCallback onResume;
  final VoidCallback onRetry;
  final ValueChanged<int?>? onQuality;

  @override
  State<PlayerExperience> createState() => _PlayerExperienceState();
}

class _PlayerExperienceState extends State<PlayerExperience> {
  static const _labEnabled = bool.fromEnvironment(
    'GR8_VISUAL_PROTECTION_DEMO',
  );
  final _lab = VisualProtectionLabController();
  bool _focusMode = false;
  bool _controls = true;
  bool _deckFocused = false;
  bool _keyboardMode = false;
  bool _interacting = false;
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
        widget.state.frame.buffering != oldWidget.state.frame.buffering ||
        widget.state.stage != oldWidget.state.stage) {
      if (!widget.state.frame.playing || widget.state.frame.buffering) {
        _controls = true;
      }
      if (widget.state.stage != PlaybackStage.ready) {
        _interacting = false;
        _deckFocused = false;
      }
      _schedule();
    }
  }

  void _schedule() {
    _hide?.cancel();
    if (!widget.audio &&
        widget.state.stage == PlaybackStage.ready &&
        widget.state.frame.playing &&
        !widget.state.frame.buffering &&
        !(_deckFocused && _keyboardMode) &&
        !_interacting) {
      _hide = Timer(const Duration(seconds: 4), () {
        if (mounted && !(_deckFocused && _keyboardMode) && !_interacting) {
          setState(() => _controls = false);
        }
      });
    }
  }

  void _reveal() {
    if (!_controls) setState(() => _controls = true);
    _schedule();
  }

  void _pointerActivity() {
    _keyboardMode = false;
    _reveal();
  }

  void _toggleFocus() {
    setState(() => _focusMode = !_focusMode);
    widget.externalFocus?.call();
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
    _lab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final ready = state.stage == PlaybackStage.ready;
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: const ColorScheme.dark(
          primary: BrandColors.darkAccent,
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
                    const SingleActivator(LogicalKeyboardKey.keyK): () {
                      _reveal();
                      widget.onToggle();
                    },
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
                if (ready && event is KeyDownEvent) {
                  _keyboardMode = true;
                  _reveal();
                }
                return KeyEventResult.ignored;
              },
              child: Column(
                children: [
                  if (!widget.embedded && (!_focusMode || !ready))
                    _PlayerHeader(title: ready ? state.title : 'پلیر GR8'),
                  Expanded(
                    child: Center(
                      key: const Key('player-content-viewport'),
                      child: ready
                          ? _stage(state)
                          : _PlaybackNotice(
                              state: state,
                              onRetry: widget.onRetry,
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
  }

  Widget _stage(PlaybackState state) {
    final frame = state.frame;
    final aspect = widget.audio
        ? 1.15
        : frame.aspectRatio.isFinite && frame.aspectRatio > 0
        ? frame.aspectRatio.clamp(0.25, 4).toDouble()
        : 16 / 9;
    return AspectRatio(
      key: const Key('player-video-stage'),
      aspectRatio: aspect,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return MouseRegion(
            onHover: (_) => _pointerActivity(),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (widget.audio)
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: RadialGradient(
                        colors: [Color(0xFF254E9F), Color(0xFF0C1426)],
                        radius: 1.1,
                      ),
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Gr8Icon(
                              Gr8Glyph.headphones,
                              color: Colors.white,
                              size: 60,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              state.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'درس صوتی',
                              style: TextStyle(color: Colors.white60),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  widget.surface,
                if (!widget.audio && _labEnabled)
                  VisualProtectionLabSurface(controller: _lab),
                GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: _pointerActivity,
                  onDoubleTapDown: (details) {
                    _skip(
                      details.localPosition.dx < constraints.maxWidth / 2
                          ? -10
                          : 10,
                    );
                  },
                  onDoubleTap: () {},
                ),
                // Keep the entire watermark above the transport, including
                // while seeking or changing focus mode.
                Positioned.fill(
                  bottom: constraints.maxHeight * 0.48,
                  child: IgnorePointer(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: AnimatedAlign(
                        alignment: _positions[_watermarkPosition],
                        duration: const Duration(milliseconds: 350),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Text(
                              state.watermark,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (frame.buffering)
                  const Center(child: CircularProgressIndicator())
                else if (_controls && !frame.playing && !widget.audio)
                  Center(
                    child: IconButton(
                      tooltip: 'شروع یا ادامه پخش',
                      onPressed: widget.onToggle,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                        minimumSize: const Size.square(48),
                      ),
                      icon: const Gr8Icon(
                        Gr8Glyph.play,
                        color: Colors.white,
                        size: 26,
                        filled: true,
                      ),
                    ),
                  ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: IgnorePointer(
                    ignoring: !_controls,
                    child: ExcludeSemantics(
                      excluding: !_controls,
                      child: ExcludeFocus(
                        excluding: !_controls,
                        child: AnimatedOpacity(
                          key: const Key('player-controls-opacity'),
                          opacity: _controls ? 1 : 0,
                          duration: const Duration(milliseconds: 180),
                          child: Listener(
                            onPointerDown: (_) => _pointerActivity(),
                            child: _deck(state),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (!widget.audio && _labEnabled)
                  Positioned(
                    top: 4,
                    right: 4,
                    child: VisualProtectionLabControls(
                      controller: _lab,
                      maxWidth: (constraints.maxWidth - 8)
                          .clamp(0, 320)
                          .toDouble(),
                      maxHeight: (constraints.maxHeight - 8)
                          .clamp(0, 800)
                          .toDouble(),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _deck(PlaybackState state) => Focus(
    onFocusChange: (focused) {
      _deckFocused = focused;
      _schedule();
    },
    child: PlayerControls(
      position: state.frame.position,
      duration: state.frame.duration,
      buffer: state.frame.buffer,
      playing: state.frame.playing,
      rate: state.frame.rate,
      volume: state.frame.volume,
      onToggle: widget.onToggle,
      onSeek: widget.onSeek,
      onRate: widget.onRate,
      onVolume: widget.onVolume,
      renditions: state.renditions,
      selectedRendition: state.selectedRendition,
      automaticQuality: state.automaticQuality,
      switchingQuality: state.switchingQuality,
      onQuality: widget.onQuality,
      onFocus: _toggleFocus,
      focusMode: _focusMode,
      resume: state.resume,
      onResume: widget.onResume,
      onInteraction: (active) {
        _interacting = active;
        _schedule();
      },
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
              final router = GoRouter.maybeOf(context);
              if (router != null) {
                final path = router.routeInformationProvider.value.uri.path;
                router.go(
                  path == '/offline-player' ? '/downloads' : '/library',
                );
              }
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
            textAlign: TextAlign.start,
            style: const TextStyle(
              color: Colors.white,
              fontFamily: BrandAssets.enabled ? BrandAssets.bodyFamily : null,
              fontFamilyFallback: BrandAssets.enabled
                  ? [BrandAssets.numberFamily, ...BrandAssets.latinFallback]
                  : null,
              fontSize: 16,
              fontWeight: FontWeight.w400,
              height: 1.5,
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
          const Gr8Icon(Gr8Glyph.lock, size: 32, color: BrandColors.darkAccent),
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
