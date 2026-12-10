import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/security/learner_lifecycle.dart';
import '../../../design_system/components/gr8_icon.dart';
import '../../library/domain/library.dart';
import '../domain/live.dart';
import 'live_bloc.dart';

/// Native track rendering belongs to the reviewed transport adapter. Only
/// admitted tracks from the active learner session reach this boundary.
typedef LiveTrackBuilder =
    Widget Function(BuildContext context, LiveSession session, String track);

typedef LiveDevicePanelBuilder =
    Widget Function(BuildContext context, LiveSession session);

final class LiveClient {
  const LiveClient({
    required this.access,
    required this.trackBuilder,
    this.devicePanelBuilder,
  });

  final LiveAccess access;
  final LiveTrackBuilder trackBuilder;
  final LiveDevicePanelBuilder? devicePanelBuilder;
}

class LivePage extends StatefulWidget {
  const LivePage({
    required this.library,
    required this.client,
    required this.lesson,
    required this.onFocus,
    this.focused = false,
    required this.onLeave,
    super.key,
  });

  final LibrarySource library;
  final LiveClient client;
  final LessonRef lesson;
  final VoidCallback onFocus;
  final bool focused;
  final VoidCallback onLeave;

  @override
  State<LivePage> createState() => _LivePageState();
}

class _LivePageState extends State<LivePage> with WidgetsBindingObserver {
  late final LiveBloc _bloc;
  final _message = TextEditingController();
  final _note = TextEditingController();
  int _tab = 0;
  bool _devices = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bloc = LiveBloc(widget.library, widget.client.access, widget.lesson);
    unawaited(_bloc.start());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (shouldEndLearnerSession(state)) {
      unawaited(_bloc.block());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _message.dispose();
    _note.dispose();
    unawaited(_bloc.close());
    super.dispose();
  }

  void _command(
    LiveCommandKind kind, {
    bool enabled = true,
    String value = '',
  }) {
    unawaited(_bloc.perform((kind: kind, enabled: enabled, value: value)));
  }

  void _leave() {
    // Block media and commands synchronously; transport cleanup must not
    // trap a learner on this page if the network is unavailable.
    unawaited(_bloc.block());
    widget.onLeave();
  }

  void _toggleFocus() => widget.onFocus();

  @override
  Widget build(BuildContext context) => BlocConsumer<LiveBloc, LiveState>(
    bloc: _bloc,
    listener: (context, state) {
      if (state.stage == LiveStage.blocked || state.stage == LiveStage.ended) {
        _message.clear();
        _note.clear();
        _devices = false;
      } else if (state.snapshot?.canNote != true) {
        _note.clear();
      }
    },
    builder: (context, state) {
      final snapshot = state.snapshot;
      if (state.stage == LiveStage.loading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot == null) {
        return _status(
          state.stage == LiveStage.ended
              ? 'کلاس به پایان رسیده است'
              : 'دسترسی به کلاس برقرار نیست',
        );
      }
      if (snapshot.phase == LivePhase.waiting ||
          snapshot.phase == LivePhase.ready) {
        return _prejoin(snapshot, state.busy);
      }
      return LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 850;
          final landscape = constraints.maxHeight < 420;
          final panel = !widget.focused && !landscape;
          return Column(
            children: [
              if (!widget.focused) _header(snapshot),
              Expanded(
                child: wide
                    ? Row(
                        children: [
                          if (panel)
                            SizedBox(
                              width: 300,
                              child: Column(
                                children: [
                                  if (_hasInstructorInset(snapshot))
                                    SizedBox(
                                      height: 140,
                                      child: _instructorInset(snapshot),
                                    ),
                                  Expanded(child: _panel(snapshot, state)),
                                ],
                              ),
                            ),
                          Expanded(
                            child: _stage(snapshot, separateInset: panel),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          Expanded(
                            flex: panel ? 3 : 1,
                            child: _stage(snapshot),
                          ),
                          if (panel)
                            Expanded(flex: 4, child: _panel(snapshot, state)),
                        ],
                      ),
              ),
              if (_devices && _bloc.deviceSession != null) _devicePanel(),
              _controls(snapshot, state),
            ],
          );
        },
      );
    },
  );

  Widget _status(String message) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Gr8Icon(Gr8Glyph.info, size: 36),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _leave,
            child: const Text('بازگشت به دوره'),
          ),
        ],
      ),
    ),
  );

  Widget _prejoin(LiveSnapshot value, bool busy) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 150,
              decoration: BoxDecoration(
                color: const Color(0xff171e2b),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Center(
                child: Gr8Icon(Gr8Glyph.user, size: 54, color: Colors.white70),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              value.title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text(value.instructor, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            const Text(
              'ورود با میکروفون و دوربین خاموش',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            if (value.scheduledAt case final scheduled?)
              Text(
                MaterialLocalizations.of(
                  context,
                ).formatFullDate(scheduled.toLocal()),
                textAlign: TextAlign.center,
              ),
            if (widget.client.devicePanelBuilder != null &&
                value.phase == LivePhase.ready &&
                _bloc.deviceSession != null) ...[
              OutlinedButton.icon(
                onPressed: busy
                    ? null
                    : () => setState(() => _devices = !_devices),
                icon: const Gr8Icon(Gr8Glyph.settings2),
                label: const Text('آزمایش دوربین و صدا'),
              ),
              if (_devices) _devicePanel(),
            ],
            if (value.phase == LivePhase.waiting)
              OutlinedButton(
                onPressed: busy ? null : () => unawaited(_bloc.refresh()),
                child: const Text('کلاس هنوز شروع نشده · بررسی دوباره'),
              )
            else
              FilledButton(
                key: const Key('live-join'),
                onPressed: busy
                    ? null
                    : () {
                        setState(() => _devices = false);
                        unawaited(_bloc.join());
                      },
                child: const Text('ورود به کلاس'),
              ),
            TextButton(onPressed: _leave, child: const Text('بازگشت به دوره')),
          ],
        ),
      ),
    ),
  );

  Widget _header(LiveSnapshot value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(
                value.instructor,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        Text(
          value.phase == LivePhase.reconnecting ? 'اتصال مجدد' : '● زنده',
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
        if (value.startedAt case final started?)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: _LiveElapsed(started: started),
          ),
        if (value.quality case final quality?)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: Text('اتصال $quality/4'),
          ),
      ],
    ),
  );

  Widget _devicePanel() {
    final session = _bloc.deviceSession;
    final builder = widget.client.devicePanelBuilder;
    if (session == null || builder == null) return const SizedBox.shrink();
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 160),
      child: SingleChildScrollView(child: builder(context, session)),
    );
  }

  bool _hasInstructorInset(LiveSnapshot value) =>
      _bloc.session != null &&
      !value.audioOnly &&
      value.primaryTrack != null &&
      value.instructorTrack != null &&
      value.primaryTrack != value.instructorTrack;

  Widget _instructorInset(LiveSnapshot value) => Padding(
    padding: const EdgeInsets.all(8),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: widget.client.trackBuilder(
        context,
        _bloc.session!,
        value.instructorTrack!,
      ),
    ),
  );

  Widget _stage(LiveSnapshot value, {bool separateInset = false}) {
    final source = _bloc.session;
    final track = value.primaryTrack ?? value.instructorTrack;
    return Padding(
      padding: const EdgeInsets.all(8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: ColoredBox(
          color: const Color(0xff10151e),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (source != null && track != null && !value.audioOnly)
                KeyedSubtree(
                  key: ValueKey(track),
                  child: widget.client.trackBuilder(context, source, track),
                )
              else
                Center(
                  child: Text(
                    value.phase == LivePhase.reconnecting
                        ? 'در حال بازیابی اتصال...'
                        : value.audioOnly
                        ? 'حالت دریافت صوت'
                        : 'در انتظار تصویر مدرس',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
              if (!separateInset && _hasInstructorInset(value))
                PositionedDirectional(
                  top: 8,
                  end: 8,
                  width: 112,
                  height: 72,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: widget.client.trackBuilder(
                      context,
                      source!,
                      value.instructorTrack!,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _panel(LiveSnapshot value, LiveState state) => Padding(
    padding: const EdgeInsets.all(8),
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (index, label) in [
                  (0, 'گفتگو'),
                  (1, 'افراد'),
                  (2, 'جلسه'),
                  if (value.canNote) (3, 'یادداشت'),
                ])
                  TextButton(
                    onPressed: () => setState(() => _tab = index),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontWeight: _tab == index
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: switch (_tab) {
              1 => ListView(
                children: [
                  for (final person in value.participants)
                    ListTile(
                      leading: const Gr8Icon(Gr8Glyph.user),
                      title: Text(person.name),
                      subtitle: person.instructor ? const Text('مدرس') : null,
                    ),
                ],
              ),
              2 => ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Text(value.title),
                  Text('مدرس: ${value.instructor}'),
                  if (value.poll case final poll?) ...[
                    const SizedBox(height: 12),
                    Text(poll.question),
                    for (final option in poll.options)
                      OutlinedButton(
                        onPressed:
                            state.busy ||
                                value.phase != LivePhase.connected ||
                                poll.selected != null
                            ? null
                            : () => _command(
                                LiveCommandKind.vote,
                                value: option.id,
                              ),
                        child: Text(
                          option.id == poll.selected
                              ? '✓ ${option.label}'
                              : option.label,
                        ),
                      ),
                  ],
                ],
              ),
              3 when value.canNote => ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  TextField(
                    controller: _note,
                    maxLength: 2000,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'یادداشت شخصی',
                    ),
                  ),
                  FilledButton(
                    onPressed: state.busy || value.phase != LivePhase.connected
                        ? null
                        : () => _command(
                            LiveCommandKind.note,
                            value: _note.text.trim(),
                          ),
                    child: const Text('ذخیره یادداشت'),
                  ),
                ],
              ),
              _ => ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  for (final message in value.messages)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            message.author,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          Text(message.text),
                        ],
                      ),
                    ),
                  if (value.messages.isEmpty)
                    const Text('هنوز پیامی در گفتگو نیست.'),
                ],
              ),
            },
          ),
          if (_tab == 0 && value.canChat)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('live-chat'),
                      controller: _message,
                      maxLength: 2000,
                      decoration: const InputDecoration(
                        hintText: 'پیام خود را بنویسید',
                        counterText: '',
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'ارسال پیام',
                    onPressed: state.busy || value.phase != LivePhase.connected
                        ? null
                        : () async {
                            final text = _message.text.trim();
                            if (text.isEmpty) return;
                            await _bloc.perform((
                              kind: LiveCommandKind.chat,
                              enabled: true,
                              value: text,
                            ));
                            if (mounted &&
                                _bloc.state.stage == LiveStage.available &&
                                _message.text.trim() == text) {
                              _message.clear();
                            }
                          },
                    icon: const Gr8Icon(Gr8Glyph.arrowLeft),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );

  Widget _controls(LiveSnapshot value, LiveState state) {
    final active = !state.busy && value.phase == LivePhase.connected;
    return Material(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    if (value.canMicrophone)
                      IconButton(
                        tooltip: value.microphone
                            ? 'قطع میکروفون'
                            : 'روشن کردن میکروفون',
                        onPressed: active
                            ? () => _command(
                                LiveCommandKind.microphone,
                                enabled: !value.microphone,
                              )
                            : null,
                        icon: Gr8Icon(
                          value.microphone ? Gr8Glyph.mic : Gr8Glyph.micOff,
                        ),
                      ),
                    if (value.canCamera)
                      IconButton(
                        tooltip: value.camera
                            ? 'خاموش کردن دوربین'
                            : 'روشن کردن دوربین',
                        onPressed: active
                            ? () => _command(
                                LiveCommandKind.camera,
                                enabled: !value.camera,
                              )
                            : null,
                        icon: Gr8Icon(
                          value.camera ? Gr8Glyph.video : Gr8Glyph.videoOff,
                        ),
                      ),
                    if (value.canRaiseHand)
                      IconButton(
                        tooltip: value.hand
                            ? 'پایین آوردن دست'
                            : 'بالا بردن دست',
                        onPressed: active
                            ? () => _command(
                                LiveCommandKind.hand,
                                enabled: !value.hand,
                              )
                            : null,
                        icon: Gr8Icon(
                          Gr8Glyph.hand,
                          color: value.hand
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                      ),
                    if (value.canAudioOnly)
                      IconButton(
                        tooltip: value.audioOnly
                            ? 'دریافت تصویر'
                            : 'حالت کم‌مصرف',
                        onPressed: active
                            ? () => _command(
                                LiveCommandKind.audioOnly,
                                enabled: !value.audioOnly,
                              )
                            : null,
                        icon: Gr8Icon(
                          Gr8Glyph.headphones,
                          color: value.audioOnly
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                      ),
                    if (widget.client.devicePanelBuilder != null)
                      IconButton(
                        tooltip: 'تنظیمات دستگاه',
                        onPressed: active
                            ? () => setState(() => _devices = !_devices)
                            : null,
                        icon: const Gr8Icon(Gr8Glyph.settings2),
                      ),
                    IconButton(
                      tooltip: widget.focused ? 'خروج از تمرکز' : 'حالت تمرکز',
                      onPressed: _toggleFocus,
                      icon: Gr8Icon(
                        widget.focused ? Gr8Glyph.minimize : Gr8Glyph.maximize,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              key: const Key('live-leave'),
              tooltip: 'خروج از کلاس',
              onPressed: _leave,
              color: Theme.of(context).colorScheme.error,
              icon: const Gr8Icon(Gr8Glyph.logOut),
            ),
          ],
        ),
      ),
    );
  }
}

/// The clock is mounted only while the live header is visible, and does not
/// rebuild native tracks, chat, or controls.
class _LiveElapsed extends StatefulWidget {
  const _LiveElapsed({required this.started});
  final DateTime started;

  @override
  State<_LiveElapsed> createState() => _LiveElapsedState();
}

class _LiveElapsedState extends State<_LiveElapsed> {
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  String _elapsed(DateTime started) {
    final duration = DateTime.now().difference(started);
    final seconds = duration.isNegative ? 0 : duration.inSeconds;
    final hours = (seconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = (seconds ~/ 60 % 60).toString().padLeft(2, '0');
    final remainder = (seconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$remainder';
  }

  @override
  Widget build(BuildContext context) => Text(_elapsed(widget.started));
}
