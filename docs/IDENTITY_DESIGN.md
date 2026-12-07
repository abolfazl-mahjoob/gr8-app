# Native identity design

**Status: owner-approved authentication design (2026-12-07), closed at development scope.** See [P02 acceptance](IDENTITY.md) for exact evidence and mandatory installed/release gates.

The owner clarified that sign-in uses the standalone login/register reference
rather than the learning workspace. Login, registration, recovery and OTP
have no learning-workspace navigation. A lightweight auth-only header shows
the original brand mark and working theme control; a quiet footer shows the
brand and a short learning tagline. Both use a thin semantic border and a
balanced minimum height. A single card remains centered when space permits,
capped at 560 logical pixels, on a subtle theme-derived background. Short
windows, keyboards and increased text scale allow vertical scrolling.
No marketing panel, invented destination, or additional external link.

The card follows the reference sequence: back-to-home link with Lucide arrow,
security notice with shield, three progress segments, phone/lock glyph tile,
heading, description, labeled input, hint, primary button with left arrow,
and inline underlined sign-up/sign-in link. OTP displays six cells over one
native input, expiry and resend actions, verify and edit-information links.
Email and recovery are real supported identity extensions, not demo behavior.
Domestic Iranian mobile input is converted to E.164 before submission.

Back to home opens the canonical public website in the external system
browser; no WebView, fake native catalog or unsafe route bypass. The native
registration contract has no display-name field, so the demo-only name field
is not collected or silently discarded. The authorized session is the final
identity outcome; onboarding and profile data belong to their feature phases.
No demo number/code or assurance of delivery is copied. The account and
device screens continue to use the shared authenticated learning shell.

All explicit icons use Lucide 0.468.0 native vector geometry. Brand-font
selection uses the existing approved local brand build contract. Public CI
uses fallback text fonts and cannot constitute final typography acceptance.
The private branded widget review used the original artwork and fonts. Native release redistribution rights and installed-device review remain required.

Theme switching uses the pinned Lucide sun/moon paths (sun in dark mode,
moon in light mode), rather than the generic palette glyph. Both auth and
learning shell share this selection; no change to the accepted form layout.

Expanded desktop refinement: from 1024 logical pixels the form narrows to
424 and sits in a centered group beside a 360-wide editorial brand panel.
The panel has no invented controls, navigation, or business claims. It uses
native decorative geometry, brand colors and approved Pinar typography.
The compact form and chrome remain unchanged. At increased text scale the
panel is omitted, and the same form remains scrollable. This was an intermediate desktop proposal, superseded by the joined composition below.

The subsequent desktop proposal joins the 424-wide form and 440-wide
editorial panel in one 864-wide, equal-height composition with a restrained
shadow and rounded outer frame. The original white mark is used on the dark
brand surface in both themes. Typography and the native orbital backdrop
replace the detached short promotional card. Mobile and accessibility
fallback remain single-card. The private light/dark desktop captures and unchanged mobile composition were approved by the owner on 2026-12-07. This approval is the accepted authentication design reference for subsequent native work, not an installed-device or release approval.
