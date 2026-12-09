# Native playback capture hardening — candidate 2026-12-09

Owner request: prevent screenshots, screen recording/sharing and audio recording while protected video plays, on every supported native target. Existing HLS/AES, MediaKit, session watermark and background invalidation stay unchanged. No commercial DRM was previously selected; do not claim perfect capture prevention or close installed acceptance solely on CI.

One serialized window lease in the actual MediaKit video engine, including offline video; native admission before opening any media, release after native engine disposal. Failure to enable a supported native guard blocks playback. Overlapping engines cannot release the final guard early. iOS capture events latch, mask the window and signal the existing BLoC failure path; no automatic restart. Audio-only playback is separate; Android's manifest capture opt-out applies app-wide.

| Target | Candidate measure | Limit |
| --- | --- | --- |
| Android / Android TV | FLAG_SECURE on the activity window, Android 10+ allowAudioPlaybackCapture=false | Not a protected hardware decode path; OEM, privileged capture, modified OS and external microphones remain risks. TV launcher/device acceptance separate. |
| Windows 10 2004+ / 11 | SetWindowDisplayAffinity WDA_EXCLUDEFROMCAPTURE, read back exact policy | Supported screen capture APIs only; no universal Windows loopback or microphone block. Older or unsupported host denies native video admission. |
| iOS / iPadOS | Check capture state before open; observe screen/scene capture and screenshot notifications; cover and terminate current playback | Screenshot callback is after the event. Detection has latency, not preemptive recording denial, and cannot guarantee no audio/frame leak. |
| macOS | Existing watermark and lifecycle blocking only | Apple says NSWindow.sharingType.none is legacy and no longer used for capture exclusion. FairPlay is not part of this design. |
| Linux | Existing watermark and lifecycle blocking only | No portable compositor-wide exclusion API for X11 and Wayland; no recorder/process killing or permission escalation. |

Physical camera/microphone and compromised devices cannot be prevented by an application. Do not monitor or terminate unrelated recorders. No guaranteed audio-loopback block on desktop. For unsupported targets, existing playback remains available at development scope; production policy (restrict high-value content vs accept documented residual risk) must be approved before release. If stronger capture protection is required, review platform DRM and supported protected output constraints, not a second unreviewed player.

Acceptance: exact Flutter unit tests and affected native builds, then physical-device screenshot, screen recorder, mirroring, OBS/Windows Snipping, OS playback-audio capture, app-switching, concurrent/retry/revocation and paused-frame tests. Real microphone and external-device cases are explicitly residual risk. Verify actual MediaKit output paths; simulator build is not proof. Apple/Microsoft/Android references:
- https://developer.android.com/reference/android/view/WindowManager.LayoutParams#FLAG_SECURE
- https://developer.android.com/media/platform/av-capture
- https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setwindowdisplayaffinity
- https://developer.apple.com/documentation/uikit/uiscreen/iscaptured
- https://developer.apple.com/documentation/appkit/nswindow/sharingtype-swift.enum/none

No Academy, backend, schema, Docker, Staging, deployment or release change.
