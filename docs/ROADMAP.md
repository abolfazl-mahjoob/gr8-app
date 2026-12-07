# Implementation roadmap

The twelve phase identifiers are stable. Parallelize independent features after the foundation and relevant contract are established. A feature can be source-complete while actual API or device acceptance remains pending.

| Phase | Scope | Acceptance |
| --- | --- | --- |
| P01 Foundation | SDK, BLoC, GetIt, GoRouter, shared design system, API boundary, CI and native targets | reproducible build, verified dependencies, reference design and shared primitives |
| P02 Identity | OTP, session renewal/revocation, device management, secure storage | real login, expiry, logout and negative authorization tests |
| P03 Discovery | Home, search, recommendations and learning paths | design parity, pagination, empty/error states, real contract |
| P04 Library | Courses, lessons, subscriptions, entitlement and resume | authorized/denied access, actual course data |
| P05 Video | Native HLS/ABR, controls, watermark, secure playback; DRM subject to capability proof | real media, expiry/denial, platform-specific playback and performance |
| P06 Offline | Encrypted downloads, device-bound licenses, expiry, sync, cleanup | interruption, storage limits, tamper, expiry and restart tests |
| P07 Documents and audio | PDF, audio, bookmarks and notes | authorized access, real rendering and playback |
| P08 Learning and assessment | Progress, resume, exercise, assessment, certificate, sync | server-authoritative results and conflict handling |
| P09 Live | LiveKit participation, interaction, reconnect and replay | authorized real session, capability per target |
| P10 Gamification and communication | XP, levels, achievements, messaging, notifications and settings | server-authoritative rewards and real notification flows |
| P11 Platform UX | Mobile, desktop, TV focus/D-pad, keyboard, QR login, performance | visual comparison, real devices, accessibility and performance |
| P12 Build and release | Final API integration, packaging, signing, install/update, regression | signed release where required, installed device acceptance, owner approval |

## Quality gates

Use the approved visual reference, including interaction, layout, typography, assets and state variants. Compare golden screenshots to that reference. Unspecified designs or unlicensed assets require a decision, not a guessed implementation.

Each phase reports source changes, tests actually executed, real API/device evidence and remaining blockers. Use affected-scope checks and avoid duplicate builds. No phase is fully accepted from mocked responses, a green CI badge or an unsigned build alone.

## Current baseline

P01 in progress; the initial foundation is merged, and development builds passed for Android, iOS simulator, Windows, macOS and Linux. See [Foundation acceptance](FOUNDATION.md) for scope and remaining evidence. P02–P12 not started. The visual reference, approved redistributable assets, published API contract, device matrix and release signing remain separate acceptance inputs. Do not treat the foundation as a shipped application.
