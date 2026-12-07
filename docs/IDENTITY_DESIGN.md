# P02 native screen design reference

Status: implementation design candidate, not owner visual sign-off.
This is the P02 screen reference; P11 owns further device-specific UX
optimization, not the initial product design.

## Composition

- Use the existing native brand color projection, Material theme and spacing
  tokens. No new palette, font binaries, logo artwork or design dependencies.
- Mobile/tablet and narrow desktop: GR8 wordmark text, a single centered
  scrollable form card (max 480 logical px), one sequential focus order.
- Expanded desktop (1024+): brand panel and the same form side by side,
  content max 1080 logical px. No duplicate domain state.
- Heading, purpose and step are visible before input; primary action is
  a filled button. Account creation is a separate secondary action; recovery
  and return to login are text actions. Both use the same validated OTP flow.
- OTP: a single accessible six-digit input with platform autofill, left-to-right
  digits, visible expiry countdown and disabled verification until six digits and
  before expiry.
  The 60-second resend hint follows the public retry contract; the server
  still enforces the rate limit. Changing contact cancels the challenge. A
  definite rate-limit denial preserves the prior still-valid challenge.
- Loading: shared status view for checking sessions, inline progress while
  requesting or verifying. Error and unconfirmed remote sign-out: live-region
  notices. Do not promise delivery or reveal account existence.
- Signed-in landing: confirmed-session card with access-management actions.
  Devices: current/other session status, device cards, refresh, confirmation
  before revocation, empty/error/truncated states. No fictional user profile.
- Dark/light use theme colors; no custom bitmap artwork. Persian is the initial product locale, aligned with the existing GR8 UI.
  Material localization and RTL come from Flutter's SDK. Normalize Persian
  and Arabic-Indic digits while preserving explicit international dialing.
  Permitted brand fonts still require review; no font licensing is implied.

## Verification

Run the actual app at narrow and expanded widths, both themes, increased text
scale and RTL. Check focus traversal, clipping, error/status announcements,
OTP autofill, all purpose transitions and device revocation confirmation.
Widget assertions exercise the real app and purpose transitions. Affected CI
also captures synthetic native widget screenshots using the runner's installed
review font (not a redistributable GR8 font or installed-device evidence).
Owner review and actual device visual acceptance remain separate.

## Review evidence

The 2026-12-07 rendered screen review includes seven PNGs: mobile login,
registration, OTP, desktop dark login, account, devices, and compact
large-text layout. The [artifact](https://github.com/abolfazl-mahjoob/gr8-app/actions/runs/47774178403/artifacts/16039429301)
contains only synthetic widget data, uses the runner's installed text font
and the SDK's Material icon font, and is retained for seven days.
The mobile/light and desktop/dark images were visually inspected;
the other states have automated interaction/layout evidence and are
available for owner review. This is not a signed build or device screenshot.
