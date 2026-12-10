# P07 — Learning workspace, protected document reader and audio

Owner approved the course workspace direction: persistent right-hand syllabus
on expanded screens, content in the primary panel, mobile syllabus with
immersive content and a bottom-sheet course navigator. Reuse shared design
tokens and the existing authorization and player boundaries.

The current protected document delivery supplies rasterized pages, not an
authorized original PDF. Do not bypass that boundary. The reader renders
authorized integrity-checked PNG pages in memory and overlays a reviewed
normalized text layer where available. A native PDFium/pdfrx adapter is a
separate future capability for explicitly authorized original PDFs; no raw
PDF endpoint or parallel private wire contract is invented here.

Selection, annotations and notes use immutable page coordinates and exact
lesson/revision scoping. The approved SDK must supply word geometry and
reading order (or an empty layer on image-only pages), bookmarks and durable
account-scoped notes/position operations. No clipboard/export action, raw
file download, persistent plaintext page cache or fake live entitlement.
Native PDF text extraction, OCR, cross-device sync and offline document
licenses require an approved contract and real acceptance.

## Workspace and audio

The existing course and lesson routes select the workspace when a reviewed
media/document adapter is injected. Otherwise P04 metadata navigation remains
available. No new public feature route or entitlement fallback. One selected
lesson owns one reader or player; changing it disposes the old session.
Audio uses P05 HLS relay, authorization, playback state and MediaKit with no
video controller. Capability-specific adapters must explicitly authorize kind.

## Source tests and acceptance

The development candidate includes synthetic raster rendering, normalized word
geometry, five-color marks, underline, ink, notes/bookmarks, bounded full-text
search, editable notes, on-demand integrity-checked page thumbnails, position restore, denied/mismatched/tampered/invalidated sessions and
responsive workspace review. A Linux headless probe generates and decodes
actual encrypted AAC HLS with rotated keys and seeks. Tests are not device
or real-service acceptance. CI must pass before any handoff. The current backend
has no published authorized word layer, annotation SDK or offline document
license. Text reflow, native original-PDF support, scanned-document OCR,
two-page spread, installed accessibility and full visual acceptance are
not asserted. The original source remains private.

## Development handoff (2026-12-08)

PR #16 merged as `97000dfe26a81713bc637402fc269bffd8dae268`,
matching candidate merge tree `9a9d9419c4830320c42c5f947348abec893a7957`.
Client CI [48044585738](https://github.com/abolfazl-mahjoob/gr8-app/actions/runs/48044585738)
passed 115 software tests, static analysis, SDK/native contract checks and the
responsive reader review. All three native encrypted HLS probes passed in the
separate capability step (online video, offline video and audio). All five
native development targets passed [48044585757](https://github.com/abolfazl-mahjoob/gr8-app/actions/runs/48044585757).
The reader screenshot artifact is available from the Client CI run. It is not
a substitute for owner visual approval or installed device acceptance.

Main verification [48049314068](https://github.com/abolfazl-mahjoob/gr8-app/actions/runs/48049314068)
was queued at handoff. No backend/server change or production feature activation.
P07 development handoff does not assert completion of live text extraction,
annotation sync, offline documents, two-page spread or reflow. Carry the
published SDK and real acceptance gates forward; do not activate unreviewed
content adapters.

## P07 PDFium migration candidate — 2026-12-09

Academy ADR-0005 finalized 2026-12-08 supersedes the raster-only target. Preserve ReaderPage/ReaderBloc, note/mark model, route, theme and authorization. Add native page geometry without fake PNG digest/length, exact account/device/lesson/asset/generation/revision binding, and a NativePageRenderer capability on the authorized document. The existing raster adapter is a controlled historical baseline only; native source failure must block, never switch to it. Native pages use bounded in-memory render and rerender on zoom without resetting normalized mark geometry. Full-page prototype is capped at width 4096 and 20M pixels, not a promise of unlimited sharpness; tile rendering and device budgets require PoC evidence. A native session must not reuse raster annotations without explicit validated geometry/anchor migration. Audio remains the same MediaKit/HlsRelay from P05.

The BoundedPdfReader port consumes only owned, authenticated/decrypted blocks from the future approved PDF SDK adapter. It checks exact immutable scope, bounds, expiry, cancellation and fails closed before returning a successful read; clears Dart-owned temporary buffers best-effort, not guaranteed native zeroization. No plaintext file, generic URL, persistent cache, key issuer or private wire schema. Candidate limits (128 MiB document, 256 KiB block, 4 MiB callback, 20-second callback budget) are conservative PoC limits, not accepted production budgets. Backend contract must authenticate ciphertext, length and block index/AAD; no HLS key reuse. See the dedicated PDFium proof workflow and its pinned candidate package versions before production dependency promotion.

### Isolated native proof and promotion gate

The existing Flutter lock requires 3.44 / Dart 3.12. Candidate pdfrx 2.4.8 and pdfrx_engine 0.4.7 are pinned for the isolated proof (pdfrx 2.5.0 requires Flutter 3.47; 2.6.0+ raises Dart too). No change to the app lock or dependency set before the proof. The workflow copies the exact candidate into a scratch tree, resolves the pinned packages, enforces the resulting lock, analyzes the actual adapter, runs real PDFium over a test-only AES-GCM authenticated block source and uploads the proposed lock/adapter. The staged files are not a second production reader and are moved into the existing feature only on reviewed promotion. The synthetic vector/graphics-only PDF and Pango Persian/Latin fixture cover seekable reads, render/sharpen, mark geometry, mixed-script extraction, invalidation and tamper; no OCR or proof on real installed devices. AES-GCM framing belongs to the test fixture only, not a newly invented server protocol. The proof must pass before choosing dependency/native builds; review license and redistribution, actual byte-source memory/latency, large/rotated/cropped/scanned PDF and installed security. Backend encrypted document delivery, actual signed metadata and durable marks in P13 remain external gates. This is not a completed migration or accepted production feature.

## Native engine promotion candidate — 2026-12-10

Promote the pinned pdfrx 2.4.8 / pdfrx_engine 0.4.7 dependency set from the successful isolated proof into the existing reader feature. The dependency manifest and lock match that proof artifact byte-for-byte; the adapter candidate is now compiled from the normal source tree. The dedicated workflow stages only the synthetic encrypted test fixture, never a second renderer or a different dependency resolution. Retain the current approved route, normalized mark model and exact authorization binding. No production SDK injection or original URL fallback. The PDFium package notices and native redistribution obligations require review before product release.

The native candidate supports a bounded facing-page render sharing the existing preview queue. The secondary page never modifies the saved reading position; switching active pages must use the existing reader operation. Real device, large/rotated/cropped/scanned document, live authority, durable marks and measured resource gates remain open. No source proof is represented as installed-device acceptance.

The optional two-page view follows right-to-left reading order in expanded viewports; both pages display the authorized watermark and stored marks. Tap the facing page to activate it for selection, writing and zoom. Smaller viewports retain single-page mode. The facing page is bounded, read-only until activated, and released when its view is disposed.

### Native outline follow-up (candidate)

Read PDFium's internal outline from the same authorized native document before
publishing immutable metadata. Only bounded local destinations within the
admitted page range are exposed through the existing chapter navigation;
nested entries retain traversal order, not an interactive outline tree.
Do not launch PDF actions or external URLs. An outline-free document retains
the existing page navigation. The encrypted fixture includes a nested chapter
and an external URI action that must not become a chapter. The limits bound
the app's projection, not the native parser's allocation. Native proof passed on the merged promotion; installed device acceptance
remains pending. No new contract or native dependency change in this follow-up.

### Temporary Apple runner deferral — PR #41 only (owner decision, 2026-12-10)

The previous promotion candidate built all five native targets; its subsequent
format-only correction passed source CI and native PDFium proof, plus Windows,
Android and Linux. Both macOS-15 jobs waited without a runner and were cancelled.
For this PR only, the owner defers macOS and iOS simulator compilation so
source development can continue. The PR planner explicitly reports the omitted
Apple jobs; no pass is claimed for them on the new outline commit. All remaining
source, encrypted PDFium and affected Windows/Android/Linux checks must pass on
the exact candidate before merge. The exception is scoped to PR #41 and its
head branch, never applies to future PRs or manual builds, and must not be used
for Apple distribution or final device acceptance. Re-run both Apple targets
on the accepted Main commit when runners are available. No production API or
server activation.

### Viewport detail rendering candidate (2026-12-10)

The existing native page surface now retains its ordinary base render and
requests a single bounded visible-region detail bitmap after a zoom/pan
interaction. PDFium renders directly into that sub-region using the same
admitted document, not a crop of a full-resolution raster. The virtual page
is capped at 16384 pixels per axis and each detail bitmap at 2048 per axis
(16 MiB RGBA payload maximum, not a process RAM limit). Existing normalized
marks and visible watermark remain above both images. Discard stale detail
on interaction or page change, dispose owned handles on replacement/exit and
reject render results after invalidation. No shared image cache, disk cache,
new engine, or server change. The prior full-page sharpen API is retained for
historical source tests; the interactive native surface uses the region path.
The native encrypted fixture compares region pixels against the corresponding
full-page pixels. This is a bounded viewport render, not a complete tiled
LRU/prefetch system or measured device performance claim. Actual device
latency, memory, crop/rotation and interaction acceptance remain open.

### Persian search and selection follow-up

Search-only normalization folds Arabic/Persian yeh and kaf, both digit sets,
common Arabic combining marks, joiners and whitespace. The original PDFium
word text, indices, geometry and persisted marks remain authoritative. Match
substrings once per original word range; the existing 100-hit, 12-word,
page-size and time bounds remain. Exact taps still require a word hit; drag
extension tolerates only a small same-line gap. Starting a new selection
resets both endpoints. These are bounded source improvements, not a claim
of full Unicode shaping, arbitrary mixed-script reading order, OCR or
installed-device acceptance.


### Source audit follow-up

PR #42 native build 48592743388 passed all five targets, including macOS and
iOS simulator; the older PR #41 exception is historical, not a release
waiver. PR #43 source/native proof passed. Search cancellation and expired
sessions must discard prior partial text, including on asynchronous read
errors. Only active searches may return bounded partial results on timeout.
Actual SDK, installed-device and performance evidence remain open.


Deep performance candidate: lazy-build the mark-list rows and avoid repainting
unchanged mark/selection/ink inputs. Preserve original mark geometry, native
render resolution, encrypted block authority and existing no-cache policy.
Large-file parser memory, authority latency and installed frame pacing remain
measurement gates; no production reader fallback or new plaintext cache.
