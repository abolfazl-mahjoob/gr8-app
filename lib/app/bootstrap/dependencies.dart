import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_origin.dart';
import '../../features/assessment/domain/assessment.dart';
import '../../features/learning/domain/learning.dart';
import '../../features/auth/data/identity_repository.dart';
import '../../features/auth/data/native_refresh_vault.dart';
import '../../features/auth/data/sdk_identity_gateway.dart';
import '../../features/auth/presentation/identity_bloc.dart';
import '../../features/discovery/domain/discovery.dart';
import '../../features/documents/domain/document.dart';
import '../../features/communication/domain/activity.dart';
import '../../features/settings/data/theme_preferences.dart';
import '../../features/library/domain/library.dart';
import '../../features/live/presentation/live_page.dart';
import '../../features/offline/data/offline_downloads.dart';
import '../../features/player/domain/video_playback.dart';
import '../router/app_router.dart';
import '../router/learner_destinations.dart';

final services = GetIt.instance;

void configureDependencies({
  IdentityRepository? identity,
  DiscoverySource discovery = const UnavailableDiscoverySource(),
  LibrarySource library = const UnavailableLibrarySource(),
  VideoPlaybackAccess? playback,
  MediaPlaybackAccess? audio,
  DocumentAccess? documents,
  LearningAccess? learning,
  AssessmentAccess? assessment,
  LiveClient? live,
  OfflineDownloads? offline,
  ActivityAccess? activity,
  ThemePreferences? themePreferences,
  String apiOrigin = const String.fromEnvironment('GR8_API_ORIGIN'),
}) {
  if (identity == null && apiOrigin.isNotEmpty) {
    ApiOrigin? origin;
    try {
      origin = ApiOrigin.parse(apiOrigin);
    } on FormatException {
      // Invalid or absent configuration stays visibly unconfigured.
    }
    if (origin != null) {
      final gateway = SdkIdentityGateway(
        origin,
        deviceLabel: 'GR8 · ${defaultTargetPlatform.name}',
      );
      services.registerSingleton<SdkIdentityGateway>(
        gateway,
        dispose: (gateway) => gateway.close(),
      );
      identity = IdentityRepository(
        gateway: gateway,
        vault: NativeRefreshVault(origin),
      );
    }
  }
  final features = LearnerFeatures(
    discovery: discovery is! UnavailableDiscoverySource,
    library: library is! UnavailableLibrarySource,
    video: playback != null && library is! UnavailableLibrarySource,
    offline: offline != null,
    activity: activity != null && identity != null,
  );
  services.registerSingleton<LearnerFeatures>(features);
  services.registerSingleton<ThemePreferences>(
    themePreferences ?? NativeThemePreferences(),
  );
  if (offline != null) {
    services.registerSingleton<OfflineDownloads>(
      offline,
      dispose: (value) => value.close(),
    );
  }
  final bloc = IdentityBloc(
    identity,
    onLogout: offline == null
        ? null
        : () async {
            try {
              await offline.lockSession();
            } catch (_) {
              // The local instance is terminal even if disk cleanup failed.
              // Do not prevent identity logout.
            }
          },
  )..add(const IdentityStarted());
  services.registerSingleton<IdentityBloc>(
    bloc,
    dispose: (bloc) => bloc.close(),
  );
  final refresh = IdentityRouteRefresh(bloc);
  services.registerSingleton<IdentityRouteRefresh>(
    refresh,
    dispose: (refresh) => refresh.dispose(),
  );
  services.registerLazySingleton<GoRouter>(
    () => createRouter(
      bloc,
      refresh,
      discovery,
      library,
      features,
      playback: playback,
      audio: audio,
      documents: documents,
      learning: learning,
      assessment: assessment,
      live: live,
      offline: offline,
      activity: activity,
      currentIdentity: () => bloc.state.stage == IdentityStage.signedIn
          ? identity?.identity
          : null,
    ),
    dispose: (router) => router.dispose(),
  );
}
