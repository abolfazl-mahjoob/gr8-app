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
