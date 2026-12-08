import 'package:flutter/material.dart';

import '../../../design_system/components/gr8_icon.dart';
import '../../../design_system/tokens/brand_colors.dart';
import '../../gamification/presentation/game_components.dart';
import '../domain/library.dart';
import 'course_workspace.dart';

String lessonDurationLabel(int seconds) {
  final hours = seconds ~/ 3600;
  final minutes = (seconds ~/ 60) % 60;
  final remainder = seconds % 60;
  final time =
      '${minutes.toString().padLeft(2, '0')}:${remainder.toString().padLeft(2, '0')}';
  return hours == 0 ? time : '$hours:$time';
}

String lessonMeta(LibraryLesson lesson) => [
  lessonKindLabel(lesson.kind),
  if (lesson.durationSeconds case final seconds?)
    if (seconds > 0) lessonDurationLabel(seconds),
  if (lesson.access == LibraryAccess.denied) 'دسترسی محدود',
  if (lesson.access == LibraryAccess.expired) 'دسترسی منقضی شده',
].join(' · ');

/// Reference zigzag path: read-only projection of authorized curriculum.
class CoursePath extends StatelessWidget {
  const CoursePath({
    required this.detail,
    required this.onLesson,
    required this.onList,
    super.key,
  });

  final LibraryCourseDetail detail;
  final ValueChanged<LessonRef> onLesson;
  final VoidCallback onList;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final progress = detail.course.progressPercent;
    var index = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameCard(
          color: BrandColors.ink,
          radius: 20,
          padding: 18,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'مسیر یادگیری',
                      style: TextStyle(color: BrandColors.darkMuted),
                    ),
                    Text(
                      detail.course.title,
                      style: Theme.of(
                        context,
                      ).textTheme.titleLarge?.copyWith(color: Colors.white),
                    ),
                    Text(
                      progress == null
                          ? 'پیشرفت اعلام نشده'
                          : '${gameNumber(progress)}٪ از مسیر',
                      style: const TextStyle(color: BrandColors.darkMuted),
                    ),
                    if (progress != null) ...[
                      const SizedBox(height: 8),
                      LinearProgressIndicator(value: progress / 100),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Gr8Icon(
                Gr8Glyph.compass,
                size: 38,
                color: BrandColors.darkAccent,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'قدم‌به‌قدم پیش برو یا هر درس مجاز را باز کن.',
              style: gameMuted(context),
            ),
            TextButton(
              key: const Key('course-path-list'),
              onPressed: onList,
              child: const Text('نمای لیستی'),
            ),
          ],
        ),
        for (final section in detail.sections) ...[
          GameCard(
            radius: 16,
            color: colors.primaryContainer,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  section.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  section.lessons.every((lesson) => lesson.completed != null)
                      ? '${gameNumber(section.lessons.where((lesson) => lesson.completed == true).length)} از ${gameNumber(section.lessons.length)} درس'
                      : '${gameNumber(section.lessons.length)} درس',
                  style: gameMuted(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          for (final lesson in section.lessons)
            _PathStep(
              lesson: lesson,
              next: lesson.ref == detail.resume && lesson.completed != true,
              shift: const [0, 1, 2, 1, 0, 3, 0][index++ % 7],
              onTap: lesson.access == LibraryAccess.allowed
                  ? () => onLesson(lesson.ref)
                  : null,
            ),
          const SizedBox(height: 10),
        ],
        if (detail.sections.isEmpty) const Text('سرفصلی در دسترس نیست'),
        GameCard(
          radius: 19,
          padding: 17,
          color: colors.primaryContainer,
          child: Column(
            children: [
              Gr8Icon(Gr8Glyph.star, size: 29, color: colors.primary),
              const SizedBox(height: 7),
              Text(
                progress == 100
                    ? 'دوره رو کامل کردی!'
                    : 'یک قدم دیگر به پایان دوره',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                'پیشرفت و پاداش از فعالیت تأییدشده حساب دریافت می‌شود.',
                textAlign: TextAlign.center,
                style: gameMuted(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PathStep extends StatelessWidget {
  const _PathStep({
    required this.lesson,
    required this.next,
    required this.shift,
    this.onTap,
  });

  final LibraryLesson lesson;
  final bool next;
  final int shift;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final allowed = onTap != null;
    final done = allowed && lesson.completed == true;
    final recommended = allowed && next;
    final highlighted = done || recommended;
    final label = !allowed
        ? 'دسترسی محدود'
        : done
        ? 'تکمیل شده'
        : recommended
        ? 'قدم پیشنهادی بعدی'
        : 'قابل دسترسی';
    return LayoutBuilder(
      builder: (context, constraints) {
        final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
        final spacing = largeText
            ? 0.0
            : (constraints.maxWidth * .12).clamp(0.0, 70.0).toDouble();
        final start = shift == 1
            ? spacing
            : shift == 2
            ? spacing * 1.65
            : 0.0;
        final end = shift == 3 ? spacing : 0.0;
        return Padding(
          padding: EdgeInsetsDirectional.only(start: start, end: end),
          child: Column(
            children: [
              Semantics(
                label: '${lesson.title}، $label',
                button: true,
                enabled: allowed,
                child: Material(
                  color: highlighted ? colors.primary : colors.primaryContainer,
                  elevation: 3,
                  shape: CircleBorder(
                    side: BorderSide(
                      color: recommended
                          ? colors.primary
                          : colors.outlineVariant,
                      width: recommended ? 4 : 2,
                    ),
                  ),
                  child: InkWell(
                    key: ValueKey('path-${lesson.ref.lessonId}'),
                    customBorder: const CircleBorder(),
                    onTap: onTap,
                    child: SizedBox.square(
                      dimension: constraints.maxWidth < 400 ? 62 : 67,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Gr8Icon(
                            !allowed
                                ? Gr8Glyph.lock
                                : done
                                ? Gr8Glyph.check
                                : lessonGlyph(lesson.kind),
                            size: 30,
                            color: highlighted
                                ? colors.onPrimary
                                : colors.onPrimaryContainer,
                          ),
                          if (recommended)
                            PositionedDirectional(
                              top: 1,
                              end: 2,
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: BrandColors.accent,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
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
              const SizedBox(height: 7),
              Text(
                lesson.title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge,
              ),
              Text(
                label,
                style: gameMuted(context),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Container(
                width: 3,
                height: 16,
                decoration: BoxDecoration(
                  color: colors.outlineVariant,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              const SizedBox(height: 4),
            ],
          ),
        );
      },
    );
  }
}
