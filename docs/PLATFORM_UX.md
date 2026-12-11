# P11 platform UX and performance — source candidate

Scope: existing Flutter shell, library/search, live room, video and reader.
No Optical Protection, visual-protection lab or forensic experiment is
reactivated. Archive refs remain separate. Existing visible watermark,
capture gate, expiry, authorization, route ownership and SDK boundaries remain.

## Source changes

- Keep per-app light/dark ThemeData instances instead of recreating both
  palettes for each preference state change. Keep Flutter's existing ordinary
  image-cache memory-pressure handler; protected lifetimes are independent.
- Library and non-path search results use one bounded-width sliver viewport
  and lazy variable-height rows. Keep existing breakpoints, card content,
  filtering, pagination, authorization and route behavior. Path detail stays
  on its existing layout. Do not add nested shrink-wrapped scroll views.
- Keep the native player surface widget stable for the current admitted driver,
  drop it when the session blocks, and suppress identical native snapshots.
  The existing moving visible watermark has its own short-lived widget and
  timer; its animation obeys reduced motion while position changes remain.
- The live elapsed clock updates only its visible label, rather than
  rebuilding native tracks, chat and controls every second. Cancel the timer
  when the header is removed. Existing transport/lifecycle is unchanged.
- Improve visible navigation focus and facing-page keyboard activation using
  native Flutter controls. Reuse shared motion policy, no new animation library.

## Verification and release gates

Source: format/analyze, existing RTL/responsive/route/lifecycle/authorization
tests, lazy 500-card construction regression and native-frame identity tests,
clock-isolation regression using the existing live fixture, remote-select
activation, existing encrypted media and PDFium proof where affected. No native dependency,
SDK/schema, database or deployment changes. Respect affected build planner.

Installed measurements (not yet executed): profile mode, low-tier Android
and Windows hardware, representative iPhone/macOS/Linux plus real Android TV.
Record device, OS, commit, refresh rate, content and network; repeat cold launch
and navigation, 500-card scroll, 10-minute protected video and reader zoom,
live-room timer, 20 open/close cycles, suspend/resume and revocation. Collect
Flutter frame build/raster timing (p50/p95/p99 and frames over the actual
refresh budget), first useful frame/cold launch, process RSS/peak and retained
memory after repeated cycles, CPU/GPU, battery, playback rebuffer and switching
latency. Compare against the same prior commit and fixture under the same
conditions; no blanket FPS or RAM claim without measurement. Target no
regression in first useful frame or media continuity, no retained protected
session after close, p95 frame work within refresh budget on target devices,
and no navigation/access regression. Check 320/640/1024/1920 widths, RTL,
increased text scale, keyboard traversal, focus visibility, D-pad/select,
mouse/scroll, reduced motion and actual visual reference on installed devices.

Real SDK/backend, QR/device login contract, platform TV physical acceptance,
device profiling and final release gates remain open. No source result
substitutes for actual device evidence.


PR #44 merged at `8a309cb0fa0fc52e57657e5be5711c435752caf9`.
Client CI 48656582447, PDFium proof 48656582510 and Main CI 48658426246
passed; Native build 48656582394 planned no affected native targets.
Source handoff accepted; device and profiling gates above remain open.


Deep performance source candidate: see [Deep performance](DEEP_PERFORMANCE.md)
for motion, transport allocation, redundant presentation and bounded profile
measurements. Device profiling remains a separate acceptance gate.


Owner refinements: share header chrome between course and main shell; use the
app icon in the intermediate rail, remove redundant drawer access while the
sidebar is visible, retain all enabled routes, and show syllabus access only
when needed. Input/textarea presentation follows shared semantic form tokens.
See DESIGN_SYSTEM.md. Device and visual acceptance remain open.
