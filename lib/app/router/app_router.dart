import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../features/assessment/domain/assessment.dart';
import '../../features/learning/domain/learning.dart';
import '../../features/auth/domain/identity.dart';
import '../../features/auth/presentation/account_page.dart';
import '../../features/auth/presentation/identity_bloc.dart';
import '../../features/auth/presentation/identity_page.dart';
import '../../features/communication/domain/activity.dart';
import '../../features/communication/presentation/activity_page.dart';
import '../../features/discovery/domain/discovery.dart';
import '../../features/discovery/presentation/discovery_page.dart';
import '../../features/documents/domain/document.dart';
import '../../features/library/domain/library.dart';
import '../../features/library/domain/library_validation.dart';
import '../../features/library/presentation/library_page.dart';
import '../../features/library/presentation/course_cover.dart';
import '../../features/library/presentation/library_reward_header.dart';
import '../../features/library/presentation/course_workspace.dart';
import '../../features/live/presentation/live_page.dart';
import '../../features/offline/data/offline_downloads.dart';
import '../../features/offline/data/offline_playback.dart';
import '../../features/offline/domain/offline.dart';
import '../../features/offline/presentation/offline_page.dart';
import '../../features/player/data/media_kit_engine.dart';
import '../../features/player/domain/video_playback.dart';
import '../../features/player/presentation/playback_bloc.dart';
import '../../features/player/presentation/player_page.dart';
import 'foundation_page.dart';
import 'gr8_route.dart';
import 'learner_destinations.dart';

final class IdentityRouteRefresh extends ChangeNotifier {
  IdentityRouteRefresh(IdentityBloc bloc) {
    var stage = bloc.state.stage;
    _subscription = bloc.stream.listen((state) {
      // The redirect graph uses the admission stage, not busy/device UI data.
      if (state.stage == stage) return;
      stage = state.stage;
      notifyListeners();
    });
  }

  late final StreamSubscription<IdentityState> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}

GoRouter createRouter(
  IdentityBloc bloc,
  IdentityRouteRefresh refresh,
  DiscoverySource discovery,
  LibrarySource library,
  LearnerFeatures features, {
  VideoPlaybackAccess? playback,
  MediaPlaybackAccess? audio,
  DocumentAccess? documents,
  LearningAccess? learning,
  AssessmentAccess? assessment,
  LiveClient? live,
  OfflineDownloads? offline,
  ActivityAccess? activity,
  SessionIdentity? Function()? currentIdentity,
}) {
  final workspace =
      features.library &&
      (playback != null ||
          audio != null ||
          documents != null ||
          learning != null ||
          assessment != null ||
          live != null);
  return GoRouter(
    refreshListenable: refresh,
    redirect: (context, state) {
      final path = state.uri.path;
      if (bloc.state.stage == IdentityStage.signedIn) {
        if (path == '/account' || path == '/devices' || path == '/settings') {
          return null;
        }
        if (path == '/activity') {
          return features.activity && activity != null ? null : '/account';
        }
        if (features.offline && offline != null && offline.available) {
          if (path == '/downloads') return null;
          if (path == '/download-lesson') {
            final lesson = state.extra;
            return lesson is LessonRef &&
                    LibraryValidation.validLessonRef(lesson)
                ? null
                : '/downloads';
          }
          if (path == '/offline-player') {
            final binding = state.extra;
            return binding is OfflineBinding &&
                    validOfflineBinding(binding) &&
                    LibraryValidation.validLessonRef(binding.lesson)
                ? null
                : '/downloads';
          }
        }
        final fallback = features.discovery
            ? '/home'
            : features.library
            ? '/library'
            : '/account';
        if (features.discovery) {
          if (const {
            '/home',
            '/search',
            '/paths',
            '/recommendations',
          }.contains(path)) {
            return null;
          }
          if (path == '/course-preview' || path == '/related') {
            final entry = state.extra;
            return entry is DiscoveryEntry &&
                    entry.kind == DiscoveryKind.course &&
                    entry.reference != null
                ? null
                : '/search';
          }
        }
        if (features.library) {
          if (path == '/library' || path == '/subscriptions') return null;
          final extra = state.extra;
          if (path == '/library-course' ||
              path == '/library-path' ||
              (path == '/library-study' && learning != null)) {
            final ref = path == '/library-course' && extra is CourseCoverPreview
                ? extra.ref
                : extra;
            return ref is CourseRef && LibraryValidation.validCourseRef(ref)
                ? null
                : '/library';
          }
          if (path == '/player') {
            return features.video &&
                    playback != null &&
                    extra is LessonRef &&
                    LibraryValidation.validLessonRef(extra)
                ? null
                : '/library';
          }
          if (path == '/library-lesson') {
            return extra is LessonRef && LibraryValidation.validLessonRef(extra)
                ? null
                : '/library';
          }
        }
        return fallback;
      }
      return path == '/login' ? null : '/login';
    },
    routes: [
      GoRoute(path: '/', redirect: (_, _) => '/login'),
      GoRoute(path: '/identity', redirect: (_, _) => '/login'),
      gr8Route(
        path: '/login',
        builder: (context, state) =>
            bloc.state.stage == IdentityStage.unconfigured
            ? const FoundationPage()
            : const IdentityPage(),
      ),
      for (final entry in const [
        ('/home', DiscoveryMode.browse),
        ('/search', DiscoveryMode.search),
        ('/paths', DiscoveryMode.paths),
        ('/recommendations', DiscoveryMode.recommendations),
      ])
        gr8Route(
          path: entry.$1,
          builder: (_, state) => DiscoveryPage(
            key: ValueKey(state.uri.path),
            source: discovery,
            mode: entry.$2,
            library: features.library ? library : null,
            activity: features.activity ? activity : null,
            currentIdentity: currentIdentity,
            identityChanges: bloc.stream.map<void>((_) {}),
          ),
        ),
      gr8Route(
        path: '/course-preview',
        builder: (_, state) => DiscoveryCoursePage(
          source: discovery,
          selected: state.extra as DiscoveryEntry,
        ),
      ),
      gr8Route(
        path: '/related',
        builder: (_, state) => DiscoveryPage(
          source: discovery,
          mode: DiscoveryMode.related,
          anchor: state.extra as DiscoveryEntry,
        ),
      ),
      gr8Route(
        path: '/library',
        builder: (_, _) => LibraryPage(
          source: library,
          rewardHeader: LibraryRewardHeader(
            access: features.activity ? activity : null,
            currentIdentity: currentIdentity,
            identityChanges: bloc.stream.map<void>((_) {}),
          ),
        ),
      ),
      for (final path in const ['/library-course', '/library-path'])
        gr8Route(
          path: path,
          builder: (_, state) {
            final extra = state.extra;
            final preview = extra is CourseCoverPreview ? extra : null;
            final ref = preview?.ref ?? extra as CourseRef;
            return LibraryCoursePage(
              key: ValueKey((state.uri.path, ref)),
              source: library,
              course: ref,
              preview: preview,
              pathOnly: path == '/library-path',
              canReviewCertificate: learning != null,
              rewardHeader: LibraryRewardHeader(
                access: features.activity ? activity : null,
                currentIdentity: currentIdentity,
                identityChanges: bloc.stream.map<void>((_) {}),
              ),
            );
          },
        ),
      if (learning != null)
        gr8Route(
          path: '/library-study',
          builder: (_, state) => CourseWorkspacePage(
            key: ValueKey(state.extra),
            library: library,
            course: state.extra as CourseRef,
            video: playback,
            audio: audio,
            documents: documents,
            learning: learning,
            assessment: assessment,
            live: live,
          ),
        ),
      gr8Route(
        path: '/library-lesson',
        builder: (_, state) {
          final lesson = state.extra as LessonRef;
          return workspace
              ? CourseWorkspacePage(
                  key: ValueKey(lesson),
                  library: library,
                  course: lesson.course,
                  initialLesson: lesson,
                  video: playback,
                  audio: audio,
                  documents: documents,
                  learning: learning,
                  assessment: assessment,
                  live: live,
                )
              : LibraryLessonPage(source: library, lesson: lesson);
        },
      ),
      if (features.video && playback != null)
        gr8Route(
          path: '/player',
          builder: (_, state) => PlayerPage(
            key: ValueKey(state.extra),
            createBloc: () => PlaybackBloc(
              library: library,
              access: playback,
              lesson: state.extra as LessonRef,
              driver: MediaKitEngine.create,
            ),
          ),
        ),
      if (features.offline && offline != null) ...[
        gr8Route(
          path: '/downloads',
          builder: (_, _) => OfflinePage(downloads: offline),
        ),
        gr8Route(
          path: '/download-lesson',
          builder: (_, state) =>
              OfflinePage(downloads: offline, lesson: state.extra as LessonRef),
        ),
        gr8Route(
          path: '/offline-player',
          builder: (_, state) {
            final binding = state.extra as OfflineBinding;
            return PlayerPage(
              key: ValueKey(binding),
              createBloc: () => PlaybackBloc.offline(
                access: StoredPlaybackAccess(
                  offline.authority,
                  offline.store,
                  binding,
                ),
                lesson: binding.lesson,
                driver: MediaKitEngine.create,
              ),
            );
          },
        ),
      ],
      gr8Route(
        path: '/subscriptions',
        builder: (_, _) => LibrarySubscriptionsPage(source: library),
      ),
      gr8Route(
        path: '/settings',
        builder: (_, _) => ActivityPage(
          settingsOnly: true,
          access: features.activity ? activity : null,
          currentIdentity: currentIdentity,
          identityChanges: bloc.stream.map<void>((_) {}),
        ),
      ),
      gr8Route(
        path: '/activity',
        builder: (context, state) => features.activity && activity != null
            ? ActivityPage(
                key: const ValueKey('activity'),
                navigateSection: (section) => context.go(
                  section == ActivitySection.rewards
                      ? '/activity'
                      : '/activity?section=${section.name}',
                ),
                initialSection: switch (state.uri.queryParameters['section']) {
                  'notifications' => ActivitySection.notifications,
                  'messages' => ActivitySection.messages,
                  'challenges' => ActivitySection.challenges,
                  'shop' => ActivitySection.shop,
                  'league' => ActivitySection.league,
                  'friends' => ActivitySection.friends,
                  'reminders' => ActivitySection.reminders,
                  _ => ActivitySection.rewards,
                },
                access: activity,
                currentIdentity: currentIdentity,
                identityChanges: bloc.stream.map<void>((_) {}),
              )
            : const AccountPage(),
      ),
      gr8Route(path: '/account', builder: (_, _) => const AccountPage()),
      gr8Route(path: '/devices', builder: (_, _) => const DevicesPage()),
    ],
  );
}
