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
