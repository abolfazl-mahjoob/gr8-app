# Deep performance and motion — source candidate, 2026-12-11

Baseline: `54cb6ecb4455f5329cb61cb589633eb051abd2a9`. Owner reported lag
and unsatisfactory route animation in a test build. The cause of observed
device lag has not yet been measured on that device. Treat the following as
source findings, not frame timing or battery evidence.

## Changes and rationale

1. Destination navigation replaces the page immediately while the shared
   workspace animates only its scroll viewport: six logical pixels mobile,
   eight desktop, 210/180 ms deceleration. No full-window fade or extra
   outgoing-page cache. Internal pushed mobile details retain native
   Cupertino gesture/parallax. Desktop detail motion uses a short almost
   opaque entrance. Media, identity, security and document-workspace
   boundaries remain immediate. Reduced motion is respected. Activity
   section changes use one animation, not both route and section animation.
2. Keep the animation controller and transition child stable across frames;
   avoid constructing nested stopped animations on every frame. Router
   redirect refresh follows admission-stage changes, not device UI updates;
   redirects and all authorization checks themselves remain unchanged.
3. Decode public brand assets near physical display width in bounded
   shared buckets, rather than retaining the original large bitmap for
   small headers. No changes to the original artwork or protected image cache.
4. HLS segment payloads remain completely collected and checked before
   sending, but use owned 64 KiB slabs to avoid concatenating a second
   full-size segment. Manifest/key paths remain contiguous and validated,
   existing 32 MiB/64 MiB limits and four-request admission stay intact;
   slab slack is at most four times 64 KiB. No unverified streaming, key
   caching, direct origin access or security bypass. Socket and authority
   shutdown start independently of subscription cleanup.
5. Suppress identical playback presentation snapshots after checking session
   validity and watermark, keeping resume reporting and ABR policy.
6. PDF mark list builds only the visible rows; the painter skips unchanged
   mark/selection/ink inputs. Keep the current authenticated byte source,
   no new plaintext cache, no lower quality or alternate reader.

## Measurement protocol

Use the existing synthetic fixtures and pinned Flutter SDK. On an authorized
device, use `flutter run --profile --dart-define=GR8_PROFILE_TIMINGS=true`
from the canonical app entrypoint. A separate demo entrypoint must explicitly
invoke the same probe when preparing a comparable profile build. Profile-only
logs report first raster time from Dart entry and bounded batches of 120
frames, p50/p95/p99 build/raster/total microseconds. The first raster may be
the security gate, not the first useful authenticated screen. There is no
release telemetry or log of route names, content, identifiers or credentials.
Use DevTools/native profiling separately for CPU, RSS, GPU, thermal and
memory retention; compare the exact same fixture, device, refresh rate and
input sequence with the pre-change baseline. Test 60/120 Hz where supported,
rapid destination navigation, back gesture, long catalogs and note lists,
20 open/close cycles, offline and online demo video, zoom/pan, foreground
invalidation and 10-minute playback. A budget is device-refresh dependent
(16.67 ms at 60 Hz, 8.33 ms at 120 Hz); do not claim measured improvement
from source-only evidence.

## Remaining work

Installed frame pacing/visual owner review, cold useful-screen timing,
native decoder/RSS/thermal/battery, actual large/rotated/scanned PDF and
seamless ABR remain unverified. PDF authority read/write latency, parser
memory and active render queue require real SDK/device evidence; no risky
plaintext caching or native threading change without it. Preserve
reopen/restore quality behavior pending seamless native proof. The user
deferred live SDK/backend and native distribution/signing; optical and
visual lab stay archived. No server, schema, new dependency or deployment
change. The source candidate requires affected CI and native proof before
merge; build planner determines actual native compilation scope.


Owner UX refinements are included in this same candidate to avoid parallel
header/shell changes: shared course/header chrome, contextual syllabus and
menu access, app icon in the rail, and shared native field decoration. See
DESIGN_SYSTEM.md. No optical experiment, SDK, signing or backend change.
