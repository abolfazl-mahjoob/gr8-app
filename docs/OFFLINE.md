# P06 Offline — development candidate

Reuse P05 encrypted HLS and its single player/relay. Keep the approved SDK and
native license authority as the only source of account, device, entitlement,
signed immutable inventory, trusted time and unsealed key authorization.
No private wire schema, fabricated license, seed, raw key or plaintext media
on disk. Offline expiry is not remote instantaneous revocation.

The candidate introduces a serialized, quota-limited download queue and
content-addressed app-private files. Inventory entries have expected length and
SHA-256, are validated before admission, and commit via temporary-file rename.
Restart recovery removes partial files and re-verifies completed objects;
resume fetches missing objects only. No raw keys or signed grant catalog in
the content store. Native authority owns secure grant storage.

Acceptance still requires an approved SDK projection, verified device-bound
signature/unseal and anti-rollback clock implementation, app-private directory
and backup exclusion per platform, offline cold-start identity admission,
real encrypted download/player and reboot/expiry/tamper/quota tests.
Do not enable default production routes until these gates pass.

## Implemented candidate

- Separate verified offline admission, using the existing PlaybackBloc,
  HlsRelay and MediaKitEngine; one signed selected rendition only, no online
  authorization fallback, no offline key persistence, no local renewal.
- Recheck account/device/license/inventory and trusted time on every object,
  command and periodic player tick; close on invalidation. Local unseal is a
  required authority operation, not a Flutter-side imitation of device keys.
- Cancellable foreground queue, per-object atomic commits, repair under a
  freshly verified inventory, quota, restart revalidation and orphan cleanup.
  The directory must be exclusive, app-private and scoped to the adapter's
  account/device. Signed license renewal is explicit and online.
- Quality selection, progress, storage quota, pause/resume, renew, delete and
  playback management use the existing GR8 workspace and gated learner routes.
  Routes currently require signed-in identity. Explicit identity logout locks
  the bound authority, cancels downloads and removes ciphertext; the instance
  is terminal. Offline cold start, remote identity loss and native private-root
  provisioning still need the approved authority and lifecycle integration.
- Test fixtures are strictly test-only. Native Linux probe downloads encrypted
  synthetic HLS, reads the stored rendition through the same relay, seeks
  across rotating keys and confirms no re-fetch and no persisted raw keys.
  No actual device cryptography, screen capture policy or API acceptance is
  implied. Final visual reference and installed-device review remain open.

## P06 reconciliation — 2026-12-09

Academy ADR-0005 and NATIVE_MEDIA_COMPATIBILITY define the accepted target. Add explicit asset to OfflineBinding and storage slot (account/device/course/version/lesson/asset/generation/rendition). This is an application type, not a published wire schema; adapters must verify the signed inventory and exact asset scope. Old pre-release slots lacking asset identity are intentionally not migrated or trusted; orphan ciphertext is pruned after successful authoritative catalog recovery. No installed production migration assumed. One foreground queue and one player/relay remain. Stream hashes during inventory verification instead of materializing segments; actual playback still buffers and validates a full encrypted object before release. Reads do not create directories. Invalidation fences outstanding authorization/renewal, hides affected items immediately, and cancels transfer before deletion. Authority-stream failure locks the account queue; explicit deletion removes ciphertext even if revocation fails, surfacing the authority error. Real revocation still belongs to the authority, and disconnected licenses expire at validated trusted time rather than instantaneous remote revoke.

Native-only download UX: no distinct web download reference. Reuse shared GR8 components, quota from cached committed disk accounting (not total device free space), actual quality sizes and verified per-object progress, ready/active/attention filters and local trusted-time lease status. UI samples trusted time every 15 seconds while its bloc is mounted; failures disable playback eligibility, and real playback must reauthorize. No server polling, fake ETA, or new local license issuer. Desktop download navigation visible when the feature is configured. No claim of background OS jobs or partial-segment resumption; completed verified objects survive queue pauses/restart. Tests add asset isolation, no recreation after deletion, stale authorization/revocation, authority failure and trusted-clock UI state.

Remaining gates: approved Academy learner SDK and real signed JWS/EdDSA/JCS + device HPKE P-256 unseal/secure key storage and anti-rollback clock, native private non-backup directory, cold-start/account-switch lifecycle, real device expiry/reboot/capture tests and backend issuer/revocation acceptance. No independent PDF offline contract or audio offline activation in this phase; PDFium migration is P07. No dependencies, backend, schema, CI policy, server or Staging changes. Source and synthetic native test evidence do not imply real license security or installed device acceptance.
