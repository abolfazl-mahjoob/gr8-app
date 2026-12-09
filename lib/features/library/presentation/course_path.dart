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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final progress = detail.course.progressPercent;
    final total = detail.sections.fold<int>(
      0,
      (count, section) => count + section.lessons.length,
    );
    var index = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: MediaQuery.sizeOf(context).width >= 640 ? 20 : 16,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const Key('reference-path-back'),
            style: _pathLinkStyle(colors.primary),
            onPressed: onList,
            icon: const Gr8Icon(Gr8Glyph.arrowRight, size: 17),
            label: const Text('جزئیات دوره'),
          ),
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: Column(
              key: const Key('reference-course-path-content'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 15,
              children: [
                DecoratedBox(
                  key: const Key('reference-path-banner'),
                  decoration: BoxDecoration(
                    color: BrandColors.ink,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'مسیر یادگیری',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: BrandColors.darkMuted,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                detail.course.title,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: BrandColors.darkMuted,
                                  fontSize: 20,
                                  height: 1.7,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                progress == null
                                    ? 'پیشرفت اعلام نشده'
                                    : '${gameNumber(progress)}٪ از مسیر',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: BrandColors.darkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Transform.rotate(
                          angle: -0.13962634016,
                          child: Container(
                            width: 61,
                            height: 61,
                            decoration: BoxDecoration(
                              color: BrandColors.soft,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            alignment: Alignment.center,
                            child: Transform.rotate(
                              angle: 0.13962634016,
                              child: const Gr8Icon(
                                Gr8Glyph.graduationCap,
                                size: 36,
                                color: BrandColors.muted,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'قدم‌به‌قدم پیش برو یا هر درس مجاز را باز کن.',
                        style: gameMuted(context)?.copyWith(fontSize: 10),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      key: const Key('course-path-list'),
                      style: _pathLinkStyle(colors.primary),
                      onPressed: onList,
                      child: const Text('نمای لیستی'),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final section in detail.sections)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 6,
                          children: [
                            _ChapterHeading(section: section),
                            for (final lesson in section.lessons)
                              _PathStep(
                                lesson: lesson,
                                next:
                                    lesson.ref == detail.resume &&
                                    lesson.completed != true,
                                shift: const [0, 1, 2, 1, 0, 3, 0][index % 7],
                                connector: ++index < total,
                                onTap: lesson.access == LibraryAccess.allowed
                                    ? () => onLesson(lesson.ref)
                                    : null,
                              ),
                          ],
                        ),
                      if (total == 0) const Text('درسی در دسترس نیست'),
                    ],
                  ),
                ),
                DecoratedBox(
                  key: const Key('reference-path-finish'),
                  decoration: BoxDecoration(
                    color: BrandColors.soft,
                    border: Border.all(color: const Color(0xFFF0E1B4)),
                    borderRadius: BorderRadius.circular(19),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 17,
                      horizontal: 12,
                    ),
                    child: Column(
                      spacing: 7,
                      children: [
                        const Gr8Icon(
                          Gr8Glyph.star,
                          size: 29,
                          color: Color(0xFF917137),
                        ),
                        Text(
                          progress == 100
                              ? 'دوره رو کامل کردی!'
                              : 'یک قدم دیگر به پایان دوره',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontSize: 15,
                            height: 1.7,
                            color: const Color(0xFF917137),
                          ),
                        ),
                        Text(
                          'پیشرفت و پاداش از فعالیت تأییدشده حساب دریافت می‌شود.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 10,
                            color: const Color(0xFF917137),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

ButtonStyle _pathLinkStyle(Color color) => TextButton.styleFrom(
  foregroundColor: color,
  minimumSize: Size.zero,
  padding: const EdgeInsets.symmetric(vertical: 5),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
);

class _ChapterHeading extends StatelessWidget {
  const _ChapterHeading({required this.section});

  final LibrarySection section;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final allKnown = section.lessons.every(
      (lesson) => lesson.completed != null,
    );
    final count = section.lessons.where((lesson) => lesson.completed == true);
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Text(
                section.title,
                style: theme.textTheme.labelLarge?.copyWith(height: 1.6),
              ),
              Text(
                allKnown
                    ? '${gameNumber(count.length)} از '
                          '${gameNumber(section.lessons.length)} درس'
                    : '${gameNumber(section.lessons.length)} درس',
                style: theme.textTheme.labelLarge?.copyWith(fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PathStep extends StatelessWidget {
  const _PathStep({
    required this.lesson,
    required this.next,
    required this.shift,
    required this.connector,
    this.onTap,
  });

  final LibraryLesson lesson;
  final bool next;
  final int shift;
  final bool connector;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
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
    final nodeSize = MediaQuery.sizeOf(context).width <= 600 ? 62.0 : 67.0;
    final borderColor = recommended
        ? const Color(0xFFB5C4E4)
        : done
        ? BrandColors.primary
        : BrandColors.line;
    return LayoutBuilder(
      builder: (context, constraints) {
        final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
        final width = largeText ? 0.0 : constraints.maxWidth;
        final start = switch (shift) {
          1 => (width * .12).clamp(0.0, 70.0).toDouble(),
          2 => (width * .20).clamp(0.0, 116.0).toDouble(),
          _ => 0.0,
        };
        final end = shift == 3
            ? (width * .15).clamp(0.0, 84.0).toDouble()
            : 0.0;
        return Padding(
          padding: EdgeInsetsDirectional.only(
            start: start,
            end: end,
            bottom: 3,
          ),
          child: Column(
            spacing: 4,
            children: [
              Semantics(
                label: '${lesson.title}، $label',
                button: true,
                enabled: allowed,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      const BoxShadow(
                        color: BrandColors.darkLine,
                        offset: Offset(0, 5),
                      ),
                      if (recommended)
                        const BoxShadow(
                          color: BrandColors.primary,
                          spreadRadius: 4,
                        ),
                    ],
                  ),
                  child: Material(
                    color: highlighted
                        ? BrandColors.primary
                        : colors.primaryContainer,
                    shape: CircleBorder(
                      side: BorderSide(color: borderColor, width: 2),
                    ),
                    child: InkWell(
                      key: ValueKey('path-${lesson.ref.lessonId}'),
                      customBorder: const CircleBorder(),
                      onTap: onTap,
                      child: SizedBox.square(
                        dimension: nodeSize,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Gr8Icon(
                              !allowed
                                  ? Gr8Glyph.lock
                                  : done
                                  ? Gr8Glyph.check
                                  : _pathLessonGlyph(lesson.kind),
                              size: 30,
                              color: highlighted
                                  ? BrandColors.onPrimary
                                  : colors.primary,
                            ),
                            if (recommended)
                              Positioned(
                                top: 0,
                                left: 1,
                                child: Container(
                                  key: const Key('reference-path-next-dot'),
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF5D286),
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
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  lesson.title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontSize: 12,
                    height: 1.8,
                  ),
                ),
              ),
              Text(
                label,
                style: gameMuted(context)?.copyWith(fontSize: 10),
                textAlign: TextAlign.center,
              ),
              if (connector)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Container(
                    key: ValueKey('path-connector-${lesson.ref.lessonId}'),
                    width: 3,
                    height: 16,
                    decoration: BoxDecoration(
                      color: BrandColors.soft,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

Gr8Glyph _pathLessonGlyph(LessonKind kind) => switch (kind) {
  LessonKind.video => Gr8Glyph.video,
  LessonKind.audio => Gr8Glyph.headphones,
  LessonKind.document || LessonKind.text => Gr8Glyph.bookOpen,
  LessonKind.assessment => Gr8Glyph.check,
  LessonKind.live => Gr8Glyph.video,
  LessonKind.other => Gr8Glyph.wallet,
};
