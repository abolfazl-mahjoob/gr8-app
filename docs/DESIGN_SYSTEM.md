# Native design foundation

The shared theme maps the brand palette and semantic type scale onto standard
Flutter Material controls. Reuse themed buttons, text fields and cards instead
of introducing feature-specific visual styles. Spacing and shape metrics are
shared with layout primitives; native touch controls retain a 48 logical-pixel
minimum target. Text scales with the operating system and layout must support
both text directions.

The initial development route is not a product screen. The default platform
font is a development fallback; approved, redistributable brand typefaces and
the reference-screen review are separate visual acceptance inputs. Do not copy
unlicensed fonts or artwork.

Widget regressions cover light/dark semantic styles, native control metrics,
narrow RTL layouts and increased text scale. They are not reference screenshot
parity or physical device acceptance.
