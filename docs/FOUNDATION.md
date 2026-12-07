# Foundation acceptance

The first foundation change is merged. Its client checks and all five development
build jobs passed. Development outputs are not signed releases or installed-device
acceptance.

## Implementation boundary

- Accessible status presentation and constraint-based width classes are reusable
  infrastructure. The native light and dark themes use the approved brand color
  palette, without bundling fonts or artwork. Full product visual acceptance
  still requires the reference design.
- API origin validation accepts only explicitly supplied HTTPS origins. The
  versioned native contract is validated and generated in a disposable SDK
  verification job; see [native contract](../contracts/README.md). Live API
  integration and authorization remain separate acceptance gates.
- No network, persistence or secure-storage packages are added without an actual
  feature and reviewed contract. Use Dio, Drift and platform secure storage when
  their first concrete use is implemented; do not create a parallel API model.
- The native impact planner selects changed platform targets and builds all
  targets for shared or unknown native inputs. Regular feature Dart changes
  receive source checks; explicit platform verification remains available.
- SDK and dependency caching accelerate hosted checks without replacing evidence.
  Formatting, analysis and tests are separate failure-reporting steps. Main source
  verification remains fresh until trusted equivalent-input promotion is
  implemented and independently verified. Do not waive it.

## Open acceptance inputs

| Input | Required evidence |
| --- | --- |
| Product visual reference | Approved layouts, state variants and redistributable tokens/assets; compare screenshots to that reference |
| API contract | Successful native contract generation, compiler and loopback probe; reviewed application integration |
| Native capability | Installed smoke checks on the target devices; TV focus and remote validation |
| Release credentials | Separate trusted release workflow in P12, never public PR jobs |

Keep real configuration outside source, and never publish internal API
specifications, credentials, private assets or test user data. Product designs and integration of the generated API client remain pending until their approved inputs and evidence exist.
The current milestone is a development foundation, not a fully accepted P01.
