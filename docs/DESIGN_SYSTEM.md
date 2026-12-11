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

The learner navigation now uses the reference's five compact slots and ordered side navigation when discovery is available; disabled slots are intentional until their actual feature capability exists. Discovery, recommendations and enabled messages remain reachable through the visible sidebar or compact drawer. The independent account/library entry remains valid while the approved discovery source is absent. See DISCOVERY.md for the 2026-12-08 reference correction. Do not equate development captures with a branded visual match.


P11 candidate: use the same workspace shell with lazy variable-height sliver
rows for paginated library/search results, keeping reference geometry and one
scroll owner. Existing ordinary content layout remains for other screens.
Navigation focus and facing-page activation use Flutter controls.


## Owner UX refinements — 2026-12-11

- One `Gr8WorkspaceHeader` owns learner and course header height, border,
  action styling, theme action and logical RTL placement. Course artwork is
  at the leading/right side beside Back, not at the trailing/left edge.
- Keep existing 640/1024 shell breakpoints: compact has the drawer/menu,
  76-wide rail uses the app icon, 230-wide sidebar uses the full logo.
  Drawer and header menu are absent when the sidebar/rail is visible;
  search, recommendations and enabled messages remain reachable there.
- The course syllabus opener is visible only when an ordinary lesson has
  no visible syllabus sidebar. Keep the existing dedicated focus/live
  behavior and preserve the video download action independently. No empty
  footer bar on wide document lessons and no remount of protected content.
- Input and multiline field decoration is shared by the theme: canonical
  surface fill, 12 px radius, 14/12 logical pixel insets, muted hint and label,
  subtle hover, disabled fill, explicit primary/error focus borders. Preserve
  the accessible control-line contrast and 48 px action target. These are
  native adaptations of the Academy panel tokens, not pixel parity claims.

Regression coverage exercises the breakpoints, drawer visibility, rail/full
brand selection, shared course header and syllabus availability, field state
colors and the existing protected reader lifecycle. Installed visual review
remains open.
