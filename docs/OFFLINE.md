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
