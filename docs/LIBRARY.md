# P04 Library

Status: native development candidate. Live API and owner visual acceptance are
not claimed. The approved immersive learning reference establishes the
library heading, path entry, query/filter controls, course cards with progress
and access notice, curriculum sections and lesson navigation. The same
shared RTL shell, brand tokens, Lucide geometry and typography apply.
Subscription information is read-only. No mock purchase, progress or
enrollment operation enters production.

## Design and ownership

- The feature is enabled only with a configured real LibrarySource. A single
  composition-root LearnerFeatures snapshot gates routes and shared navigation.
  P02 remains available when both Discovery and Library are unavailable;
  Library can operate independently of Discovery. Compact navigation stays
  at five destinations when both are enabled; recommendations remain in the
  drawer and home. No additional parallel shell.
- Application-level course/version and lesson references are opaque; they
  never grant entitlement. Every course and lesson opening re-reads through
  the source; denied/expired data cannot include curriculum or protected
  lesson metadata. Version mismatch, invalid progress, invalid resume,
  duplicate references and malformed pagination fail closed.
- Progress, subscription status and resume target are display-only server
  values. No locally derived authorization or completion. Refresh clears old
  detail and late responses cannot resurrect a closed route. Back navigation
  refreshes the originating course/library. A definitive list denial clears
  prior rows. No protected URL, playback token, media key, file, license,
  progress write or persistent cache in P04.
- P05 owns video; P06 offline; P07 document/audio; P08 learning writes and
  sync; P10 later settings/communication. The lesson screen is a metadata
  entry point, not a player or completion mechanism.

## Missing canonical contracts

Accepted backend Main exposes identity, not library, subscriptions, learner
curriculum, entitlement or resume operations. The entitlement and learning
drafts provide internal domain/service candidates but no accepted learner
OpenAPI read surface. Do not copy private drafts to the public repo, publish
guessed URLs, add a second HTTP client or infer entitlements from saved
catalog courses. The LibrarySource is an application port, not a wire schema.
A future approved generated SDK adapter must bind the current native session
and account, use scoped read APIs, refresh through the existing identity
boundary, clear data on logout/revocation, and honor server authorization.
The default unavailable source is not exposed as a broken production page.

## Acceptance

- Exact format/analyze/tests and affected native development builds.
- Actual branded widget captures with synthetic fixtures only; owner visual
  sign-off remains separate. Mobile, desktop, both themes, large text,
  denied/expired access, course, lesson and subscription views.
- Real protected library data, version-scoped curriculum, current entitlement,
  subscriptions and resume, cross-account/hidden-content denial, expired
  access and session lifecycle, using approved generated SDK and actual
  environment. These are mandatory before live P04 activation. P02 actual
  identity acceptance remains required.
- No backend schema, Docker/runtime, migration, deployment or release change
  in this Flutter source candidate.

## P04 correction — reference parity (2026-12-09)

The owner-designated live `https://gr8.academy/app` was opened interactively at courses, detail and path. Source: deployed chunk `780-73c6b9a83934ba69.js` and stylesheet `dfaf72b36462534d.css`; the original TypeScript deployment revision is not established (Academy Main has a placeholder route). The native library follows the reference: HUD, title, highlighted track link, server search/filter, compact horizontal cover cards in a responsive grid. The course detail presents a 160px cover, metadata, access status, progress/resume, path entry and collapsible syllabus, certificate entry and protected resource explanation. The interactive path projects ordered server lessons with reference zigzag geometry, current resume and completed status, no client XP awards, disabled denied nodes. Category/duration metadata is optional and bounded; neutral cover when unavailable. Shared cover also replaces the P03 home placeholder. No arbitrary artwork URLs or fake category inference.

The course overview route no longer opens an embedded player or reader; only exact lesson navigation enters the existing workspace, with its existing security boundaries and single content session. Certificate review delegates to existing learning workspace only when LearningAccess is configured; real certificate and resource content remain owned by approved adapters. The HUD uses the existing route-scoped ActivityBloc only if configured, no polling or persistence. The search debounce uses the existing generation-fenced server read; filters and paging remain server driven. No backend, schema, package dependency, Docker or Staging change. CI, captures, branded comparison and approved real SDK/device acceptance are separate gates.

## Page 02 — library reference correction (2026-12-09)

Owner requested exact page-by-page reconciliation. This candidate follows the deployed `courses` branch in AppPreview chunk `780-73c6b9a83934ba69.js` and the real cascade of `dfaf72b36462534d.css` plus common stylesheet `10ed7e883ed0b329.css`, located from the deployed HTML. Home PR #28 is the stacked base so the same reference HUD is used; course detail/capture PR #27 remains separate. No parallel widget/data architecture.

Match: HUD, 39px page-title tile with 26px icon, 24px Dana heading, 6px gaps, 13px description, highlighted track link, 14px-radius search with 12px padding, filter chips 7px gap / 9x13px padding / 11px text, 16px cards / 10px padding / 81x86px cover / 10px gaps, 13px title, 10px metadata, 7px progress and 17px trailing icon. One column below 1024px, two at and above 1024px, 9px grid spacing. Shared CourseCover now uses reference two concentric circular strokes at 13% opacity, 56/70px white bordered symbol, 30/38px glyph, top-right number-font code and bottom inline-end topic. Existing category mapping is retained; exact accent/illustration values not supplied by approved application contract remain a data gate. Large-text layout remains accessible. The extra subscription tile moves into the existing menu (route and authorization intact), matching the reference content. Server pagination, locked/expired access, error and empty handling remain truthful rather than copying browser demo state.

Geometry tests and light/dark mobile/desktop/empty captures; verify exact candidate CI, then compare actual private branded screenshots at identical viewport/content and device scale. The full header, original assets and pixel-diff acceptance remain open. No Academy, Main, server, dependency or deployment change.

## Page 03 — single-course reference correction (2026-12-09)

Stacked on the green Page 02 candidate PR #29, retaining the earlier Page 03 detail changes from PR #27 while refining them against the deployed `detail` and access-card branches and both stylesheets named above. PR #27's capture-protection code is not included in this stack; its overlapping detail hunks must be reconciled before merging either line of work. Main and server are untouched.

Reference order: reward HUD, back link (11px, 5px vertical padding), 160px cover with 20px radius, 24px Dana heading at 1.7 leading, 13px metadata, access card (14px padding, 9px spacing, 20px status glyph), progress card (15px padding, 10px spacing, 12px progress labels, 7px bar), 44px resume control, path entry shared with Page 02 (13px padding, 17px radius, 39px badge, 26px icon on detail), 17px syllabus heading, expandable 13px section header with inline disclosure, 39px lesson badges / 19px glyphs / 9px gaps / 10x8px row padding / 12px title / 10px metadata, certificate link and resources card. Native lesson authorization, locked/completed labels, refresh action, subscription routes, and actual server progress remain intact; browser-only simulated purchases and unsupported data are deliberately not fabricated. Track membership and actual resource/certificate metadata are contract-dependent.

Tests retain existing revocation, locked lessons, resume and subscription assertions; add card order, cover/progress/button geometry and scrolled syllabus captures in light/dark at mobile/desktop sizes. Exact CI and branded pixel comparisons remain required. The global header and native refresh affordance have not been pixel-reconciled in this candidate; original assets, matched content and reference rendering are still acceptance gates. No changes to Academy, server, dependency contracts or deployment.

## Page 04 — interactive course path reference correction (2026-12-09)

Stacked on green single-course PR #30. Source: deployed `path` branch / `y` component of `780-73c6b9a83934ba69.js` and final cascade of `dfaf72b36462534d.css`. Includes the separate course-details back link and centered 580px maximum path, 15px internal gap, 18px banner padding / 20px radius / 20px heading, 61px graduation emblem rotated -8 degrees with counter-rotated 36px glyph. No extra banner progress bar. Chapters have 13px radius, 12px padding, 13px title and 11px lesson count, final immersive inline layout and 6px spacing. Preserve shift cycle [0,1,2,1,0,3,0] across chapters with final 12%/20%/15% directional padding and 70/116/84px caps, rather than pre-override transforms. Nodes are 62px through 600px viewport, 67px above, 2px border, 5px solid offset shadow, recommended 4px outer outline and 12px dot. Lesson title 12px/1.8, status 10px, connector 3x16px only before a subsequent lesson; finish card has reference colors, 19px radius and 17x12px padding.

Retain real server completion/access, the server-selected resume target, disabled locked nodes and independent navigation; no simulated XP or fake completions. Keep readable dark-muted banner metadata rather than the low-contrast reference muted color on navy; retain large-text shift fallback. The global shell and actual original fonts are still unaccepted. Geometry assertions cover node size breakpoint, width, RTL direction, final connector absence, recommended state and locked access; capture mobile/desktop and both themes including finish. Exact CI and matching branded reference render comparison remain required; do not claim pixel identity. No change to Academy, server, Main, media protection or deployment.
