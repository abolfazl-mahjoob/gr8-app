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
