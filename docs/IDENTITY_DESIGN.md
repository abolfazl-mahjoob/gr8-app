# Native identity design

Status: reference-aligned implementation candidate, not visual acceptance.

The native identity surface follows the current learning app design rather
than an independent sign-in composition. The reference uses one flat,
bordered card in the adaptive content column, a centered 96 logical-pixel
brand signature, centered 24-point heading, muted supporting copy, labeled
fields, and full-width blue primary and outlined secondary actions.
Compact/medium/expanded horizontal insets are 16/24/32 (12 below 360);
the content column is capped at 1040. No desktop promotional split panel.

The existing brand palette is retained. Primary actions remain blue with
white text in both themes; link, input, card and selection surfaces follow
semantic light/dark roles. Controls retain native touch and keyboard targets.

Native extensions: real SMS/email, register/recover modes, OTP expiry and
resend, session security and revocation. These states use the same primitives
without demo values, fictional user data, or unauthorized navigation. Account
uses a centered tinted profile header and bordered icon-led rows; device
management uses the same content geometry. Actual backend state remains
authoritative.

The text signature and system font are development fallbacks; original
brand artwork, approved redistributable typefaces and exact icon parity
remain visual acceptance inputs. Do not copy web sources, private assets or
demo state into the native client. Navigation outside P02 is not fabricated.
Compare actual rendered Flutter surfaces and approved reference states at
matching widths, themes and text scales; native focus/accessibility and real
device/identity integration are separate checks. No pixel parity claim.
