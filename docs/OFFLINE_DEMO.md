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
The top-level HWND uses WDA_EXCLUDEFROMCAPTURE with WDA_MONITOR fallback;
the gate checks actual display affinity before admitting learner content.
Foreground activation posts a redraw after message handling; deactivation
no longer forcibly focuses the Flutter child. A failed runtime recheck
closes the learner gate. No hooks or capture overlays are introduced.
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
should not appear in supported captures (blank on older compatible systems)
and must remain usable on the local monitor. Verify all text surfaces in
light/dark mode. Device acceptance remains pending.
