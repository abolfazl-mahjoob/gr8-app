# App source audit — 2026-12-11

## Reviewed baseline

Main `db0bd69af28407062780429ac2935858f9900956`. The app retains the feature-first Flutter
architecture, GetIt, GoRouter, route-scoped BLoCs, one MediaKit video/audio
engine and the authorized PDFium reader. Reviewed the canonical architecture,
roadmap, public SDK projection, feature source boundaries, existing test and
native build evidence and older review branches. The published OpenAPI
projection has six identity paths; non-identity ports are not production
SDK implementations. Live integration is owner-deferred. This is a source
review, not a penetration test, exhaustive visual comparison, or installed
device measurement.

## Findings and candidate corrections

| Finding | Disposition |
| --- | --- |
| Library/discovery stop fetching at 500 but a final 50-row page could overshoot | Clamp the retained merged collection to 500, preserving prior ordering and updated rows; regression tests cross the boundary. |
| Discovery pagination kept old rows after definitive access denial | Clear rows and cursor on denial, like the library boundary. Transient errors retain retry state. |
| Reader search could return partial protected text after cancellation/expiry on an asynchronous error | Return no hits for invalidated/cancelled search; retain partial results only for an active session. Regression with pending second-page read. |
| Historical roadmap and reader evidence use candidate wording after merges | Reconcile source/build evidence and maintain real SDK/device/release gates. |
| Six older visual review branches are already ancestors of Main (PR 29–34) | No additional source merge needed. Retain branch history. |
| PR 27 is divergent and includes superseded native capture proposal | Do not merge as-is; retain for review. Existing accepted native capture/lifecycle design remains authoritative. |
| Archived visual-protection experiment | No optical/lab/forensic experiment paths in active source tree. No reactivation. |

## Outstanding gates (not source closure)

- Real entitlement, Edge/SDK integration, authenticated encrypted document
  delivery, live annotations/progress, offline authority and LiveKit.
  Existing fail-closed boundaries must remain until approved integration.
- Branded visual comparison against authorized reference and installed
  accessibility, Android TV physical input, QR/device-login contract.
- Device RAM/CPU/GPU/latency/thermal measurements and real media security,
  capture coverage, large PDF, seamless ABR evidence; see PLATFORM_UX.md
  and media feature handoffs.
- PDFium/native distribution notices, approved font/artwork rights,
  signing, physical iOS package and install/update acceptance.
- The previous full-page sharpen API and raster fixture path still exist
  for development proof; do not activate them as production fallbacks.
  The one-PR Apple exception is historical; removal of inert CI policy
  belongs to reviewed CI maintenance, not a release waiver.

No server/schema, SDK, dependency, packaging, security-policy or native
workflow change in this audit. Actual CI and merge must precede source
acceptance. No runtime or public-release acceptance is implied.
