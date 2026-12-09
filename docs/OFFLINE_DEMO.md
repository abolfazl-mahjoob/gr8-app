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

Offline review builds bundle the approved Dana (400/600/700), Pinar (700)
and Nunito (400) typefaces. The WOFF2 source assets are converted to native
TrueType once in the plan job and transported with local media. All five
native builds enable GR8_BRAND_ASSETS; no font download is needed at runtime.

## Windows capture review

Video routes acquire native top-level window capture exclusion before playback
and release it after playback teardown. Foreground activation requests a redraw;
no screenshot overlay is applied. On Windows 10 2004+ and Windows 11, verify
with Print Screen and Snipping Tool that the window is omitted from capture,
that cancellation restores normal interaction without restarting the app,
and that leaving the video permits ordinary screenshots again. Also verify
minimize/restore and the existing explicit retry after a genuine session block.
Older Windows versions may show a blank window in captures; this is not DRM.
Native interactive device acceptance remains required.

### Windows fail-closed entry policy

Before mounting the learner app, the Windows security gate verifies native
capture protection and resets it to WDA_NONE. The native handler first tries
WDA_EXCLUDEFROMCAPTURE, then WDA_MONITOR, checking actual display affinity.
If neither works, or reset cannot be verified, only the security gate and
retry action are shown. Runtime route-acquisition or release failures also
return to the gate. A pending reset is retried when the app regains foreground
activation, but never while a protected route holds a lease. Focus activation
requests native and Flutter redraw without disabling active protection.
Genuine hidden/paused playback still follows the existing fail-closed policy;
retry opens a fresh authorized session. This is not a guarantee against every
capture tool, and older Windows versions are not certified runnable by this
policy. Interactive device validation is still required.
