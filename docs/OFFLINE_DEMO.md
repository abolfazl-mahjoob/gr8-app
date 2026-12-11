# Offline review — 2026-12-11 (never merge)

Main baseline: 1e9307e344df10efc04a9a41a02908c9519260a0, accepted Client CI 48743081873.
Separate local fixture entrypoint, no API or real accounts. Three-minute synthetic
HLS video/audio and two Persian/Latin PDF pages through the actual PDFium engine
with a local fixture AEAD authority, not a production protocol. In-memory marks,
progress, and preferences reset on restart. No optical/lab code. Existing native
capture gates remain in effect. Windows uses a distinct Demo installer identity.
Android debug APK retains the previous development package identifier.
Windows/Linux release-mode development builds; Android, macOS and iOS simulator
debug. No physical iOS IPA or signing. Build success is not device UX or profiling
acceptance. The prior review releases and archive branches remain unchanged.
The new prerelease requires all five native jobs and SHA256 checksums, and never
overwrites an existing tag. Do not merge this branch into Main.
