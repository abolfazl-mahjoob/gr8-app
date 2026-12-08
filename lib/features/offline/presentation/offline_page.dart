import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/learner_destinations.dart';
import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/layouts/gr8_workspace.dart';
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
        final entries = state.downloads.where(
          (entry) => lesson == null || entry.package.binding.lesson == lesson,
        );
        return Gr8Workspace(
          title: 'دانلودها',
          destinations: learnerDestinations(context, '/downloads'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'دانلودهای امن',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text(
                'ویدیوهای دانلودشده فقط با مجوز معتبر همین دستگاه قابل پخش هستند.',
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'فضای دانلود: ${_size(state.used)} از ${_size(downloads.store.quotaBytes)}',
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: (state.used / downloads.store.quotaBytes)
                            .clamp(0, 1)
                            .toDouble(),
                      ),
                    ],
                  ),
                ),
              ),
              if (state.busy) const LinearProgressIndicator(),
              if (state.problem != null) ...[
                const SizedBox(height: 12),
                Text(_error(state.problem!)),
                OutlinedButton(
                  onPressed: state.busy ? null : bloc.load,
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
                  Card(
                    child: ListTile(
                      title: Text(option.label),
                      subtitle: Text(_size(option.bytes)),
                      trailing: FilledButton(
                        onPressed: state.busy
                            ? null
                            : () => unawaited(bloc.enqueue(option.id)),
                        child: const Text('دانلود'),
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 20),
              Text(
                'محتوای ذخیره‌شده',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (!state.busy && entries.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text('هنوز محتوایی برای پخش آفلاین ذخیره نشده است.'),
                ),
              for (final entry in entries)
                _DownloadCard(
                  entry: entry,
                  busy: state.busy,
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

String _size(int bytes) => bytes >= 1024 * 1024 * 1024
    ? '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB'
    : '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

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
    required this.onPlay,
    required this.onPause,
    required this.onResume,
    required this.onRenew,
    required this.onDelete,
  });

  final DownloadState entry;
  final bool busy;
  final VoidCallback onPlay;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onRenew;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final expired = !DateTime.now().isBefore(entry.package.expiresAt);
    final stage = entry.stage;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Gr8Icon(Gr8Glyph.shieldCheck, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    entry.package.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Text(entry.package.qualityLabel),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${_size(entry.received)} / ${_size(entry.package.totalBytes)}',
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: (entry.received / entry.package.totalBytes)
                  .clamp(0, 1)
                  .toDouble(),
            ),
            const SizedBox(height: 8),
            Text(
              expired
                  ? 'مجوز منقضی شده'
                  : switch (stage) {
                      DownloadStage.queued => 'در صف',
                      DownloadStage.downloading => 'در حال دانلود',
                      DownloadStage.paused => 'متوقف‌شده',
                      DownloadStage.complete => 'آماده پخش',
                      DownloadStage.failed => 'ناموفق',
                    },
            ),
            if (entry.problem != null) Text(_error(entry.problem!)),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (stage == DownloadStage.complete && !expired)
                  FilledButton(
                    onPressed: busy ? null : onPlay,
                    child: const Text('پخش آفلاین'),
                  ),
                if (stage == DownloadStage.downloading ||
                    stage == DownloadStage.queued)
                  OutlinedButton(onPressed: onPause, child: const Text('توقف')),
                if (!expired &&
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
