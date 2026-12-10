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

Native targets are generated from the pinned Flutter SDK and committed. Owner-supplied artwork is bundled in all builds and projected into native app icons. App identifiers remain development identifiers until release acceptance. Native targets and build prerequisites are tracked in the [roadmap](docs/ROADMAP.md). See the [architecture](docs/ARCHITECTURE.md) for module boundaries.

## Windows installer

The Native build workflow produces `GR8 Installer.exe` for every Windows build.
Download the `GR8-Windows-Installer` artifact and extract/send the EXE, not its
GitHub transport archive. For a local Windows build (Visual Studio C++ tools
and Inno Setup 6 installed):

```powershell
flutter pub get --enforce-lockfile
flutter build windows --release
./windows/installer/package.ps1
```

See [branding and packaging](docs/BRANDING_RELEASE.md) for icon regeneration,
installer checks, private font staging and remaining release gates.

## Project status

P01–P06 and P08–P10 development handoffs are merged. P07 PDFium source and native proof are merged; production SDK activation and installed acceptance remain pending. P11 platform UX/performance source work is tracked in [Platform UX](docs/PLATFORM_UX.md); installed-device and P12 release acceptance remain open. See the [roadmap](docs/ROADMAP.md) and [reader handoff](docs/READER.md). Live API and document/annotation SDK integration, installed-device acceptance and licensed release packaging remain required; platform targets are not a claim of released or certified binaries.

## Security

The client consumes authorized APIs. Business decisions, entitlement and sensitive media authorization remain server-side. See [SECURITY.md](SECURITY.md) for responsible disclosure.

## Rights

Copyright retained by the rights holder. No license to redistribute proprietary source or assets is granted by public visibility. Third-party dependencies retain their respective licenses. The SDK-generated scaffold includes the [Flutter license](licenses/flutter-sdk.txt).
