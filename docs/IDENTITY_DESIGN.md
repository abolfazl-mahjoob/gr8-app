# Native identity design

Status: reference-aligned implementation candidate, not visual acceptance.

The identity card follows the learning app's bordered, flat content surface,
centered 96 logical-pixel brand symbol, 24-point heading, muted copy, external
field labels, blue primary and outlined secondary actions. It uses the shared
adaptive shell, brand and Lucide components rather than an independent layout.
The public design-system fallback is not the final product branding.

Native extensions: real SMS/email, register/recover modes, OTP expiry and
resend, session security and revocation. These states use the same primitives
without demo values, fictional user data, or unauthorized navigation. Account
uses a centered tinted profile header and bordered icon-led rows; device
management uses the same content geometry. Signed-out pages do not expose
protected routes; signed-in navigation contains the implemented account
destination only. Additional learning destinations belong to their phases.
Actual backend state remains authoritative.

The shell's theme control changes the displayed theme without reinitializing
identity state. Its initial value follows the OS. Persisted user preferences
and notification actions belong to their feature phases.

For a branded native build, use the approved local asset contract in
[BRAND_BUILD.md](BRAND_BUILD.md). Original logo/typography and exact reference
state screenshot comparison remain required for visual acceptance. No web
source, fixture behavior or unauthorized private assets are included.
