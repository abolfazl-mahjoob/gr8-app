# Native design foundation

The learning client uses a single native design system: the approved learning
experience's semantic palette, type scale, spacing and shape tokens, shared
card/field/button styles, Lucide v0.468.0 stroke geometry and adaptive shell.
Native controls retain a 48 logical-pixel minimum action target and keyboard
focus. The shell switches between bottom navigation below 640, a 76-wide
rail from 640 and a 230-wide sidebar from 1024; content is capped at 1040.
Feature routes supply only implemented, authorized destinations.

The brand artwork and typography are separate local build inputs. Development
and public CI intentionally use a text signature and system font. The visual
review font resolver verifies Persian and Latin glyph coverage, including
numbers and separators, before rendering any public screenshots. For an
approved, privately assembled release, use the [brand build guide](BRAND_BUILD.md).
No remote asset fetching or private repository dependency is introduced.

Review the real reference states and native captures at matching viewport
sizes and themes, including increased text scale and RTL. Widget tests and
synthetic screenshots are development evidence, not visual parity or
installed-device acceptance. Do not copy unlicensed fonts or artwork.

The learner navigation now uses the reference's five compact slots and ordered side navigation when discovery is available; disabled slots are intentional until their actual feature capability exists. Discovery and recommendations remain reachable via the drawer/header. The independent account/library entry remains valid while the approved discovery source is absent. See DISCOVERY.md for the 2026-12-08 reference correction. Do not equate development captures with a branded visual match.


P11 candidate: use the same workspace shell with lazy variable-height sliver
rows for paginated library/search results, keeping reference geometry and one
scroll owner. Existing ordinary content layout remains for other screens.
Navigation focus and facing-page activation use Flutter controls.
