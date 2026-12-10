# P08 — Learning and assessment

Reuse the P07 course workspace and P04 library authorization. The approved
client-facing SDK has not published the learning or assessment API. This
candidate defines application ports only, not a second wire protocol or
production endpoint.

- Progress, course completion, assessment grades and certificate eligibility,
  issuance and revocation are server-owned. The client never computes a
  completion decision, grade, reward or certificate from local playback.
- Timed playback reports resume intent only after actual interaction. A
  scoped journal persists the immutable event before transmission. Retry
  preserves its ID and expected revision; conflicting positions are not
  silently overwritten. The native journal implementation uses the existing OS secure-storage
  dependency, origin/account/device/course binding, serialized writes and
  verified read-back. The approved composition adapter must share one instance
  per binding, wire logout cleanup, and verify installed keychain durability.
  In-memory position sampling may be lost before the next flush.
- Assessment entry checks the version-scoped lesson. Questions contain no
  answer keys. The countdown is advisory and monotonic; the server decides
  deadline and attempt allocation. Ambiguous starts retry the same request
  ID. Ambiguous submits retry the exact frozen answers. No locally generated
  grades; essay results may remain pending instructor review.
- Certificate display uses server-issued metadata. No local issuance,
  fabricated verification link, or unrestricted certificate download.
- Protected assessment responses and unsent answers are transient. Route
  closure and invalidation clear them; a server-owned attempt may be reopened.
  Cross-restart preservation of unsubmitted answers and ambiguous start
  requests needs the approved secure draft contract.

New screens extend the approved P07 workspace design; final visual approval,
real service integration, actual journal composition/logout integration and installed
device acceptance remain open. No server, schema or staging changes.

## Lesson workspace support

The owner-approved workspace includes the completion card, previous/course
path/next navigation, and lesson note form below the content. The existing
sidebar and reader/player ownership are unchanged. Completion displays only
authorized server progress; completion submission and lesson-note editing
remain disabled until the approved mutation adapter exists. Do not copy the
local demo learning adapter into the shipped client. Note timestamps reflect
observed playback positions, not invented data.
