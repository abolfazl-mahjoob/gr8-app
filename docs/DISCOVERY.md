# P03 Discovery

Status: development handoff closed (2026-12-07), not live API or owner visual
acceptance. The owner-approved immersive learning shell is the design basis.
The home hero, discovery rows, query and level filters, course/instructor/path
cards and explicit-topic suggestions share the existing RTL adaptive shell.
No progress, entitlements, gamification, learning resume, fake images or
invented personalization is shown. Those require their owning feature phases.

Signed-in routes: home, search, paths, recommendations, account. The same
identity guards remain in force. Search results are route-owned, transient,
and fenced against stale responses and pagination races. The list is bounded;
duplicate identifiers and malformed pagination are handled. Loading, prompt,
empty, denied, unavailable, retry and incremental-error states are explicit.

## Contract gate

The currently approved native SDK contains identity only. Do not copy
unreviewed private contracts, guess URLs, add a second HTTP client, or
introduce a demo repository in production. DiscoverySource is an application
port, not a wire schema. The default unavailable source keeps Discovery routes and navigation hidden
and preserves the accepted P02 account landing until the approved learner
projection is extended and regenerated. An explicitly injected real source
activates the routes; fixtures activate them only inside tests.
Tests inject synthetic source implementations only. No production API
integration or actual search results are claimed.

The next adapter must consume the approved generated SDK; preserve server
visibility, pagination and authorization. Explicit-topic recommendations
are not personalized or AI-backed. Path result details may only display
server-approved metadata; ordered course membership needs a reviewed
contract. No purchase, enrollment or lesson playback is granted by discovery.

## Acceptance

- Exact format/analyze/tests and affected native development builds.
- Review real rendered mobile and desktop screens in both themes with the
  approved assets; owner sign-off. Fixtures are clearly test-only evidence.
- Approved catalog/discovery projection, generated SDK adapter and real
  protected environment tests (published/hidden content, search/filter,
  pagination, recommendations and paths).
- P02 real identity acceptance remains required before live authenticated
  acceptance. No server activation, migration or deployment in this phase
  candidate.

Course previews re-read the selected stable course reference through the same
source boundary; denied or stale catalog data never substitutes for the full
response. Related results use a separate guarded route and the same query-state
logic. Returning from a preview preserves the original search route. Course
cards display only metadata supplied by the source. Path membership and access
remain dependent on a later reviewed contract.

## Candidate verification (2026-12-07)

- Candidate `11dc35f` passed all 66 Flutter tests, the identity and discovery
  screenshot fixtures, static analysis and exact identity SDK regeneration in
  [Client CI 47825413181](https://github.com/abolfazl-mahjoob/gr8-app/actions/runs/47825413181).
  Four formatter differences are corrected using exact output; the temporary
  formatter diagnostic is removed. Require exact latest candidate CI/build.
- The earlier private branded widget review captured nine screens with the
  original fonts/artwork; the current course-card/detail/related refinement
  requires its own branded review. Fixture data is not production evidence.
- The private proposed read-only projection and SDK adapter are under
  separate review against an unaccepted backend candidate. Public production
  still intentionally fails closed. No contract publication, runtime
  activation, migration, or deployment is claimed.

## Safe development integration boundary

P03 presentation can be integrated without degrading the working P02 account.
The router derives availability from the configured DiscoverySource; a default
UnavailableDiscoverySource keeps every discovery destination gated, including
direct links and course previews. Account/device navigation follows that same
availability. Test-only injection still exercises all views. The owner asked
to finish the phase; this boundary is a development handoff, not permission to
claim real API acceptance. Missing path membership, personalization, actual
SDK publication and protected environment verification remain explicit gates.
Exact CI and native build evidence is required before merge.

## Final development handoff (2026-12-07)

- [PR #10](https://github.com/abolfazl-mahjoob/gr8-app/pull/10) merged as `05e9eac6b4faba948e2add6571d5e1f2962f8b57`. Main has the exact tested tree `c0b961e308d25b9341e3f90c3e3ce3c5f3c3882b` of candidate `61ca7251f72f9ff8fdc128dae2dc859889a042bb`.
- [Client CI](https://github.com/abolfazl-mahjoob/gr8-app/actions/runs/47829162205): 66 Flutter tests, seven Python tests, formatting, analysis, native identity SDK reproducibility and screenshot fixtures passed. [Native build](https://github.com/abolfazl-mahjoob/gr8-app/actions/runs/47829162313): Android, iOS simulator, macOS, Windows, Linux passed.
- Private branded review of predecessor `72c35f6` passed with 11 actual Flutter captures using test-only content. The final change preserves the same Discovery presentation and gates its activation. Owner visual sign-off remains open.
- Separate private compatibility review generated the candidate SDK against the unaccepted backend draft and passed 68 Flutter tests, including the native adapter. This used the previous public presentation revision and is not the approved projection or a live test. The adapter and unpublished contract stay private.
- No production Discovery activation, backend merge, migration or deployment. Default P02 landing remains intact. Before live P03 acceptance, publish/reconcile the approved projection, wire the generated SDK, verify actual catalog visibility and searches, and resolve ordered path membership and personalization contracts. Independent later Flutter development may proceed against the approved contracts and test fixtures, without waiving these gates.

## P03 reference correction (2026-12-08)

The owner-designated live learner workspace was retrieved successfully at the primary site on 2026-12-08 (HTTP 200); its rendered desktop/mobile DOM and public stylesheet were examined. The home now follows the reference sequence: reward HUD, dark learning hero, daily missions, four statistics, continue card, paths entry, library rail and notices. Discovery is a separate header action. The five compact navigation slots and desktop order follow the reference, with unavailable capabilities visibly disabled rather than guessed routes. Approved identity and separately accepted player/reader/live designs remain intact.

Home uses the existing LibraryListBloc, validated course-detail reader and ActivityBloc; there is no new HTTP contract. Resume always re-enters existing authorization. Reward display fields are optional server values, never computed rewards; complete-list statistics require sufficient data. Global live/certificate counts, licensed course covers, ordered path membership, challenge/notes/shop/league/friends destinations and live SDK integration still require their owning contract. UI-only placeholders are honest, not invented account facts. Public captures use synthetic fixtures and the existing fallback assets. Matching screenshots in light/dark, mobile/desktop and the private branded build remain required before owner visual acceptance; no deployment or release is claimed.

The paths page now renders the reference's selectable path tabs, overview, progress and ordered stage cards when validated optional path metadata is supplied by the existing discovery source. Financial access and prerequisite state are separate display values. Stage actions re-read the existing catalog preview, never grant protected lesson access. A missing outline is explicitly unavailable rather than fabricated. Path topic search remains until the approved projection supports listing paths without a topic.

Review tests exercise populated synthetic library/reward values, 390/1440 light and dark captures, 320 large text, authorized resume and missing path membership. Native formatting, analysis, widget captures and affected builds still need exact candidate CI; the local toolchain is unavailable in this environment.

## Home reference correction (2026-12-09)

Owner requires exact parity with the deployed `https://gr8.academy/app`, page by page. Home only is reviewed in this candidate; the shared reward HUD and daily mission card use the same reference on other routes and are corrected in place rather than duplicated. Read the deployed home branch of `780-73c6b9a83934ba69.js`, final cascade of `dfaf72b36462534d.css`, and Academy `apps/shared/design-tokens/foundation.css`. The workspace heading uses Dana, not Pinar. Reference hero padding 20x16 mobile / 26 wide, 24–33px mobile and 27–38px wide heading, 1.55 leading, 42px compass, mark hidden below 480px, 84px tablet and 112px desktop. Content gap 16/20, HUD 17px radius, mission card 21px radius, progress 7px/quest 5px, stats 9px gap and 13px padding, continuation art 132/170px, rail 95px art and 72%/48%/three equal cards, heading and link typography follow the deployed selectors. Existing route authorization and server-derived values remain unchanged; no fake certificate/live counts or client-side grants. Current private brand assets, exact cover artwork/category data, header/shell parity and screenshot pixel-diff at identical viewport/scale/content are still acceptance gates. Existing native touch/accessibility behavior may differ from CSS; do not claim zero pixel difference without branded visual comparison. Test coverage adds real rendered scroll segments and geometry checks in both themes. Main remains unchanged until review; no Academy/server/deployment change.

## Page 05 — learning tracks reference correction (2026-12-09)

Stacked on green interactive path PR #31. Source of truth: deployed `L` learning-tracks component in `780-73c6b9a83934ba69.js`, final immersive selectors in `dfaf72b36462534d.css` and shared design tokens. Reconcile 16px hero radius, 18px padding, 23–34px title clamp, 60px emblem with 34px compass (44/24px at viewport <=359), 7px chip gap and 9x13px chip padding; overview radius 21px and 15px/12px padding, 7px progress, next-stage row with 12px padding and 44px button. Each stage is one 16px-radius surface with 14px padding, 48px circular status node, 25px glyph, 10px row gap, 8px internal gaps, 15px title, 11px status badges, 7px progress, 44px action and 3x24px connector before subsequent stages. Respect both themes, RTL and large-text wrapping. Completion, financial and educational status use only supplied optional fields; unknown is not granted access, and a missing reference disables its action. All actions still re-read authorized catalog preview; no lesson or purchase grants.

Explicit gaps versus the browser demonstration: retain the topic input because the current application port requires a nonempty term for paths; no supported list-without-topic contract is introduced. Bundle purchase controls and embedded interactive lesson graph are absent because canonical bundle/purchase and versioned authorized curriculum references are not available on this projection. These are separate contract gates, not UI placeholders or fabricated lesson paths. Next-stage action opens existing catalog preview instead of direct playback. Branded assets, common shell parity and matched-data pixel comparison are unaccepted. Review tests assert emblem breakpoint, 48px nodes, connector and progress geometry, disabled locked action, navigation to real preview, missing outline, both themes and large text. No API, Academy, server, Main or deployment change.
