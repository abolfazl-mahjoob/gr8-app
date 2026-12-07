# Architecture

One native Flutter client, with mobile, desktop and television presentation. Android TV uses the Android target; no separate TV app or web target.

## Source layout

- `lib/app`: composition, bootstrap, routing and app lifecycle.
- `lib/core`: cross-cutting networking, storage, security and error handling as needed.
- `lib/design_system`: tokens, themes, shared widgets and adaptive layouts.
- `lib/features`: feature-specific presentation, BLoC and data boundaries.
- `lib/platform`: native capabilities and platform adapters.
- `test`, `integration_test`: unit, BLoC, widget, golden and installed integration checks.

UI dispatches events to a feature BLoC and renders its state. BLoCs use repositories where data access is needed. Keep widget-local transient state local; do not create an interface or use-case class for every action. Register long-lived dependencies at the composition root. Keep high-frequency native player events out of global rebuilds.

The server owns identity, authorization, entitlement, progress, assessment and rewards. The client treats responses as untrusted input. Publish only reviewed client-facing OpenAPI projections and public design tokens; generate Dart clients from that versioned contract, never maintain a separate handwritten contract. Fixtures are synthetic and test-only. Never ship service credentials or internal endpoints.

Plan Dio for network access, Drift for structured local data, secure storage for session material, and platform-specific media integration after capability checks. Add packages when their feature uses them, not speculatively. The approved visual reference governs all product screens. The initial neutral development screen is not that reference.

## Delivery

Pin the Flutter toolchain, commit SDK-generated native sources and the dependency lockfile. Run Linux format/analyze/tests on changes; build affected native targets on pull requests and specific targets on demand with standard GitHub-hosted runners. The impact planner uses the candidate merge tree; unknown inputs trigger all native targets. Source checks remain mandatory for regular Dart changes. See [Foundation acceptance](FOUNDATION.md). Verify native binaries on real targets before release. No public pull request receives signing credentials or server privileges. Release signing is a separate trusted operation, configured only when needed.
