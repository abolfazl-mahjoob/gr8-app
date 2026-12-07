# Foundation acceptance

**P01 — Accepted and closed (2026-12-07).**

The foundation provides the reusable technical base for subsequent feature
implementation. It does not claim that product screens, live services or
installable releases have been accepted.

## Verified baseline

- Flutter SDK and locked dependencies; feature-first architecture, BLoC, GetIt
  and GoRouter.
- Shared light/dark theme, semantic colors, typography scale, spacing,
  standard control styles, adaptive layout and RTL/text-scale regression tests.
- Explicit HTTPS API origin and versioned native contract; reproducible
  Dart/Dio generation, locked dependency resolution, serializer generation,
  native compilation and six-operation synthetic HTTP contract probe.
- Affected native build planning, cached hosted CI, format, analysis and tests.
- Android, iOS simulator, Windows, macOS and Linux development builds verified.
- Final implementation baseline `e7f86daabd1c3c7734136cfbc6b7089211ae54d1`:
  [Main CI](https://github.com/abolfazl-mahjoob/gr8-app/actions/runs/47763882379)
  passed. The [native build evidence](https://github.com/abolfazl-mahjoob/gr8-app/actions/runs/47762094666)
  covers the SDK/contract candidate; the subsequent presentation-only change
  passed affected-scope verification without rebuilding unaffected platforms.

## Downstream acceptance gates

| Phase | Evidence still required |
| --- | --- |
| P02 Identity | SDK, secure session storage and owner-approved auth design are development-complete. Real authorization, renewal and revocation remain mandatory before live authenticated acceptance; see [P02 acceptance](IDENTITY.md). |
| Feature phases | Establish reference designs, implement product screens, then verify visual and functional parity; use only licensed assets. Add Drift when the first structured persistence feature requires it. |
| P11 Platform UX | Actual target-device behavior, TV focus/remote interaction, accessibility and performance. |
| P12 Build & Release | Signed packages where required, installation/update and release acceptance. |

The default platform typeface remains a development fallback until approved
redistributable brand fonts are available. No unlicensed font is bundled.
Keep internal contracts, secrets and deployment configuration out of the
public repository. Maintain the existing CI gates and locked dependencies.
