import 'package:flutter/material.dart';

import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/tokens/brand_colors.dart';

/// Presentation-only control deck. Media and credentials never enter widgets.
class PlayerControls extends StatelessWidget {
  const PlayerControls({
    required this.title,
    required this.position,
    required this.duration,
    required this.playing,
    required this.rate,
    required this.onToggle,
    required this.onSeek,
    required this.onRate,
    required this.onFocus,
    this.volume = 100,
    this.onVolume,
    this.resume,
    this.onResume,
    super.key,
  });

  final String title;
  final Duration position;
  final Duration duration;
  final bool playing;
  final double rate;
  final VoidCallback onToggle;
  final ValueChanged<Duration> onSeek;
  final ValueChanged<double> onRate;
  final VoidCallback onFocus;
  final double volume;
  final ValueChanged<double>? onVolume;
  final Duration? resume;
  final VoidCallback? onResume;

  String _time(Duration value) {
    final seconds = value.inSeconds.clamp(0, 359999);
    final hours = seconds ~/ 3600;
    final minutes = (seconds ~/ 60 % 60).toString().padLeft(2, '0');
    final rest = (seconds % 60).toString().padLeft(2, '0');
    return hours == 0 ? '$minutes:$rest' : '$hours:$minutes:$rest';
  }

  @override
  Widget build(BuildContext context) {
    final end = duration.inMilliseconds.clamp(1, 359999000).toDouble();
    final current = position.inMilliseconds.clamp(0, end).toDouble();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: BrandColors.ink.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: BrandColors.darkLine),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: BrandColors.accent,
              surface: BrandColors.ink,
              onSurface: Colors.white,
            ),
          ),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Colors.white),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Gr8Icon(Gr8Glyph.play, color: BrandColors.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const Text('GR8', style: TextStyle(letterSpacing: 2)),
                  ],
                ),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Slider(
                    key: const Key('player-seek'),
                    value: current,
                    max: end,
                    activeColor: BrandColors.accent,
                    inactiveColor: BrandColors.darkLine,
                    onChanged: duration > Duration.zero
                        ? (value) =>
                              onSeek(Duration(milliseconds: value.round()))
                        : null,
                  ),
                ),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [Text(_time(position)), Text(_time(duration))],
                  ),
                ),
                if (resume != null &&
                    onResume != null &&
                    duration > Duration.zero)
                  TextButton(
                    onPressed: onResume,
                    child: const Text('ادامه از آخرین موقعیت'),
                  ),
                const SizedBox(height: 4),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _PlayerButton(
                          tooltip: '۱۰ ثانیه عقب',
                          glyph: Gr8Glyph.rotateCcw,
                          skip: true,
                          onPressed: () => onSeek(
                            Duration(
                              milliseconds: (current - 10000)
                                  .clamp(0, end)
                                  .round(),
                            ),
                          ),
                        ),
                        _PlayerButton(
                          tooltip: playing ? 'مکث' : 'پخش',
                          glyph: playing ? Gr8Glyph.pause : Gr8Glyph.play,
                          onPressed: onToggle,
                          primary: true,
                        ),
                        _PlayerButton(
                          tooltip: '۱۰ ثانیه جلو',
                          glyph: Gr8Glyph.rotateCw,
                          skip: true,
                          onPressed: () => onSeek(
                            Duration(
                              milliseconds: (current + 10000)
                                  .clamp(0, end)
                                  .round(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PopupMenuButton<double>(
                          tooltip: 'سرعت پخش',
                          initialValue: rate,
                          onSelected: onRate,
                          itemBuilder: (_) => [
                            for (final speed in [
                              0.5,
                              0.75,
                              1.0,
                              1.25,
                              1.5,
                              1.75,
                              2.0,
                            ])
                              PopupMenuItem(
                                value: speed,
                                child: Text('${speed}x'),
                              ),
                          ],
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Text('${rate}x'),
                          ),
                        ),
                        if (onVolume != null)
                          PopupMenuButton<double>(
                            tooltip: 'صدا',
                            initialValue: volume,
                            onSelected: onVolume,
                            itemBuilder: (_) => [
                              for (final level in [
                                0.0,
                                25.0,
                                50.0,
                                75.0,
                                100.0,
                              ])
                                PopupMenuItem(
                                  value: level,
                                  child: Text('${level.round()}%'),
                                ),
                            ],
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Gr8Icon(
                                volume == 0
                                    ? Gr8Glyph.volumeX
                                    : Gr8Glyph.volume2,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        _PlayerButton(
                          tooltip: 'حالت تمرکز',
                          glyph: Gr8Glyph.maximize,
                          onPressed: onFocus,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayerButton extends StatelessWidget {
  const _PlayerButton({
    required this.tooltip,
    required this.glyph,
    required this.onPressed,
    this.primary = false,
    this.skip = false,
  });

  final String tooltip;
  final Gr8Glyph glyph;
  final bool skip;
  final VoidCallback onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      minimumSize: const Size(48, 48),
      backgroundColor: primary ? BrandColors.accent : Colors.transparent,
      foregroundColor: primary ? BrandColors.ink : Colors.white,
    ),
    icon: Stack(
      alignment: Alignment.center,
      children: [
        Gr8Icon(
          glyph,
          size: 23,
          color: primary ? BrandColors.ink : Colors.white,
        ),
        if (skip)
          const Text(
            '10',
            style: TextStyle(
              color: Colors.white,
              fontSize: 8,
              fontWeight: FontWeight.w700,
            ),
          ),
      ],
    ),
  );
}
