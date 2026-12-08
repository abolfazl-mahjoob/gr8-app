import 'package:flutter/material.dart';

import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/tokens/brand_assets.dart';
import '../../../design_system/tokens/brand_colors.dart';
import '../domain/video_playback.dart';

/// Thin, content-first transport. The slider previews locally and only
/// commits a drag once; protected playback never receives a flood of seeks.
class PlayerControls extends StatefulWidget {
  const PlayerControls({
    required this.position,
    required this.duration,
    required this.playing,
    required this.rate,
    required this.onToggle,
    required this.onSeek,
    required this.onRate,
    required this.onFocus,
    this.buffer = Duration.zero,
    this.volume = 100,
    this.onVolume,
    this.resume,
    this.onResume,
    this.focusMode = false,
    this.renditions = const [],
    this.selectedRendition,
    this.automaticQuality = false,
    this.switchingQuality = false,
    this.onQuality,
    this.onInteraction,
    super.key,
  });

  final Duration position;
  final Duration duration;
  final Duration buffer;
  final bool playing;
  final double rate;
  final double volume;
  final Duration? resume;
  final bool focusMode;
  final List<PlaybackRendition> renditions;
  final int? selectedRendition;
  final bool automaticQuality;
  final bool switchingQuality;
  final ValueChanged<int?>? onQuality;
  final VoidCallback onToggle;
  final ValueChanged<Duration> onSeek;
  final ValueChanged<double> onRate;
  final ValueChanged<double>? onVolume;
  final VoidCallback onFocus;
  final VoidCallback? onResume;
  final ValueChanged<bool>? onInteraction;

  @override
  State<PlayerControls> createState() => _PlayerControlsState();
}

class _PlayerControlsState extends State<PlayerControls> {
  double? _drag;
  double? _hover;
  bool _menuOpen = false;
  final _menu = MenuController();

  String _time(double milliseconds) {
    final seconds = (milliseconds / 1000).floor().clamp(0, 359999);
    final hours = seconds ~/ 3600;
    final minutes = (seconds ~/ 60 % 60).toString().padLeft(2, '0');
    final rest = (seconds % 60).toString().padLeft(2, '0');
    return hours == 0 ? '$minutes:$rest' : '$hours:$minutes:$rest';
  }

  void _hold() => widget.onInteraction?.call(_menuOpen || _drag != null);

  void _seek(double milliseconds, double end) {
    widget.onSeek(Duration(milliseconds: milliseconds.clamp(0, end).round()));
  }

  @override
  Widget build(BuildContext context) {
    final end = widget.duration.inMilliseconds.clamp(1, 359999000).toDouble();
    final current = widget.position.inMilliseconds.clamp(0, end).toDouble();
    final value = (_drag ?? current).clamp(0, end).toDouble();
    final buffer = widget.buffer.inMilliseconds.clamp(value, end).toDouble();
    final enabled = widget.duration > Duration.zero;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, Color(0xE6000000)],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 2, 8, 4),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final narrow = constraints.maxWidth < 560;
              final tiny = constraints.maxWidth < 300;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 24,
                    child: MouseRegion(
                      onHover: (event) {
                        final width = (constraints.maxWidth - 24).clamp(
                          1,
                          10000,
                        );
                        final fraction = (event.localPosition.dx - 12) / width;
                        setState(
                          () => _hover =
                              fraction.clamp(0.0, 1.0).toDouble() * end,
                        );
                      },
                      onExit: (_) => setState(() => _hover = null),
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 3,
                          activeTrackColor: BrandColors.primary,
                          inactiveTrackColor: Colors.white24,
                          secondaryActiveTrackColor: Colors.white54,
                          thumbColor: BrandColors.darkAccent,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 5,
                          ),
                          overlayShape: const RoundSliderOverlayShape(
                            overlayRadius: 12,
                          ),
                          showValueIndicator: ShowValueIndicator.onDrag,
                          valueIndicatorColor: BrandColors.ink,
                          valueIndicatorTextStyle: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontFamily: BrandAssets.enabled
                                ? BrandAssets.numberFamily
                                : null,
                            fontFamilyFallback: BrandAssets.latinFallback,
                          ),
                        ),
                        child: Slider(
                          key: const Key('player-seek'),
                          value: value,
                          max: end,
                          secondaryTrackValue: buffer,
                          label: _time(value),
                          onChangeStart: enabled
                              ? (next) {
                                  setState(() => _drag = next);
                                  _hold();
                                }
                              : null,
                          onChanged: enabled
                              ? (next) {
                                  if (_drag == null) {
                                    _seek(next, end);
                                  } else {
                                    setState(() => _drag = next);
                                  }
                                }
                              : null,
                          onChangeEnd: enabled
                              ? (next) {
                                  setState(() => _drag = null);
                                  _seek(next, end);
                                  _hold();
                                }
                              : null,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 48,
                    child: Row(
                      children: [
                        if (!tiny)
                          _PlayerButton(
                            tooltip: '۱۰ ثانیه عقب',
                            glyph: Gr8Glyph.skipBack10,
                            onPressed: enabled
                                ? () => _seek(current - 10000, end)
                                : null,
                          ),
                        _PlayerButton(
                          tooltip: widget.playing ? 'مکث' : 'پخش',
                          glyph: widget.playing
                              ? Gr8Glyph.pause
                              : Gr8Glyph.play,
                          onPressed: widget.onToggle,
                          primary: true,
                        ),
                        if (!tiny)
                          _PlayerButton(
                            tooltip: '۱۰ ثانیه جلو',
                            glyph: Gr8Glyph.skipForward10,
                            onPressed: enabled
                                ? () => _seek(current + 10000, end)
                                : null,
                          ),
                        Expanded(
                          child: tiny
                              ? const SizedBox()
                              : FittedBox(
                                  alignment: Alignment.centerLeft,
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '${_time(_drag ?? _hover ?? current)} / '
                                    '${_time(widget.duration.inMilliseconds.toDouble())}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontFamily: BrandAssets.enabled
                                          ? BrandAssets.numberFamily
                                          : null,
                                      fontFamilyFallback:
                                          BrandAssets.latinFallback,
                                      fontWeight: FontWeight.w500,
                                      height: 1.2,
                                    ),
                                  ),
                                ),
                        ),
                        if (!narrow && widget.onVolume != null)
                          _PlayerButton(
                            tooltip: widget.volume == 0
                                ? 'فعال‌کردن صدا'
                                : 'قطع صدا',
                            glyph: widget.volume == 0
                                ? Gr8Glyph.volumeX
                                : Gr8Glyph.volume2,
                            onPressed: () =>
                                widget.onVolume!(widget.volume == 0 ? 100 : 0),
                          ),
                        _settings(),
                        _PlayerButton(
                          tooltip: widget.focusMode
                              ? 'خروج از حالت تمرکز'
                              : 'حالت تمرکز',
                          glyph: widget.focusMode
                              ? Gr8Glyph.minimize
                              : Gr8Glyph.maximize,
                          onPressed: widget.onFocus,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _settings() => Directionality(
    textDirection: TextDirection.rtl,
    child: MenuAnchor(
      controller: _menu,
      style: const MenuStyle(
        backgroundColor: WidgetStatePropertyAll(BrandColors.ink),
        surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
      ),
      onOpen: () {
        _menuOpen = true;
        _hold();
      },
      onClose: () {
        _menuOpen = false;
        _hold();
      },
      menuChildren: [
        if (widget.onQuality != null && widget.renditions.length > 1)
          SubmenuButton(
            leadingIcon: const Gr8Icon(Gr8Glyph.settings2),
            menuChildren: [
              MenuItemButton(
                leadingIcon: SizedBox(
                  width: 20,
                  child: widget.automaticQuality
                      ? const Gr8Icon(Gr8Glyph.check)
                      : null,
                ),
                onPressed: widget.switchingQuality
                    ? null
                    : () => widget.onQuality!(null),
                child: const Text('خودکار'),
              ),
              for (final rendition in widget.renditions)
                MenuItemButton(
                  leadingIcon: SizedBox(
                    width: 20,
                    child:
                        !widget.automaticQuality &&
                            rendition.id == widget.selectedRendition
                        ? const Gr8Icon(Gr8Glyph.check)
                        : null,
                  ),
                  onPressed: widget.switchingQuality
                      ? null
                      : () => widget.onQuality!(rendition.id),
                  child: Text(
                    rendition.label,
                    textDirection: TextDirection.ltr,
                  ),
                ),
            ],
            child: Text(
              widget.switchingQuality ? 'در حال تغییر کیفیت' : 'کیفیت تصویر',
            ),
          ),
        SubmenuButton(
          leadingIcon: const Gr8Icon(Gr8Glyph.play),
          menuChildren: [
            for (final rate in [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0])
              MenuItemButton(
                leadingIcon: SizedBox(
                  width: 20,
                  child: rate == widget.rate
                      ? const Gr8Icon(
                          Gr8Glyph.check,
                          color: BrandColors.darkAccent,
                        )
                      : null,
                ),
                onPressed: () => widget.onRate(rate),
                child: Text('${rate}x'),
              ),
          ],
          child: Text('سرعت پخش · ${widget.rate}x'),
        ),
        if (widget.onVolume != null)
          SubmenuButton(
            leadingIcon: const Gr8Icon(Gr8Glyph.volume2),
            menuChildren: [
              for (final volume in [0.0, 25.0, 50.0, 75.0, 100.0])
                MenuItemButton(
                  leadingIcon: SizedBox(
                    width: 20,
                    child: volume == widget.volume
                        ? const Gr8Icon(
                            Gr8Glyph.check,
                            color: BrandColors.darkAccent,
                          )
                        : null,
                  ),
                  onPressed: () => widget.onVolume!(volume),
                  child: Text('${volume.round()}%'),
                ),
            ],
            child: Text('صدا · ${widget.volume.round()}٪'),
          ),
        if (widget.resume != null &&
            widget.onResume != null &&
            widget.duration > Duration.zero)
          MenuItemButton(
            leadingIcon: const Gr8Icon(Gr8Glyph.refreshCw),
            onPressed: widget.onResume,
            child: const Text('ادامه از آخرین موقعیت'),
          ),
      ],
      builder: (context, controller, child) => _PlayerButton(
        tooltip: 'تنظیمات پخش',
        glyph: Gr8Glyph.settings2,
        onPressed: () {
          if (controller.isOpen) {
            controller.close();
          } else {
            controller.open();
          }
        },
      ),
    ),
  );
}

class _PlayerButton extends StatelessWidget {
  const _PlayerButton({
    required this.tooltip,
    required this.glyph,
    required this.onPressed,
    this.primary = false,
  });

  final String tooltip;
  final Gr8Glyph glyph;
  final VoidCallback? onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      minimumSize: const Size.square(48),
      maximumSize: const Size.square(48),
      padding: EdgeInsets.zero,
      foregroundColor: Colors.white,
      focusColor: BrandColors.primary.withValues(alpha: 0.3),
    ),
    icon: Opacity(
      opacity: onPressed == null ? 0.35 : 1,
      child: Gr8Icon(
        glyph,
        size: primary ? 25 : 23,
        color: Colors.white,
        filled: primary,
      ),
    ),
  );
}
