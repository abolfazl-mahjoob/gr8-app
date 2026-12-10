import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../design_system/components/gr8_icon.dart';
import '../../learning/presentation/learning_bloc.dart';
import '../domain/library.dart';

/// The three supplementary lesson sections sit outside the protected
/// player/reader. Neither focus nor scroll changes the content owner.
class LessonSupport extends StatelessWidget {
  const LessonSupport({
    required this.lesson,
    required this.learning,
    required this.position,
    required this.onPrevious,
    required this.onNext,
    required this.onPath,
    super.key,
  });

  final LibraryLesson lesson;
  final LearningBloc? learning;
  final ValueListenable<Duration?> position;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onPath;

  bool get _timed =>
      lesson.kind == LessonKind.video || lesson.kind == LessonKind.audio;

  String _time(Duration position) {
    final minutes = position.inMinutes.toString().padLeft(2, '0');
    final seconds = (position.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = learning?.state;
    final progress = state?.snapshot?.progress(lesson.ref);
    final initialCompleted = learning == null && lesson.completed == true;
    final completed = progress?.completed ?? initialCompleted;
    final busy = state?.syncing == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Card(
          key: const Key('lesson-completion-card'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        completed
                            ? 'این درس قبلاً تکمیل شده'
                            : 'قدم بعدی: تکمیل درس',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    Gr8Icon(
                      completed ? Gr8Glyph.check : Gr8Glyph.zap,
                      color: theme.colorScheme.primary,
                    ),
                  ],
                ),
                Text(
                  completed
                      ? 'پیشرفت این درس ثبت شده است.'
                      : 'ثبت تکمیل درس پس از اتصال سرویس آموزشی فعال می‌شود.',
                  style: theme.textTheme.bodySmall,
                ),
                if (busy) const LinearProgressIndicator(),
                FilledButton.icon(
                  key: const Key('lesson-completion-action'),
                  onPressed: null,
                  icon: const Gr8Icon(Gr8Glyph.check, size: 18),
                  label: Text(completed ? 'تکمیل‌شده' : 'تکمیل درس'),
                ),
              ],
            ),
          ),
        ),
        Row(
          key: const Key('lesson-three-way-nav'),
          children: [
            Expanded(child: _navigation('درس قبلی', onPrevious)),
            const SizedBox(width: 8),
            Expanded(child: _navigation('مسیر یادگیری', onPath)),
            const SizedBox(width: 8),
            Expanded(child: _navigation('بعدی', onNext)),
          ],
        ),
        Card(
          key: const Key('lesson-note-card'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'یادداشت این درس',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    if (_timed)
                      ValueListenableBuilder<Duration?>(
                        valueListenable: position,
                        builder: (context, value, _) => Text(
                          value == null ? '—' : _time(value),
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                  ],
                ),
                const TextField(
                  key: Key('lesson-note-title'),
                  enabled: false,
                  maxLength: 200,
                  decoration: InputDecoration(
                    labelText: 'عنوان (اختیاری)',
                    hintText: 'عنوان یادداشت',
                    counterText: '',
                  ),
                ),
                const TextField(
                  key: Key('lesson-note-text'),
                  enabled: false,
                  maxLength: 4000,
                  minLines: 3,
                  maxLines: 5,
                  decoration: InputDecoration(
                    labelText: 'متن یادداشت',
                    hintText: 'نکته‌ای که یاد گرفتی...',
                  ),
                ),
                FilledButton.icon(
                  key: const Key('lesson-note-save'),
                  onPressed: null,
                  icon: const Gr8Icon(Gr8Glyph.check, size: 17),
                  label: const Text('ذخیره یادداشت'),
                ),
                const Text('ثبت یادداشت هنوز در این نسخه فعال نیست.'),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _navigation(String label, VoidCallback? onPressed) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
    ),
    child: Text(label, textAlign: TextAlign.center),
  );
}
