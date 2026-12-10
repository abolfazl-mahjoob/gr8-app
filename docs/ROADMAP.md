# Implementation roadmap

The twelve phase identifiers are stable. Parallelize independent features after the foundation and relevant contract are established. A feature can be source-complete while actual API or device acceptance remains pending.

| Phase | Scope | Acceptance |
| --- | --- | --- |
| P01 Foundation | SDK, BLoC, GetIt, GoRouter, shared design system, API boundary, CI and native targets | reproducible development builds, verified dependencies, shared design primitives, generated SDK contract verification and CI |
| P02 Identity | OTP, session renewal/revocation, device management, secure storage | real login, expiry, logout and negative authorization tests |
| P03 Discovery | Home, search, recommendations and learning paths | design parity, pagination, empty/error states, real contract |
| P04 Library | Courses, lessons, subscriptions, entitlement and resume | authorized/denied access, actual course data |
| P05 Video | Native HLS/ABR, controls, watermark, secure playback without commercial DRM | real media, expiry/denial, platform-specific playback and performance |
| P06 Offline | Encrypted downloads, device-bound licenses, expiry, sync, cleanup | interruption, storage limits, tamper, expiry and restart tests |
| P07 Documents and audio | PDF, audio, bookmarks and notes | authorized access, real rendering and playback |
| P08 Learning and assessment | Progress, resume, exercise, assessment, certificate, sync | server-authoritative results and conflict handling |
| P09 Live | LiveKit learner participation, interaction and reconnect (no learner sharing, recording or replay) | authorized real session, capability per target |
| P10 Gamification and communication | XP, levels, achievements, messaging, notifications and settings | server-authoritative rewards and real notification flows |
| P11 Platform UX | Mobile, desktop, TV focus/D-pad, keyboard, QR login, performance | visual comparison, real devices, accessibility and performance |
| P12 Build and release | Final API integration, packaging, signing, install/update, regression | signed release where required, installed device acceptance, owner approval |

## Quality gates

For each product screen, establish its design reference, implement the screen, then compare the implemented UI with that reference, including interaction, layout, typography, assets and state variants. P01 establishes reusable primitives, not product-screen parity. Unspecified designs or unlicensed assets require a decision before use.

Each phase reports evidence appropriate to its scope. Real API, device and release acceptance remain mandatory for the phases that own them; synthetic contract verification and development builds are appropriate for the foundation only. Use affected-scope checks and avoid duplicate builds.

## Current baseline

P01 accepted and closed (2026-12-07), at source, development-build and contract-verification scope. See [Foundation acceptance](FOUNDATION.md) for evidence and downstream gates. P02 accepted and closed at source, development-build and owner-approved authentication-design scope (2026-12-07); see [Identity acceptance](IDENTITY.md). P03 Discovery development handoff is closed (2026-12-07): presentation and guarded integration are merged, with verified development builds and a private candidate SDK compatibility check. See [Discovery](DISCOVERY.md). Live P03 acceptance is open: default production routes remain gated pending the approved catalog SDK, actual API evidence, remaining path/personalization contracts and owner visual sign-off. P04 Library development code is merged and Main CI passed; live SDK and visual acceptance remain open. See [Library](LIBRARY.md). P05 Video development handoff is closed: PR #14 merged at ab6e10d, Client CI 48023054480 and Main CI 48024090266 passed. Live SDK, seamless ABR, native installed and visual acceptance remain open; see [Player](PLAYER.md). P06 Offline development handoff is closed: PR #15 merged at d72707a; Client CI 48031413754, five-target build 48031413812 and Main CI 48036425352 passed. Real device authority, cold-start admission and installed acceptance remain open; see [Offline](OFFLINE.md). P07 Documents and audio development handoff is closed: PR #16 merged at 97000df; Client CI 48044585738 and five-target native build 48044585757 passed. The approved text/annotations SDK, production media adapters, live persistence, installed and visual acceptance remain open; see [Reader](READER.md). P08 Learning and assessment development handoff is closed: PR #18 merged at c10d609; Client CI 48054093821, five-target build 48054094048 and Main CI 48055385463 passed. Real SDK, secure assessment drafts, journal composition, installed and visual acceptance remain open; see [Learning](LEARNING.md). P09 learner live room development handoff is merged at 6177ed6 (PR #19); Client CI 48061234882 and five-target native build 48061234922 passed. Main CI 48067670903 passed. Real LiveKit transport, approved room SDK and installed/visual acceptance remain open; see [Live](LIVE.md). P10 learner activity and settings development code was merged at c7c9887 (PR #20), with Client CI 48073569567 and five-target native build 48073569700 successful. Main Client CI 48076680256 also passed. Real activity SDK and installed/visual acceptance remain open. P03 reference correction merged at b0d724e (PR #21); Main CI 48135145459 passed. P10 reference correction merged at 8fa519f (PR #22); P04 reference correction merged at e6f138c (PR #23), Main CI 48182976559 passed. P05 architecture reconciliation merged at fa8a1d2 (PR #24), Main CI 48188823619 passed. P06 offline architecture reconciliation merged at 2c2e0df (PR #25), exact Client CI 48191590045 passed. P07 PDFium source and native proof are merged; production SDK and device acceptance remain open; see [Activity](ACTIVITY.md) and [Discovery](DISCOVERY.md).

### Carried acceptance gates

- Before any live authenticated feature is accepted, verify real authorized HTTPS identity, OTP delivery, expiry, refresh/revocation and negative authorization with the backend. Synthetic SDK and widget tests do not satisfy this gate.
- P11: verify installed native credential-store behavior, restarts, backup exclusion, multi-instance refresh behavior, keyboard/focus, real devices and TV UX.
- P12: verify artwork/font redistribution rights, approved private branded packaging, real integration, signed install/update and final regression. No product release or live API acceptance is implied by P02 source closure.

### P11 motion stabilization candidate

The shared GoRouter motion policy and artwork-only Hero transition are tracked in [Motion](MOTION.md). Preserve Main native capture/lifecycle and typography changes. CI must verify reduced motion, route transitions and media immediacy; physical gestures, frame pacing and upgrade acceptance remain open. No demo sources, API or server changes.

## Future work — native distribution and release packaging (P12)

**Deferred (2026-12-10).** Continue higher-priority product, media protection, reader and platform UX work on the existing roadmap. Resume this packaging work only when prioritized again; development/test builds remain available through the existing pipeline. This deferral does not waive release acceptance or prevent real-device engineering tests.

- Windows: stabilize `GR8 Installer.exe` / `GR8 Academy.exe`, signed installer, install/uninstall and upgrade verification.
- Android: optimized release APK and AAB, release signing and store readiness; Android TV/Google TV: verify compatibility and APK installation on real hardware.
- iOS: repair device IPA packaging (the `lipo` architecture verification step), authorized signing/provisioning and TestFlight/App Store or approved distribution paths. Simulator builds are not device installers.
- macOS: standard distribution package (proposed DMG), signing and notarization where required; Linux: portable distribution (proposed AppImage). Validate each proposed format before adoption.
- Shared release work: consistent names/icons/versioning, separate demo and production artifacts, reduce package size, one affected-scope build pipeline, trusted signing outside public CI, immutable verified release artifacts and secure install/update/regression checks. Review target store rules and distribution rights before publication.

No signing credentials, developer accounts, certificate purchase, store publication, new build formats or release automation are authorized by this entry. See [branding and packaging](BRANDING_RELEASE.md) for existing behavior. P12 remains open.

### P05/P07 media stabilization candidate

The native PDFium promotion uses the exact pinned proof dependency lock and the existing reader feature. The source candidate adds bounded facing-page rendering and preserves the existing authorization and mark geometry; native proof, all affected builds and review remain required. P05 retains the verified reopen/restore quality mechanism; adaptive buffer thresholds account for faster playback in wall-clock time. No production API, native device acceptance or release claim. See [Reader](READER.md) and [Player](PLAYER.md).


PR #41 only: owner-approved temporary Apple runner deferral (2026-12-10).
Source CI, PDFium proof and Windows/Android/Linux remain mandatory. macOS and
iOS simulator are pending on the final candidate; manual Apple builds and
future PR planning retain the normal policy. See [Reader](READER.md).


P07 viewport detail candidate: retain the base page and render one bounded
high-resolution visible region via the same authorized PDFium document.
Source geometry and encrypted native pixel-equivalence tests are required;
real-device performance and final Apple acceptance remain open.


Reader/player source follow-up: Persian normalization and exact word-range
search/selection, plus discontinuity-safe adaptation evidence and end-of-media
headroom. Keep the existing engines and authorization. Installed device,
actual SDK and performance acceptance remain separate gates; no deployment.


P11 performance source candidate: one lazy catalog viewport, stable theme and
native surface, duplicate frame suppression, localized live/watermark timers,
focus and reduced-motion refinements. See [P11 acceptance](PLATFORM_UX.md).
Physical device and profiling acceptance remain open. Optical/lab experiments
remain archived and excluded from the active flow.

## Deferred — live SDK and backend integration (execution step 6)

**Owner decision (2026-12-11):** defer the live SDK/backend integration work
until GR8 Academy backend contracts and the corresponding approved SDK are
ready. Do not introduce parallel API contracts, handwritten substitutes,
production fixture data or authorization bypasses while waiting. The existing
client feature boundaries, fail-closed behavior and native engines remain.

Resume with a reviewed versioned SDK/API contract and authorized Staging
access. Verify real identity/refresh/revocation, catalog and entitlements,
protected video/document/offline access, progress and annotation persistence,
learning/assessment/activity and LiveKit integration, including negative and
recovery scenarios. Reconcile all affected P02–P10 and P12 acceptance gates.
Independent device profiling, accessibility, and local development regression
may proceed without backend completion; native distribution/signing remains
separately deferred. Final live acceptance and public release cannot close
until the integration and its required evidence are complete.


## Source audit follow-up (2026-12-11)

See [App source audit](APP_AUDIT.md) for the reviewed baseline, bounded catalog
and reader corrections, historical branch disposition and remaining gates.
PR #41 native PDFium promotion, #42 viewport detail, #43 Persian text/ABR and
#44 P11 performance are merged. PR #42 native build 48592743388 passed all
five targets, superseding the temporary PR #41 Apple build omission for that
later candidate. PR #44 Main CI 48658426246 passed; its source-only planner
required no native rebuild. These are development evidence, not release or
installed-device acceptance. Step 6 and native distribution remain deferred.


## Deep performance and motion follow-up (2026-12-11)

Owner reported lag and unsatisfactory route animations. One scoped source
candidate addresses code-inspection findings on allocation and unnecessary UI
work, with profile-only frame diagnostics and a reproducible installed test
protocol. See [Deep performance](DEEP_PERFORMANCE.md). Real device numbers,
seamless native ABR and visual approval remain open. No optical/lab, SDK or
packaging work is reactivated.
