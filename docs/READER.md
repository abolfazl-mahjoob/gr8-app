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
