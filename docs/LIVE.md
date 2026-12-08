# P09 — Learner live classroom

Owner-approved direction (2026-12-08): learner only; no learner screen sharing,
recording, recording access, replay, download or presenter/teacher controls.
The main stage receives instructor presentation/video; desktop has an RTL
collapsible interaction panel, compact has stage and interaction tabs, focus
preserves the single room. Join muted and camera off; capability-gate learner
microphone, camera, hand, chat, audio-only, poll and personal notes.

The academy Main LiveKit infrastructure is currently a scaffold, not an
active room service. The public Flutter client has no approved room-grant SDK
or pinned LiveKit dependency. This candidate implements application ports,
course workspace integration and responsive presentation only. The optional
LiveClient is absent by default, so no room UI or media is fabricated in
production. The adapter owns native media permissions, authorized room/track
identity, receive-only instructor screen share, signaling, token expiry and
renewal, moderation, reconnect, secure note/poll operations and disposal.
It must never grant screen share or recording capabilities to the learner.

The device setup panel is capability-gated and supplied by the approved
adapter. The candidate does not fabricate a preview or a device list.
Actual device preview and output selection, native LiveKit transport and
dependency lock, native permissions and track rendering, device-specific accessibility/focus, real chat/poll/notes, SDK integration,
recording policy and installed acceptance remain required. Removing recording
controls does not prevent OS-level capture. Egress is exclusively server-side.
No server, Docker, deployment, database, private backend code or API activation
is changed by this candidate.

Test synthetic authorization, muted admission, stale events, command capability
checks, terminal invalidation, route disposal and responsive UI. Leaving clears
local access immediately without waiting on transport teardown; the adapter
must stop publishing/rendering at close entry and fence replacement sessions.
The normal release test awaits actual fixture closure; the widget review
separately exercises a stalled transport through the bounded cleanup deadline. The UI shows an advisory elapsed timer when the approved
source supplies a start time. The affected CI captures synthetic learner-room
screens in both desktop and compact layouts. Do not equate
synthetic tests with a real LiveKit session or final visual acceptance.

## Development handoff (2026-12-08)

PR #19 merged as `6177ed6823e94c5d0e2c86c1e55c7bf71fc41b31`, matching the tested merge tree. Client CI 48061234882 passed 131 software tests, static checks, native contract and responsive visual review (artifact 16168396470). Native build 48061234922 passed all five targets. Main CI 48067670903 was in progress at P10 start. Development only: the real transport, room SDK and installed acceptance remain open.
