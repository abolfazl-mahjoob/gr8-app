# Static visual protection proof

Two independent, opt-in Flutter overlays share only a static texture rendering
primitive. Neither is enabled on a production route. They do not change
MediaKit, the HLS relay, video encoding, network contracts or authorization.

- Optical Protection: a repeated fixed GR8 glyph encoded by changing the
  orientation of a balanced spatial carrier inside glyph cells. No identifier.
- Invisible Forensic Watermark: sparse balanced pixel pairs encode a synthetic
  opaque 128-bit marker with repetition. The source-domain round trip is
  testable; camera-domain recovery and attribution are not established.

The two textures can be used separately or together. Each caches its own
image, uses device scale, disables image filtering and ignores pointer input.
There is no timer, animation, frame analysis or dedicated shader. Steady-state
composition, physical pixel alignment, fractional scaling and actual visual
effects still require measurement. Equal light/dark coverage is not proof of
perceptual invisibility; the experimental alpha is not a validated limit.

## Acceptance

1. Verify formatting, analysis, unit and widget tests on the exact candidate.
2. Use a standalone opt-in test surface and synthetic media to compare
   baseline, optical alone, forensic alone and both. Preserve player controls
   and existing capture protection; coordinate integration with pending player
   changes. Do not silently enable either layer on a production route.
3. On Android, iOS, Windows, macOS, Linux and Android TV, test different
   display densities, fractional scaling, LCD/OLED, resize and full screen.
   Record external camera photos/videos across angles, distances, resolutions
   and lighting; include compression and no-overlay controls.
4. Measure glyph readability and false detection, marker recovery and false
   attribution, viewing comfort, text readability, color fidelity, frame drops,
   CPU/GPU, memory and battery. Compare both layers to individual baselines
   for interference. Establish thresholds before production enablement.
5. A production marker requires a reviewed server-authorized opaque token,
   mapping, retention policy, authenticated attribution workflow and independent
   decoder validation. Never treat a recovered raw bit pattern as proof of
   identity. Do not use phone numbers or account identifiers in this proof.
6. If camera recovery or acceptable viewing cannot be demonstrated, keep the
   corresponding layer disabled. Static patterns are removable, camera
   dependent, and not a substitute for authorization or hardware DRM.

No private contracts, live identifiers, new dependencies or infrastructure
changes are required for this source proof. Device acceptance remains open.
