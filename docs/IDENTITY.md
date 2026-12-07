# P02 Identity acceptance

**Closed at Flutter development and owner-approved authentication-design scope (2026-12-07).** The owner approved the final mobile/desktop design and requested closure. P01 remains closed. This is not a claim of live identity or installed-product acceptance.

## Implemented

- Generated SDK is the runtime dependency; pinned dependencies and exact SDK regeneration. The reviewed public learner contract is the only native wire contract. Explicit HTTPS origin; no cookies, redirects, token logging, automatic retry or demo authentication.
- Serialized challenge, verification, restore, renewal, validation, session listing, revocation and logout. Delete the old refresh record before rotation; validate server identity before persisting a session. Access token in memory; origin-bound native refresh storage; readback and fail-closed handling.
- Persian RTL login/register/recovery, localized digits and Iranian phone normalization, six-cell OTP with native input, expiry/resend/edit, guarded account/device routes and foreground validation. Server authority is preserved. Local logout and confirmed remote revocation are distinct.
- Shared design primitives, native Lucide geometry, light/dark theme, original-brand private build contract and adaptive workspace. Standalone auth-only chrome, centered mobile card and joined desktop brand composition; see [approved design](IDENTITY_DESIGN.md).
- Android backup disabled and minimum SDK 23; iOS device-only Keychain, macOS login Keychain, Linux Secret Service/libsecret. No plaintext fallback. Actual platform behavior remains a gate.

## Verified baseline

- Exact candidate `2596775155996f01791b0826697ee5a8302a98c0`: [Client CI](https://github.com/abolfazl-mahjoob/gr8-app/actions/runs/47796991128) passed (57 Flutter tests, seven Python tests, no formatter differences, analysis and SDK verification).
- [Native development builds](https://github.com/abolfazl-mahjoob/gr8-app/actions/runs/47796991219) passed for Android, iOS simulator, macOS, Windows and Linux.
- Private branded widget review of the visually equivalent predecessor `e927cdc` captured nine screens with original fonts and artwork. The owner accepted the final desktop light/dark and unchanged mobile composition. The final candidate applies exact formatter output and a scroll-aware geometry assertion; no executable design difference. Private artifacts are not published in the public repository.
- [PR #7](https://github.com/abolfazl-mahjoob/gr8-app/pull/7) was squash-merged as `95ec53fd0b061d36753b3e7c6b09752c3d12931b`. The resulting Git tree is exactly the verified candidate tree `222db104a869f5a2bd1265532a28eccebd5714e8`. [Main CI](https://github.com/abolfazl-mahjoob/gr8-app/actions/runs/47820088084) is the post-merge check; consult its actual result. This acceptance record changes documentation only.
- The first Main CI exposed a compact 200% text-scale overflow in the non-capture fixture. The follow-up bounds the home-link text in its Row and runs ordinary widget tests on every CI event before any optional screenshot capture. Source closure requires this correction to pass; the approved normal-size composition is unchanged.

## Mandatory carried gates

| Gate | Required evidence |
| --- | --- |
| Real identity integration, before accepting live authenticated features | Authorized HTTPS OTP delivery, expiry, restart, refresh rotation/reuse, current/device/all revocation, negative authorization. The last observed protected identity endpoint was unavailable (503); no activation or server mutation performed. Recheck when backend is ready. |
| P11 installed-platform UX | Actual credential-store write/read/delete, backup exclusion, lifecycle, keyboard/focus, multi-instance refresh behavior and supported physical devices. Independent desktop processes may race rotation; verify server reuse protection. Storage cleanup failure is a blocking error, not success. |
| P12 release | Confirm native artwork and typeface redistribution rights, approved branded packaging, installation/update, signing where required, end-to-end regression and owner release acceptance. Public development CI intentionally uses fallback assets. |

No backend schema change, runtime change, deployment or product release is implied. Do not waive these gates because P02 development is closed. P03 may proceed against the reviewed contract and fixtures; real authenticated acceptance still depends on the identity gate.
