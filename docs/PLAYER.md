# P05 Video — initial development candidate

Owner approved media_kit and a new original, restrained, content-first player
design on 2026-12-07. One Flutter presentation across mobile, desktop and TV;
native engine capability is verified per target. No vendor DRM. Standard
protected HLS, backend-controlled entitlement and AES key delivery remain the
authority. Do not copy unpublished private backend routes, schemas or secrets
into this public repository.

## First slice

- Pinned media_kit engine, video surface without stock controls, initial
  branded dark control deck with timeline, playback, skips, speed and focus
  callback. These are components, not yet a full connected product screen.
- Candidate per-playback IPv4 loopback relay with random capability, restricted
  relative HLS object paths, manifest-derived admission and no arbitrary
  upstream URL/credential forwarding. Port receives typed objects only.
  No persistent cache. Current parser deliberately restricts playback to a
  reviewed simple encrypted MPEG-TS VOD subset. Do not activate it until
  exact manifest interoperability, expiry, cancellation and security tests.
- No production source, route, or fabricated entitlement. The generated SDK
  currently cannot issue learner playback grants. The eventual adapter must
  consume only the approved projection, separate key and segment authority,
  bind immutable generation/account/session/device, renew single-flight and
  fail closed on revocation. Never expose raw content keys in logs or storage.
- Dependency lock must be resolved by pinned Flutter; do not merge until
  lockfile, format, analyzer, tests, licenses and affected native builds pass.

## Second slice: immersive experience and lifecycle

- Route and lesson CTA require both the existing Library capability and an
  explicitly configured authorized playback adapter. Default remains unavailable.
  The controller re-reads lesson metadata, rejects mismatches/denials, obtains
  a fresh scoped session, and controls the native engine through one route owner.
- Renewal is single-flight, jittered 45–75 seconds before expiry; expiry,
  invalidation, route disposal and backgrounding block the visible surface and
  release the relay/engine. No raw errors or media credentials in presentation.
- Adaptive dark video stage, shared brand mark, moving visible watermark,
  focus mode, timeline/skip/speed/volume, resume, J/L/F keyboard shortcuts,
  touch reveal and double-tap. Focus mode stays within the Flutter surface;
  native system fullscreen and TV installed behavior remain unverified.
- First slice exact Client CI and all five native development targets passed;
  macOS required an independent dispatch on the same commit. Second slice
  requires its own CI evidence. The SDK adapter and real HLS tests remain open.

## Evidence planned for the second slice

CI captures the Flutter stage using synthetic visual fixtures (no video frame
or device claim) at mobile, landscape, desktop and TV layout sizes. The
affected Linux CI step generates two synthetic FFmpeg renditions with
AES-128 per-segment IVs and multiple period keys, and exercises headless
libmpv playback plus a seek across periods using the same engine options.
This does not prove texture rendering, ABR switching or device playback.
Native engine capability must be measured, not inferred from library support:
mpv's hls-bitrate selection alone is not network-adaptive ABR. Keep quality
controls unavailable until a tested policy and capability are established.
The authorized source must enforce byte limits while reading, not only after
allocation, and cancel every outstanding operation on close.

## Owner-approved visual direction

Use the compact overlay wireframe approved in the design discussion: thin
timeline and single control row inside the real video rectangle, no duplicate
title or separate control card. White transport, blue progress from the GR8
palette; no yellow emphasis. Touch targets stay 48 logical pixels. Settings
use anchored submenus, not an expanding panel. Expose actual buffer position,
local scrub preview and one seek per drag; hover previews time only until
an authorized thumbnail contract exists. Focus stays on the same video
surface and watermark. Portrait, landscape, desktop and TV center the video in the available
viewport below the header. The timeline and menu use the shared brand
font rules with Latin fallback; public CI still uses an approved fallback
font, not the private Dana/Nunito assets. Owner visual acceptance requires
an authorized branded build. The lesson header explicitly selects Dana Regular
in that build, at 16 logical pixels, with shared mixed-script fallback. Public
review selects a mixed-script DejaVu Sans fallback and checks Persian, Latin,
numeric and punctuation coverage before rendering. This avoids missing-glyph
boxes and does not constitute brand parity. Player glyphs use the shared Lucide geometry,
with filled play/pause and vector ten-second skip labels.

Quality/ABR, subtitle tracks, chapter markers and thumbnail images remain
capability-gated; never simulate these in the shipped player. Visual acceptance
of rendered Flutter screenshots is still required. Prior exact CI
47912230433 and native build 47912230211 passed at 20b864c, including the
headless AES-128/rotating-key seek probe on Linux. No change to encryption,
authorization, SDK contract or deployment in this visual iteration.

## P05 hardening candidate

The initial UI and engine candidate was merged in PR #13 at 528d45f,
with Client CI 48011412581, native build 48011412629 attempt 2 and
post-merge Main CI 48016121665 successful. The owner deferred final font
and visual polish. Linux headless encrypted playback and seek passed;
native compilation is not installed playback proof.

The next candidate closes the relay on upstream or manifest failure and
signals the route controller before waiting on native socket shutdown.
It rejects altered immutable manifests and reused segment IVs, bounds
manifest memory, and times out native commands. Controls fade without
changing the video rectangle and remain visible during buffering.
The playback source now exposes a chunk stream. The relay enforces object
limits during collection, uses one total read deadline and cancels outstanding
subscriptions on close. The real authorized adapter must preserve backpressure
and abort its underlying request on cancellation. No plaintext file cache.
Manual quality uses only admitted master renditions, with real bandwidth and
optional resolution labels. Reopening the same relay restores position, rate,
volume and play/pause state; native CI must prove both fixture resolutions.
The automatic mode starts at the lowest validated rendition and uses recent
authorized segment transfer samples, playback rate, buffer headroom and
asymmetric cooldowns (8 seconds down, 20 seconds up). It switches via the
same verified reopen/restore path, not seamless segment-level ABR. Manual
quality disables adaptation; switching is suppressed while paused, near the
end, or without fresh samples. Policy and native segment measurement tests
are required. Real-device throttled-network acceptance is still open.

## Development handoff gates

PR #14 builds on the verified main baseline. At 93653fb, Client CI
48021772984 passed static analysis, 98 Flutter tests, the separate visual
review and native Linux probe; only Dart formatting failed. Later commits
must pass the complete affected checks before merge. Native build planning
skips compilation for Dart-only changes; prior five-target builds do not
prove installation or playback for this candidate.

The development handoff requires safe startup, manual and automatic quality
policy, expiry/revocation, bounded media reads, idle controls, and successful
affected CI including native encrypted playback. Final owner font and visual
polish was explicitly deferred. Do not mark live acceptance complete.

The following depend on external capabilities and remain explicit gates:
approved learner grant/key SDK and live protected HLS interoperability;
native screen/fullscreen, remote focus and installed playback across targets
(P11); release licensing, screen/recording policy and brand packaging (P12).
Subtitles, chapters and authorized thumbnail metadata remain unavailable until
the corresponding approved media contracts exist. No fake controls or data.
The automatic quality implementation reopens a validated rendition and may
briefly interrupt playback; seamless segment-level ABR and throttled-device
acceptance remain open. P06 may build on the protected player port without
enabling production playback or weakening the entitlement boundary.

## Remaining work / acceptance

1. Reconcile secure transport with approved native projection; verify no
   cross-origin credential leakage, redirects, path traversal, replay, range
   bypass, stale responses, excessive memory or unsafe local access.
2. Real synthetic encrypted VOD fixture with rotating keys/IVs, seek across
   periods, quality selection and measured ABR, renewal, deny/expiry, no
   plaintext persistence, actual native engine tests per supported target.
   Verify libmpv/FFmpeg distribution terms and Linux dependencies before release.
3. Full immersive adaptive page and controller, fullscreen/focus, moving
   watermark, gestures, keyboard/remote navigation, volume, buffering,
   errors, capability-gated options. No fabricated subtitles or chapter data.
   Use shared Lucide geometry; temporary player control icons require parity.
4. Integration with authorized library route and generated SDK; actual
   protected learner playback, owner visual acceptance and installed evidence.
   No API activation, backend mutation, server deployment or DRM purchase.

The local relay is a candidate, not an accepted security mechanism. If native
engine behavior prevents bounded secure playback, retain a common UX and
review platform-specific transport; do not weaken the backend contract.

## P05 architecture reconciliation — 2026-12-09

Owner-approved Academy ADR-0005 (finalized 2026-12-08) is authoritative: one MediaKit video/audio engine, one scoped relay; private ingest/one-time FFmpeg output, authorized Edge delivery of encrypted HLS, control-plane-only Go, distinct key/Edge authority, period keys and unique IVs. Do not copy private wire contracts into this public client. The historical producer allows VOD segment durations up to 12 seconds; relay rejects invalid durations, repeated control tags and non-zero media sequence, without inventing production URLs. Keep the existing per-request authorization (including keys and manifests). No key cache or credential-bearing diagnostics. Shared relay payload admission is bounded at 64 MiB plus existing 8 MiB parsed manifest cap, four request slots and per-object limits. The budget tracks collected payload, not measured process RSS; copies, native decoder buffers and upstream adapter allocations are additional. Reserve until response close, cancel stalled reads/writes; no bytes released before full object validation. Overload is fail-closed, not transparent retry. This is a conservative safety guard, not a measured low-memory-device performance budget. No streaming-before-validation, no weakening of authorization. Coalesce master preparation; reset ABR evidence after quality change, reject impossible frame/rate/rendition inputs, retain the verified reopen/restore path with monotonic switch deadline. Engine stream errors and spoofing watermark controls block the session. Tests exercise invalid VOD durations, coalescing, repeated authorization, replayed bandwidth samples, cancellation/revocation and native error handling. Existing encrypted audio/video/offline capability probes must remain green.

Still required for acceptance: approved generated native adapter with actual authenticated length/integrity metadata, exact immutable generation binding and distinct Edge/key credentials; producer-generated interoperability fixture (current native fixture is synthetic); actual Edge provider and zero bulk bytes through Go including errors; 10/100/1000-viewer load, cache and cost evidence; installed Android/iOS/macOS/Windows/Linux and real Android TV, measured RAM/CPU/battery/startup/rebuffer/switch latency, capture mitigation. Seamless ABR remains unproven; no second player or direct URL fallback. Offline signing/device authority belongs to P06, PDFium PoC to P07, final device/production evidence P11/P12. No dependency, backend, schema, server, DNS or Staging mutation in this candidate.

## Native capture and focus-independent lifecycle candidate

Windows requires exact WDA_EXCLUDEFROMCAPTURE readback on build 19041+
without monitor-mask or disable fallback. Android sets FLAG_SECURE before
Flutter attaches. A single native entry gate fails closed on Windows and
Android; foreground checks are separate from ordinary focus changes.
Inactive or hidden alone does not end a learner session; actual paused or
detached states and route disposal preserve terminal cleanup. Independent
revocation, expiry and authorization remain authoritative. Capture resistance
and real-device behavior are not universally guaranteed; physical acceptance
and Apple/Linux capture policy remain open. No server/API changes.

## Playback-rate-aware adaptive headroom

The existing conservative reopen/restore policy uses wall-clock buffer headroom at faster playback speeds. At 2x, 24 seconds of buffered media supplies 12 seconds of real playback; both the bandwidth budget and cooldown/headroom criteria must remain conservative. Added regression tests for up/down decisions at 2x. Keep native encrypted switching proof and installed throttled-network acceptance separate; this is not seamless ABR.

### Quality evidence across playback discontinuities

Explicit seek, resume, replay, playback-rate change and manual/automatic
quality transitions reset bandwidth evidence and the existing cooldown.
In-flight reads from an earlier measurement epoch cannot seed a fresh
estimate; repeated objects remain excluded. Upshifts also require sufficient
remaining real-time playback and clamp buffer end to known duration. Keep the
single scoped relay, admitted rendition reopen/restore and native buffer
configuration; no seamless ABR or measured rebuffer reduction is claimed.


Deep performance candidate: retain complete encrypted segment validation
and the existing admission/payload limits, but keep segment bytes in bounded
64 KiB owned slabs without final whole-segment coalescing. Keep manifest/key
validation and fresh authority reads. Initiate socket/authority cleanup
independently; suppress only identical presentation states after validity
and watermark checks. No change to ABR or protected delivery contract.
Measure actual process memory, transport latency and native frame pacing.
