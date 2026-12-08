import 'package:gr8_app/features/discovery/domain/discovery.dart';

/// Synthetic UI fixture only. It never enters the application entry point.
final class ReviewDiscoverySource implements DiscoverySource {
  final requests = <DiscoveryQuery>[];
  bool failNext = false;

  @override
  Future<DiscoveryCourseDetail> readCourse(String reference) async {
    if (reference != 'fixture-4') {
      throw const DiscoveryFailure(DiscoveryError.denied);
    }
    return DiscoveryCourseDetail(
      entry: const DiscoveryEntry(
        id: 'fixture-4',
        reference: 'fixture-4',
        kind: DiscoveryKind.course,
        title: 'مهارت‌های حل مسئله',
        summary: 'تمرین ساختارمند برای تصمیم‌گیری',
        lessonCount: 6,
      ),
      description: 'آشنایی با روش‌های تحلیل و انتخاب راهکار.',
      goals: const ['تعریف دقیق مسئله', 'ارزیابی راهکارها'],
      prerequisites: const [],
    );
  }

  @override
  Future<DiscoveryPageData> read(DiscoveryQuery query, {String? cursor}) async {
    requests.add(query);
    if (failNext) {
      failNext = false;
      throw const DiscoveryFailure(DiscoveryError.unavailable);
    }
    if (query.mode == DiscoveryMode.related) {
      return DiscoveryPageData(
        entries: const [
          DiscoveryEntry(
            id: 'fixture-related',
            kind: DiscoveryKind.course,
            title: 'روش‌های تحلیل مسئله',
            summary: 'مطالعه تکمیلی در همین موضوع',
          ),
        ],
      );
    }
    if (query.term == 'no-match') return DiscoveryPageData(entries: []);
    if (query.kind == DiscoveryKind.instructor) {
      return DiscoveryPageData(
        entries: const [
          DiscoveryEntry(
            id: 'fixture-instructor',
            kind: DiscoveryKind.instructor,
            title: 'مدرس نمونه',
            summary: 'آموزش مهارت‌های دیجیتال',
          ),
        ],
      );
    }
    if (query.kind == DiscoveryKind.path) {
      return DiscoveryPageData(
        entries: [
          DiscoveryEntry(
            id: 'fixture-path',
            kind: DiscoveryKind.path,
            title: 'مسیر طراحی محصول',
            summary: 'از شناخت مسئله تا طراحی تجربه کاربری',
            path: DiscoveryPathOutline(
              progressPercent: 35,
              completedStages: 0,
              nextStageId: 'stage-1',
              stages: const [
                DiscoveryPathStage(
                  id: 'stage-1',
                  courseId: 'fixture-4',
                  courseReference: 'fixture-4',
                  title: 'مهارت‌های حل مسئله',
                  label: 'سطح ۱ · مقدماتی',
                  lessonCount: 6,
                  progressPercent: 70,
                  hasFinancialAccess: true,
                  prerequisitesMet: true,
                ),
                DiscoveryPathStage(
                  id: 'stage-2',
                  courseId: 'fixture-next-stage',
                  title: 'طراحی تجربه پیشرفته',
                  label: 'سطح ۲ · پیشرفته',
                  lessonCount: 4,
                  progressPercent: 0,
                  hasFinancialAccess: false,
                  prerequisitesMet: false,
                ),
              ],
            ),
          ),
          const DiscoveryEntry(
            id: 'fixture-path-2',
            kind: DiscoveryKind.path,
            title: 'مسیر توسعه نرم‌افزار',
            summary: 'قدم‌به‌قدم از مفاهیم پایه تا ساخت محصول',
          ),
        ],
      );
    }
    return DiscoveryPageData(
      entries: cursor == null
          ? const [
              DiscoveryEntry(
                id: 'fixture-1',
                kind: DiscoveryKind.course,
                title: 'مبانی طراحی تجربه کاربری',
                summary: 'از شناخت کاربر تا ساخت تجربه بهتر',
                category: 'طراحی',
                instructor: 'مدرس نمونه',
                durationMinutes: 120,
                lessonCount: 12,
              ),
              DiscoveryEntry(
                id: 'fixture-2',
                kind: DiscoveryKind.course,
                title: 'آشنایی با توسعه نرم‌افزار',
                summary: 'اصول ساخت نرم‌افزار قابل توسعه',
                category: 'برنامه‌نویسی',
                durationMinutes: 90,
                lessonCount: 8,
              ),
              DiscoveryEntry(
                id: 'fixture-3',
                kind: DiscoveryKind.course,
                title: 'تفکر محصول',
                summary: 'مسئله، راهکار و ارزش برای کاربر',
                category: 'محصول',
                durationMinutes: 75,
                lessonCount: 6,
              ),
            ]
          : const [
              DiscoveryEntry(
                id: 'fixture-4',
                reference: 'fixture-4',
                kind: DiscoveryKind.course,
                title: 'مهارت‌های حل مسئله',
                summary: 'تمرین ساختارمند برای تصمیم‌گیری',
              ),
            ],
      nextCursor: cursor == null ? 'fixture-next' : null,
    );
  }
}
