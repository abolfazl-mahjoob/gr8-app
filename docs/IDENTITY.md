# P02 — Identity implementation and acceptance

Status: **in development; not accepted**. P01 remains closed. The learner
identity projection in contracts/openapi.json is the only native wire
contract. The application's identity boundary must use the generated SDK,
not independently maintained request JSON or URLs.

## Core design

One session repository serializes challenge, verification, restore, renewal,
validation, listing, revocation and logout. A refresh token is removed from
native secret storage before rotation: an ambiguous response or crash cannot
cause the old token to be retried. A new session is persisted only after the
server confirms identity. Access tokens stay in memory. All session errors
are sanitized, and local sign-out and remote revocation are distinct outcomes.
Test doubles are confined to tests.

## Remaining acceptance

- Integrate the generated SDK and origin-bound OS credential storage; pin
  dependencies and validate the application lockfile and platform configuration.
- Implement BLoC, guarded navigation, register/login/recovery OTP and device
  management screens; approve reference design and compare actual screens.
- Verify restart, foreground, concurrency, storage failure, denial, revocation,
  OTP expiry and invalid input; test on the actual native targets.
- Confirm actual HTTPS identity API, authorized test account and provider
  delivery in an approved test environment. Synthetic probes are not live
  acceptance. No privileged runtime address or credential belongs in this
  public repository.
- Record exact candidate and main CI, affected build/device evidence, and
  accepted design and backend integration before closing P02.

No backend schema, runtime or deployment change is implied by this candidate.
