# OFFLINE DEMO — review-only, never merge

This disposable branch is based on the verified Main tree 01b3940d8df97fa582509988d13d2944e955924d.
Production lib/main.dart does not import the alternate test/demo_main.dart.
Native demo builds use only synthetic local data and an in-memory demo
identity, theme preferences, learning journal and reward store. No API origin,
real credentials, production licenses, or external media are used. The build
generates 180-second synthetic HLS video (two resolutions and an audio tone)
and audio-only assets. The existing scoped HLS relay and MediaKit decoder
remain unchanged. This is a playback/control sample, not a real course.
The reader uses the existing generated two-page review fixture, not a new
PDF engine. Live is a synthetic room without a network conference. Real
payment, offline-license acquisition, unsupported notes/tickets routes and
signed iPhone packages are not implemented by this demo. All changes to
demo data are in memory. Restart to reset. Demo Windows install uses its
own AppId and directory; it cannot upgrade the normal installation.
Android debug APK retains the development package identifier.
The iOS build is simulator-only; macOS/Linux are development bundles.
Do not merge this branch or treat the review fixtures as production adapters.


## Typography and Windows capture review

The owner reported partial font application and persistent gray rendering after
capture in the first accepted build. This candidate keeps verified native
capture affinity active for the whole window lifetime, including navigation
away from the player, with no WDA_NONE transitions while the window exists.
The top-level HWND uses only WDA_EXCLUDEFROMCAPTURE, with exact affinity
readback. The owner accepted disappearance/reappearance but rejected gray
masking. Explicit monitor-only fallback is removed; Windows 10 version 2004
(build 19041) or newer is required to avoid the older OS implicit fallback.
An unsupported OS or failed exclusion keeps the learner gate closed.
The separate native content-protection handler follows the companion app's
method-channel enable structure and applies exclusion only after the first
window show. The runner has no capture-specific activation or redraw messages.
A failed runtime recheck closes the learner gate. No hooks, capture overlays,
or monitor-mask fallback are introduced.
Genuine hidden/paused playback still follows the existing fail-closed policy.
This is a hypothesis-driven change, not a verified fix for the owner's
graphics issue. Capture exclusion is not commercial DRM.

Persian fonts use the original native Dana/Pinar TTFs from the companion app;
Dana includes 400/500/600/700. The academy Latin Nunito asset supplies
400/600/700 instances. The build checks representative Persian characters,
Persian digits, and Latin letters in each intended family. Both Material text
themes explicitly apply the common family and fallbacks. All five native
builds enable GR8_BRAND_ASSETS; no font download is needed at runtime.

Interactive acceptance: on a supported Windows 10/11 device, test the
dashboard and video with Print Screen, Win+Shift+S, Escape, repeated capture
and recording, minimize/restore, and returning from the player. The window
should not appear in supported captures and must remain usable on the local
monitor. Any gray rendering on the local display is still a defect. Verify all text surfaces in
light/dark mode. Device acceptance remains pending.

### Minimum viewport and home typography

The home hero and section actions inherit the shared label typography rather
than replacing it with unbranded TextStyle instances. Windows native resize
tracking enforces a minimum 320 x 480 logical-pixel client area, accounting
for per-monitor DPI and non-client chrome. The discovery review exercises
320 x 480 in addition to the existing large-text 320 x 640 test. Other
platforms retain responsive layout; no artificial larger canvas is imposed
on narrow displays. Native resizing still requires interactive acceptance.

### Third Windows interactive candidate

The owner still observed gray rendering after the previous exclusion-only
build. This candidate removes the custom focus/refresh recovery path and
moves protection out of FlutterWindow into the companion app's separate
handler structure. The first visible frame is the security gate, never
learner content; native enable waits for the window to be shown. All checks
use one enable method. The OS build and exact exclusion readback remain
mandatory, unlike the companion app's unconditional success response.
No native disable action is exposed: the whole-window protection policy
remains active until destruction. This isolates changes to capture plumbing;
root cause and interactive acceptance are not yet established.

### Diagnostic candidate after owner photograph

The owner photograph shows the window chrome and OFFLINE DEMO ribbon still
visible over a uniform gray client area. Flutter's release ErrorWidget is a
plausible cause, not a confirmed exception. This candidate keeps the native
capture policy unchanged and installs demo-only Flutter/framework error,
widget-build and lifecycle diagnostics. The default gray error widget is
replaced with a minimal readable error surface. Local logs are bounded and
written to the OS temp directory as gr8-offline-demo-diagnostics.log; no
network transmission. The demo uses synthetic data. On Windows open the log
with Win+R and %TEMP%\\gr8-offline-demo-diagnostics.log after reproducing.
A new resume regression test exercises the actual app router and identity
validation. Neither an exception nor a GPU/compositor defect has yet been
reproduced on the owner's machine by the engineering environment.

### Windows lifecycle isolation candidate

The owner approved separating native capture exclusion from Flutter lifecycle.
The shared learner lifecycle policy now preserves existing Windows sessions
across temporary focus/visibility changes, including minimize, and still ends
them on detached or route disposal. Other platforms keep their previous
background policy. Independent grant expiry, renewal, revocation, source
errors, logout and failed native checks remain authoritative. Windows resume
validates identity without emitting an intermediate loading state or changing
the route on success; validation failure still locks or signs out the session.
The native exclusion-only handler and security gate are unchanged. The prior
demo diagnostic surface remains available, and its unused test import is
removed. This is a review candidate, not confirmation of the gray-screen fix.

### Android capture follow-up

The owner reported successful Android screenshot/recording and a visible demo
_TypeError surface. The Android activity previously had no secure window flag.
This candidate sets FLAG_SECURE before Flutter attaches, reasserts and checks
the native flag through the existing channel, and extends the single entry gate
to Android. No disable method or Flutter capture overlay is introduced. Native
flag readback is not proof of capture resistance on every Android device.
Windows exclusion-only behavior and Android background grant termination remain
unchanged. The owner reported the Windows gray symptom resolved; Android UI
error root cause is not yet known. Retrieve the actual debug APK diagnostic log
before attempting a UI fix:

```sh
adb shell run-as academy.gr8.gr8_app cat code_cache/gr8-offline-demo-diagnostics.log
```

Real phone screenshot, recording, ordinary use, and error reproduction remain
required before Android acceptance.

### Shared focus-independent lifecycle policy

The owner approved removing focus-dependent security and navigation on every
platform. Inactive/resumed alone initiates neither session nor native window
checks. A return from hidden/paused/detached rechecks existing authorities
without emitting loading or replacing a valid route; rejected checks remain
fail-closed. A single shared policy removes platform branches: hidden alone
never ends a learner grant; actual mobile paused and detached retain terminal
grant cleanup. Changing true background termination into reversible playback
pause is a separate resource-lifecycle change, not part of this focus fix.
Native Android and Windows capture mechanisms, media/reader invalidation,
expiry, renewal, logout and route disposal are unchanged. Existing immersive
focus mode and keyboard navigation remain UI-only. Android _TypeError root
cause still requires actual diagnostic stack evidence. Test coverage now
includes focus-only transitions, real foreground checks, failed validation,
and all Flutter target platform variants. No production merge or device
acceptance is asserted.

### Targeted lesson support review

Owner limited changes to the completion card, lesson note form and three-way
navigation (previous, existing course path, next) below the content. Keep the
current syllabus/sidebar, mobile syllabus entry, native player, reader, live
and assessment content designs. No horizontal lesson selector. The content
keeps a bounded viewport, reserving a 56 logical-pixel completion-card peek
on normal viewports taller than 400 pixels. The main column scrolls to the
support sections, hidden in immersive focus without replacing the content
owner or note form.
Offline review actions are synthetic in-memory only; no real completion/XP or
note write contract is published. Real completion remains server-owned and
note submission is disabled without an approved adapter. No new backend or
storage protocol, no migration, no production deployment. Existing access
checks apply to adjacent lessons and the existing course path route.

### Apple physical-device and disk-image outputs

The macOS-15 GitHub-hosted runner now builds an additional iPhoneOS ARM64
release app with no distribution code signing, packaged in a standard
Payload/Runner.app IPA for an authorized signing provider. It is not installable
on a normal iPhone before appropriate signing/provisioning and is not an
App Store/TestFlight export. The simulator archive remains separate.
macOS retains its existing debug review app and localhost relay entitlement,
adds a DMG, and retains the previous development archive. The review DMG is
not Developer ID signed/notarized for general distribution. Release-mode macOS
requires a separate relay entitlement and signing review before rollout.
No signing credentials are requested or stored on hosted PR runners.

### Archived visual protection experiment — 2026-12-10

Owner device testing reported the static optical carrier visible to the eye while the external camera recorded a clear image. Optical acceptance failed; do not activate or tune it in the active app. The temporary lab and both experimental layers are removed from the active demo source and build flags. Preserve the complete candidate at `archive/visual-protection-lab-20261210` and the independent source proof (including the forensic marker) at `archive/static-visual-protection-proof-20261210`. Neither is approved for Main. Forensic camera-domain recovery remains unverified, not rejected by this optical visibility test. Revisit only after owner prioritization and independent efficacy/comfort validation. Existing visible watermark, native capture exclusion, protected HLS and authorization are unchanged. The clean previously verified demo is release `demo-2026-12-10`; experimental release assets are historical, not approved for use. No new build, signing or production deployment is required by this archival decision.
