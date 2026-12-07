# P02 — Identity implementation and acceptance

Status: **functional source candidate; not accepted**. P01 remains closed.
The learner projection in contracts/openapi.json is the only native wire
contract. The generated SDK is a runtime path dependency, independently
regenerated and compared in CI. The application lock was resolved using the
pinned Flutter toolchain, not manually edited. No private backend source or
deployment address is published.

## Design

- One repository serializes challenge, verification, restore, renewal,
  validation, session listing, revocation and logout. Delete the old refresh
  token before sending it: crash or ambiguous response cannot replay it.
- Store only the origin-bound refresh record in native credential storage.
  Access tokens are in memory. Confirm server identity before persisting a
  session. Read back writes and deletion; fail closed on storage error.
- Explicit HTTPS origin via GR8_API_ORIGIN. Missing/invalid config is
  unavailable, not a demo login. SDK transport sets native headers and
  per-request bearer; no cookies, redirects, token logging or automatic retries.
- BLoC handles sequential events, route guards and resume validation.
  Functional sign-in/register/recover OTP, current account and device/session
  views reuse the shared theme. Persian RTL copy, localized digits and OTP
  countdown are implemented; owner visual approval remains open. The account route is the next-feature entry point.
- Local logout and confirmed remote revocation are distinct. A storage
  cleanup failure is a blocking error, not success. Multiple independent
  desktop processes may race a rotation; server reuse protection fails
  closed. Verify multi-instance behavior on supported devices.
- Android backup disabled, min SDK 23. iOS Keychain device-only access;
  macOS ordinary login Keychain avoids cross-app sharing/provisioning.
  Linux requires a functioning Secret Service/keyring and libsecret.
  No fallback to plain storage. Installed behavior is not yet verified.

## Acceptance

- Exact candidate format, analyze, tests, SDK reproducibility and native
  development builds; then reviewed merge and exact main CI.
- Approve reference screens, compare actual UI, text scale, keyboard, RTL,
  states and licensed assets; functional candidate is not visual sign-off.
- Real HTTPS identity API, authorized synthetic learner and actual provider
  sandbox/approved delivery in a safe environment. Verify OTP, expiry,
  restart, renewal, concurrent requests, revoke current/device/all and
  negative authorization. No public privileged addresses or credentials.
- Installed secure storage write/read/delete, restart, backup exclusion
  and foreground validation on actual target platforms. Native build
  and mocked unit/widget evidence do not replace these checks.
- No backend schema, runtime or deployment change is implied by this PR.
  Do not close P02 until its owning acceptance evidence is recorded.

## Current verification boundary (2026-12-07)

- Integrated candidate `c6b8e0f`: locked dependencies and analysis passed,
  40 tests passed; all five development builds passed (Android, iOS simulator,
  macOS, Windows, Linux). Client CI was not green: formatting and generated
  SDK byte comparison failed. The generated source and header fixture are
  corrected in subsequent commits; require fresh exact-head checks.
- Protected Staging is not ready for identity integration: an authorized,
  read-only infrastructure check observed the identity API stopped and its
  HTTPS route returning 503. No service state was changed. Activation belongs
  to the backend's protected-environment acceptance, not this public client.
- Real provider delivery, native credential-store operation on installed
  devices, and approved visual reference remain acceptance blockers.

## Design implementation

See [P02 screen reference](IDENTITY_DESIGN.md). The functional baseline
`63dc743` passed Client CI 47769986304 and all five development builds in
47769986254, including 47 Flutter tests. The adaptive UI revision requires
its own affected-source verification. Design and real-device acceptance are
still distinct; the protected backend remains a separate runtime gate.

## Persian visual candidate

The proposed screen reference is implemented using the existing theme, the
Flutter SDK Persian localization, and a single adaptive layout. The
localized candidate's preparation run 47772962063 passed 49 Flutter tests
and analysis; its toolchain-generated lock and formatted source are
committed for exact verification. No third-party font files are included.

The exact Persian candidate `53f1dbd` passed locked dependency resolution,
format, analysis, SDK regeneration and 51 Flutter tests in run 47773665351.
Its six rendered synthetic screen previews were uploaded. Visual review
identified missing test-only Material icon glyphs; the following revision
loads the installed SDK icon font for accurate review and adds narrow
large-text and resend-boundary coverage. No font files are published.

The next candidate `10f96d3` passed analysis and all 53 tests after the
formatter ran in its draft diagnostic; its formatted files are committed
in the following exact candidate. Seven synthetic screenshots were
uploaded in [visual review](https://github.com/abolfazl-mahjoob/gr8-app/actions/runs/47774178403/artifacts/16039429301).
The mobile light and desktop dark renders were independently inspected:
RTL layout, form hierarchy, themed controls and Material icon glyphs
were visible. Compact increased-text and register/recovery/device
interactions were checked by widget tests. The review font is an installed
runner font, not the approved GR8 brand font.

A fresh read-only infrastructure check still observed an unavailable
protected HTTPS identity route (503). Keep live integration and installed
device acceptance open. Source verification, visual candidate review,
and runtime acceptance are distinct; no production readiness claimed.

## Reference-aligned visual revision

The previously verified `015ad52` baseline passed Client CI 47774526464 and
Native build 47774526461. This revision replaces the independent sign-in
composition with the learning app's card, field, content-width and profile
patterns. Domain, gateway, secure storage, routing and authorization behavior
are unchanged. Existing mock visual review remains distinct from exact
reference comparison, licensed typography/artwork and real devices.

The visual revision `0b7b163` passed analysis and all 53 tests in run
47780699926; the formatter identified three files. The screenshot review
confirmed the new single-card geometry and identified test-font issues in
the app bar and channel controls. Follow-up changes preserve the shared text
theme for those controls, correct input direction, and add geometry and
blue-primary regression assertions. No original brand artwork is included.

## Shared reference shell

The visual foundation now uses one native shell, responsive navigation,
Lucide v0.468.0, an in-session theme control and an isolated brand build
contract. Auth, profile and devices use the shared geometry; protected
navigation remains unavailable before sign-in. Only implemented destinations
are supplied. Real approved artwork and native font files are required for
branded captures; public CI deliberately excludes them. The 07888dc candidate
passed 53 tests and analysis but still had format differences. The shared
shell revision requires its own CI and native verification.

The shared-shell candidate `a17edcc` passed 56 Flutter tests, seven Python
tool tests, analysis and exact SDK verification in run 47783081301. Eight
synthetic screen previews were captured; mobile/light and desktop/dark
sign-in renders were inspected. The format gate identified five files; the
following candidate commits the exact formatter output and removes the
temporary diagnostic. The screenshot review is not an approved branded
build or installed-device proof.

## Standalone login correction

Owner requested the standalone sign-in reference, with no header/footer and
a centered login card. The UI now includes the reference control sequence,
inline links, six-cell OTP, external website home link and localized
Iranian phone input; domain authorization, session storage and SDK contract
are unchanged. The public demonstration's name input and mock data are not
part of the native identity API. Brand font packaging remains subject to
approved native assets and verified rights. Exact CI required.

The standalone candidate `fd5180d` passed prepared lock/format, static
analysis, SDK regeneration and 56 Flutter tests in run 47785751530.
Eight synthetic screen captures are available in artifact 16045160216;
mobile/light and desktop/dark were visually inspected. The card is centered
and the application header/footer are absent. The following candidate commits
the exact solver lock and formatter outputs and removes preparation from CI.
The screenshots use the development fallback font, not accepted typography.

## Auth-only brand chrome

The owner refined the standalone exception to request a minimal coded header
and footer while preserving the existing form and centered card. The header
uses the shared brand mark and theme control; the footer uses quiet typography
and a semantic divider. Latin brand text in headings uses the Nunito family
when branded assets are enabled. The full learning navigation remains absent.
Private branded screenshot review is separate from public fallback CI.

Desktop-specific composition and official Lucide sun/moon controls were
verified on candidate 341c63b: all 56 Flutter tests, static analysis and
native SDK regeneration passed in run 47794943147. Three Dart formatting
differences were corrected using the exact formatter output; the temporary
formatter diagnostic was removed. The mobile form remains unchanged, and
the desktop companion disappears at large text scale. Branded rendering
and owner approval are distinct from source verification.
