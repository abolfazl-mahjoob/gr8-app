# Approved native brand build

Public source remains self-contained, with a deliberate text and system-font
fallback. Final brand parity requires locally approved native PNG and font
files. The application never fetches fonts or logos at runtime.

An authorized release operator must obtain the approved original logo PNGs
and native TTF editions of the brand families, verify the redistribution
rights for the intended installed application, and retain the licence and
provenance records privately. Browser WOFF2 assets are not assumed to be
licensed or supported for native packaging. Do not convert or publish them
without permission.

Prepare an isolated, disposable source tree (for example a Git archive
extracted outside every Git working tree). Supply an approved local directory
with the files listed by `tools/prepare_brand_build.py` and an independently
reviewed SHA-256 manifest. The tool refuses Git working trees and verifies
every input before staging. It writes the asset declarations only in the
disposable checkout. Build that tree with the existing pinned Flutter SDK:

```sh
python3 tools/prepare_brand_build.py --checkout /path/to/disposable-source \
  --source /path/to/approved-native-assets
cd /path/to/disposable-source
flutter pub get --enforce-lockfile
flutter run --dart-define=GR8_BRAND_ASSETS=true \
  --dart-define=GR8_API_ORIGIN=<approved-origin>
```

For release, use the same compile-time flag with the supported native build
command. Verify the approved artwork, actual text weights, glyph coverage,
light/dark and mobile/desktop screenshots, and installed application
behavior. Never push the disposable checkout, assets, private licence
documents or its private screenshots to the public repository. Public CI
does not consume this bundle. The procedure is not a licence grant or a
claim that branded native packaging has been accepted.
