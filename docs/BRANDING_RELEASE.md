# Owner artwork and development installer

The approved source artwork lives at `assets/brand-source/logo.png` and
`assets/brand-source/app-icon.png`. Both files are the original submitted
PNGs. All Flutter builds bundle them. `Gr8BrandMark` uses the full logo or
symbol with its intrinsic aspect ratio; dark surfaces apply a white alpha-mask
tint, not new artwork. The status/identity loading screens also use the mark.

The checked-in Android legacy/adaptive, Apple app icon, iOS launch image,
Windows ICO and Linux window icon resources derive from these same inputs.
The installed launcher icons use a white backing for navy-symbol contrast
and opaque Apple app icon requirements. Regenerate after an approved source
update with Pillow 12.3.0 and `python tools/generate_native_icons.py`.
`native-icons.json` records source/output SHA-256 and sizes; standard Python
CI verifies them and the Apple catalogs without requiring Pillow. Linux
uses a bundle-relative GTK window icon; a distro-specific desktop package
and installed launcher registration remain outside this change.

Private typefaces retain the existing `tools/prepare_brand_build.py` isolated
staging path and `GR8_BRAND_ASSETS=true` opt-in. The existing manifest remains
compatible, but old private logo/icon inputs are not used in runtime assets.
Do not place typeface binaries in the public repository or artifacts.

## Windows

The existing Native build workflow compiles the x64 Flutter release and
packages the entire payload and Visual C++ app-local runtime using the
runner's Inno Setup 6. The installer is per-user, uses a stable AppId, adds
a Start menu shortcut and optional desktop shortcut, supports uninstall,
and uses the native application ICO for the setup, app and shortcuts.
The Windows job installs into a disposable directory, compares installed
payload hashes, verifies the shortcut, starts the actual installed EXE,
then uninstalls and verifies removal before uploading `dist/GR8 Installer.exe`.
GitHub Actions transports the single EXE in an artifact ZIP; extract and
send the EXE, not the transport ZIP. No signing key is used by public CI.

These are development packages. Authenticated learning still requires the
approved API/feature adapters and real server authorization. The default
unconfigured build intentionally fails closed. Authenticode signing,
SmartScreen reputation, installed physical-device checks, actual API/media
acceptance, and final visual/typographic acceptance remain release gates.
No backend deployment or schema migration is performed here.

The installed executable and both shortcut names are GR8 Academy, while the
internal Flutter/CMake build target stays gr8_app for tooling compatibility.
The installer remaps the executable, verifies its exact installed payload
hash, removes only old GR8 executable/shortcut names, and preserves AppId
and the existing per-user install location. Physical upgrade acceptance
remains separate from the clean-runner smoke test.
