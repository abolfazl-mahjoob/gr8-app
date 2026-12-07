# GR8

A native, multi-platform learning experience for GR8 Academy, built with Flutter.

GR8 brings course libraries, media playback, learning progress, assessments and live learning into a cohesive client experience. The application is designed around one codebase with native interaction patterns for mobile, desktop and television.

## Engineering

| Area | Approach |
| --- | --- |
| UI | Flutter, reusable design system, adaptive layouts |
| State | BLoC, feature-scoped state and explicit events |
| Navigation | GoRouter |
| Data | Repository boundaries, versioned API contracts |
| Quality | Static analysis, unit, widget and visual regression tests |
| Delivery | GitHub-hosted CI, platform-specific native builds |

## Target platforms

Android · iOS · Windows · macOS · Linux · Android TV / Google TV

## Getting started

Install the Flutter version in `.fvmrc`.

```sh
flutter pub get --enforce-lockfile
dart format lib test
flutter analyze
flutter test
```

Native targets are generated from the pinned Flutter SDK and committed. Initial app identifiers and SDK artwork are development placeholders. Native targets and build prerequisites are tracked in the [roadmap](docs/ROADMAP.md). See the [architecture](docs/ARCHITECTURE.md) for module boundaries.

## Project status

P01 Foundation and P02 Identity are closed at their development scope; the owner approved the authentication design. See [Identity acceptance](docs/IDENTITY.md) and [roadmap](docs/ROADMAP.md). P03 Discovery is next. Live identity integration, installed-device acceptance and licensed release packaging remain required; platform targets are not a claim of released or certified binaries.

## Security

The client consumes authorized APIs. Business decisions, entitlement and sensitive media authorization remain server-side. See [SECURITY.md](SECURITY.md) for responsible disclosure.

## Rights

Copyright retained by the rights holder. No license to redistribute proprietary source or assets is granted by public visibility. Third-party dependencies retain their respective licenses. The SDK-generated scaffold includes the [Flutter license](licenses/flutter-sdk.txt).
