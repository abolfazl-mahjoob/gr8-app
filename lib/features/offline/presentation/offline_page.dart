import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/learner_destinations.dart';
import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/layouts/gr8_workspace.dart';
import '../../gamification/presentation/game_components.dart';
import '../../library/domain/library.dart';
import '../data/offline_downloads.dart';
import '../domain/offline.dart';
import 'offline_bloc.dart';

class OfflinePage extends StatelessWidget {
  const OfflinePage({required this.downloads, this.lesson, super.key});

  final OfflineDownloads downloads;
  final LessonRef? lesson;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => OfflineBloc(downloads, lesson)..load(),
    child: BlocBuilder<OfflineBloc, OfflineViewState>(
      builder: (context, state) {
        final bloc = context.read<OfflineBloc>();
        final entries = state.downloads
            .where(
              (entry) =>
                  lesson == null || entry.package.binding.lesson == lesson,
            )
            .toList();
        final visible = entries.where(state.matches);
        final readyCount = entries.where(state.ready).length;
        return Gr8Workspace(
          title: 'دانلودها',
          destinations: learnerDestinations(context, '/downloads'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const GameBadge(Gr8Glyph.download),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'دانلودهای امن',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        Text('یادگیری بدون اینترنت', style: gameMuted(context)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'ویدیوهای دانلودشده فقط با مجوز معتبر همین دستگاه قابل پخش هستند.',
              ),
              const SizedBox(height: 16),
              _StorageCard(
                used: state.used,
                quota: downloads.store.quotaBytes,
                ready: readyCount,
              ),
              if (state.available &&
                  state.trustedTime == null &&
                  !state.busy) ...[
                const SizedBox(height: 8),
                const Text(
                  'زمان معتبر دستگاه در دسترس نیست؛ پخش آفلاین تا بررسی مجدد غیرفعال است.',
                ),
                OutlinedButton(
                  onPressed: bloc.refreshTrustedTime,
                  child: const Text('بررسی زمان دستگاه'),
                ),
              ],
              if (state.busy) const LinearProgressIndicator(),
              if (state.problem != null) ...[
                const SizedBox(height: 12),
                Text(_error(state.problem!)),
                OutlinedButton(
                  onPressed: state.busy || !state.available ? null : bloc.load,
                  child: const Text('تلاش دوباره'),
                ),
              ],
              if (state.options.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  'کیفیت دانلود',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                for (final option in state.options)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: GameCard(
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          Text(
                            option.label,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(_size(option.bytes)),
                          FilledButton.icon(
                            onPressed: state.busy || !state.available
                                ? null
                                : () => unawaited(bloc.enqueue(option.id)),
                            icon: const Gr8Icon(Gr8Glyph.download, size: 18),
                            label: const Text('دانلود'),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 20),
              Text(
                'محتوای ذخیره‌شده',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              if (entries.isNotEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final filter in DownloadFilter.values)
                      ChoiceChip(
                        label: Text(switch (filter) {
                          DownloadFilter.all => 'همه',
                          DownloadFilter.ready => 'آماده پخش',
                          DownloadFilter.active => 'در حال دانلود',
                          DownloadFilter.attention => 'نیاز به بررسی',
                        }),
                        selected: state.filter == filter,
                        onSelected: (_) => bloc.selectFilter(filter),
                      ),
                  ],
                ),
              if (!state.busy && visible.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    entries.isEmpty
                        ? 'هنوز محتوایی برای پخش آفلاین ذخیره نشده است.'
                        : 'دانلودی در این وضعیت وجود ندارد.',
                  ),
                ),
              for (final entry in visible)
                _DownloadCard(
                  entry: entry,
                  busy: state.busy || !state.available,
                  leaseValid: state.validLease(entry),
                  clockKnown: state.trustedTime != null,
                  trustedTime: state.trustedTime,
                  onPlay: () => context.push<void>(
                    '/offline-player',
                    extra: entry.package.binding,
                  ),
                  onPause: () => bloc.pause(entry.package.binding),
                  onResume: () => unawaited(bloc.resume(entry.package.binding)),
                  onRenew: () => unawaited(bloc.renew(entry.package.binding)),
                  onDelete: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('حذف دانلود؟'),
                        content: const Text(
                          'برای پخش آفلاین دوباره باید این درس دانلود شود.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('انصراف'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('حذف'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true && context.mounted) {
                      await bloc.remove(entry.package.binding);
                    }
                  },
                ),
            ],
          ),
        );
      },
    ),
  );
}

String _size(int bytes) {
  if (bytes >= 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
  if (bytes >= 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  if (bytes >= 1024) {
    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }
  return '$bytes B';
}

class _StorageCard extends StatelessWidget {
  const _StorageCard({
    required this.used,
    required this.quota,
    required this.ready,
  });
  final int? used;
  final int quota;
  final int ready;

  @override
  Widget build(BuildContext context) {
    final occupied = used;
    return GameCard(
      radius: 20,
      padding: 16,
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const GameBadge(Gr8Glyph.shieldCheck),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'فضای اختصاص‌یافته به دانلود',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            occupied == null
                ? 'در انتظار بررسی فضای ذخیره‌سازی'
                : '${_size(occupied)} از ${_size(quota)}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          if (occupied != null) ...[
            LinearProgressIndicator(
              value: (occupied / quota).clamp(0, 1).toDouble(),
              semanticsLabel: 'سهمیه دانلود',
            ),
            const SizedBox(height: 6),
            Text(
              'فضای باقی‌مانده از سهمیه: ${_size((quota - occupied).clamp(0, quota).toInt())}',
              style: gameMuted(context),
            ),
          ],
          const SizedBox(height: 8),
          Text('${gameNumber(ready)} درس آماده پخش', style: gameMuted(context)),
        ],
      ),
    );
  }
}

String _error(OfflineProblem problem) => switch (problem) {
  OfflineProblem.denied => 'مجوز دانلود یا پخش معتبر نیست.',
  OfflineProblem.expired => 'مجوز آفلاین منقضی شده است.',
  OfflineProblem.corrupt => 'صحت فایل‌ها تأیید نشد.',
  OfflineProblem.quota => 'فضای اختصاص‌یافته به دانلود کافی نیست.',
  OfflineProblem.cancelled => 'دانلود متوقف شده است.',
  OfflineProblem.unavailable => 'عملیات در دسترس نیست؛ دوباره تلاش کنید.',
};

class _DownloadCard extends StatelessWidget {
  const _DownloadCard({
    required this.entry,
    required this.busy,
    required this.leaseValid,
    required this.clockKnown,
    required this.trustedTime,
    required this.onPlay,
    required this.onPause,
    required this.onResume,
    required this.onRenew,
    required this.onDelete,
  });

  final DownloadState entry;
  final bool busy;
  final bool leaseValid;
  final bool clockKnown;
  final DateTime? trustedTime;
  final VoidCallback onPlay;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onRenew;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final stage = entry.stage;
    final now = trustedTime;
    final remaining = now == null
        ? null
        : entry.package.expiresAt.difference(now);
    final percent = (100 * entry.received / entry.package.totalBytes)
        .clamp(0, 100)
        .floor();
    return Padding(
      padding: const EdgeInsets.only(top: 9),
      child: GameCard(
        radius: 17,
        padding: 14,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                GameBadge(leaseValid ? Gr8Glyph.video : Gr8Glyph.lock),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    entry.package.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(entry.package.qualityLabel),
                Text('${gameNumber(percent)}٪'),
                Text(
                  '${_size(entry.received)} / ${_size(entry.package.totalBytes)}',
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: (entry.received / entry.package.totalBytes)
                  .clamp(0, 1)
                  .toDouble(),
            ),
            const SizedBox(height: 8),
            Text(
              !clockKnown
                  ? 'اعتبار مجوز در انتظار بررسی'
                  : !leaseValid
                  ? 'مجوز معتبر نیست'
                  : switch (stage) {
                      DownloadStage.queued => 'در صف',
                      DownloadStage.downloading => 'در حال دانلود',
                      DownloadStage.paused => 'متوقف‌شده',
                      DownloadStage.complete => 'آماده پخش',
                      DownloadStage.failed => 'ناموفق',
                    },
            ),
            if (leaseValid && remaining != null)
              Text(
                remaining.inMinutes < 1
                    ? 'کمتر از یک دقیقه تا انقضا'
                    : '${gameNumber(remaining.inMinutes ~/ 60)} ساعت و ${gameNumber(remaining.inMinutes % 60)} دقیقه اعتبار',
                style: gameMuted(context),
              ),
            if (entry.problem != null) Text(_error(entry.problem!)),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (stage == DownloadStage.complete && leaseValid)
                  FilledButton(
                    onPressed: busy ? null : onPlay,
                    child: const Text('پخش آفلاین'),
                  ),
                if (stage == DownloadStage.downloading ||
                    stage == DownloadStage.queued)
                  OutlinedButton(onPressed: onPause, child: const Text('توقف')),
                if (leaseValid &&
                    (stage == DownloadStage.paused ||
                        stage == DownloadStage.failed))
                  OutlinedButton(
                    onPressed: busy ? null : onResume,
                    child: const Text('ادامه'),
                  ),
                if (stage != DownloadStage.downloading &&
                    stage != DownloadStage.queued)
                  OutlinedButton(
                    onPressed: busy ? null : onRenew,
                    child: const Text('تمدید مجوز'),
                  ),
                TextButton(
                  onPressed: busy ? null : onDelete,
                  child: const Text('حذف'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
