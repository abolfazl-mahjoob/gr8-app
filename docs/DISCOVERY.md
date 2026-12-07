# P03 Discovery

Status: native presentation and state-management candidate, not API or visual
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
