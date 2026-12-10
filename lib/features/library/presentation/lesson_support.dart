import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../design_system/components/gr8_icon.dart';
import '../../learning/presentation/learning_bloc.dart';
import '../domain/library.dart';

/// The three supplementary lesson sections sit outside the protected
/// player/reader. Neither focus nor scroll changes the content owner.
class LessonSupport extends StatefulWidget {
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
  final ValueListenable<Duration> position;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onPath;

  @override
  State<LessonSupport> createState() => _LessonSupportState();
}

class _LessonSupportState extends State<LessonSupport> {
  final _title = TextEditingController();
  final _text = TextEditingController();
  bool _saving = false;
  String? _noteStatus;
  String? _completionStatus;

  bool get _timed =>
      widget.lesson.kind == LessonKind.video ||
      widget.lesson.kind == LessonKind.audio;

  @override
  void dispose() {
    _title.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _complete() async {
    final learning = widget.learning;
    if (learning == null) return;
    final ok = await learning.completeDemoLesson(widget.lesson.ref);
    if (mounted) {
      setState(() {
        _completionStatus = ok ? null : 'تکمیل درس ثبت نشد؛ دوباره تلاش کنید.';
      });
    }
  }

  Future<void> _save() async {
    final learning = widget.learning;
    if (learning == null || _saving || _text.text.trim().isEmpty) return;
    setState(() {
      _saving = true;
      _noteStatus = null;
    });
    final ok = await learning.saveDemoNote(
      widget.lesson.ref,
      title: _title.text,
      text: _text.text,
      position: _timed ? widget.position.value : null,
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _noteStatus = ok
          ? 'یادداشت نمونه در همین اجرا ذخیره شد.'
          : 'یادداشت ذخیره نشد؛ دوباره تلاش کنید.';
      if (ok) {
        _title.clear();
        _text.clear();
      }
    });
  }

  String _time(Duration position) {
    final minutes = position.inMinutes.toString().padLeft(2, '0');
    final seconds = (position.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final learning = widget.learning;
    final state = learning?.state;
    final progress = state?.snapshot?.progress(widget.lesson.ref);
    final completed = progress?.completed ??
        (learning == null && widget.lesson.completed == true);
    final available = learning?.canReviewDemo == true;
    final busy = state?.syncing == true;
    final canComplete =
        learning?.canCompleteDemo(widget.lesson.ref) == true && !busy;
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
                      : available && canComplete
                      ? 'پس از مرور محتوا، تکمیل نمونه را ثبت کنید.'
                      : 'تکمیل درس پس از تأیید پیشرفت ثبت می‌شود.',
                  style: theme.textTheme.bodySmall,
                ),
                if (busy) const LinearProgressIndicator(),
                if (_completionStatus case final message?) Text(message),
                FilledButton.icon(
                  key: const Key('lesson-completion-action'),
                  onPressed: completed || !canComplete ? null : _complete,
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
            Expanded(
              child: _navigation('درس قبلی', widget.onPrevious),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _navigation('مسیر یادگیری', widget.onPath),
            ),
            const SizedBox(width: 8),
            Expanded(child: _navigation('بعدی', widget.onNext)),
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
                      ValueListenableBuilder<Duration>(
                        valueListenable: widget.position,
                        builder: (context, value, _) => Text(
                          _time(value),
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                  ],
                ),
                TextField(
                  key: const Key('lesson-note-title'),
                  controller: _title,
                  enabled: available && !_saving,
                  maxLength: 200,
                  decoration: const InputDecoration(
                    labelText: 'عنوان (اختیاری)',
                    hintText: 'عنوان یادداشت',
                    counterText: '',
                  ),
                ),
                TextField(
                  key: const Key('lesson-note-text'),
                  controller: _text,
                  enabled: available && !_saving,
                  maxLength: 4000,
                  minLines: 3,
                  maxLines: 5,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'متن یادداشت',
                    hintText: 'نکته‌ای که یاد گرفتی...',
                  ),
                ),
                FilledButton.icon(
                  key: const Key('lesson-note-save'),
                  onPressed:
                      available &&
                          !busy &&
                          !_saving &&
                          _text.text.trim().isNotEmpty
                      ? _save
                      : null,
                  icon: const Gr8Icon(Gr8Glyph.check, size: 17),
                  label: Text(_saving ? 'در حال ذخیره' : 'ذخیره یادداشت'),
                ),
                if (!available)
                  const Text('ثبت یادداشت هنوز در این نسخه فعال نیست.'),
                if (_noteStatus case final message?) Text(message),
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
