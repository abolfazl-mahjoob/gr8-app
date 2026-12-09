#!/usr/bin/env python3
"""Stage approved brand inputs in an isolated non-Git build checkout."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil

FILES = (
    "logo-blue.png",
    "logo-white.png",
    "icon-blue.png",
    "Dana-Regular.ttf",
    "Dana-DemiBold.ttf",
    "Dana-Bold.ttf",
    "Pinar-Bold.ttf",
    "Nunito-Regular.ttf",
)
MARKER = """  assets:
    - licenses/lucide.txt
    - assets/brand-source/logo.png
    - assets/brand-source/app-icon.png
"""
# Keep the legacy input manifest compatible, but the public owner-supplied
# artwork is now the only runtime logo/icon source.
DECLARATIONS = MARKER + """  fonts:
    - family: Dana
      fonts:
        - asset: assets/brand/Dana-Regular.ttf
          weight: 400
        - asset: assets/brand/Dana-DemiBold.ttf
          weight: 600
        - asset: assets/brand/Dana-Bold.ttf
          weight: 700
    - family: Pinar
      fonts:
        - asset: assets/brand/Pinar-Bold.ttf
          weight: 700
    - family: Nunito
      fonts:
        - asset: assets/brand/Nunito-Regular.ttf
          weight: 400
"""


def prepare(checkout: Path, source: Path) -> None:
    checkout = checkout.resolve(strict=True)
    source = source.resolve(strict=True)
    if checkout == source or checkout in source.parents or source in checkout.parents:
        raise ValueError("Brand source must be separate from the disposable checkout")
    if any((path / ".git").exists() for path in (checkout, *checkout.parents)):
        raise ValueError("Use a disposable source archive, not a Git working tree")
    pubspec = checkout / "pubspec.yaml"
    if not pubspec.is_file() or pubspec.is_symlink():
        raise ValueError("Missing native application pubspec")
    text = pubspec.read_text(encoding="utf-8")
    if not text.startswith("name: gr8_app\n") or text.count(MARKER) != 1:
        raise ValueError("Unexpected or already modified native pubspec")
    target = checkout / "assets" / "brand"
    if target.exists() or target.is_symlink() or target.parent.is_symlink():
        raise ValueError("Brand asset target must be empty and local")
    manifest = json.loads((source / "sha256.json").read_text(encoding="utf-8"))
    if not isinstance(manifest, dict) or set(manifest) != set(FILES):
        raise ValueError("Manifest must contain exactly the required filenames")
    payloads = {}
    for name in FILES:
        path = source / name
        if not path.is_file() or path.is_symlink():
            raise ValueError(f"Missing regular file: {name}")
        data = path.read_bytes()
        if hashlib.sha256(data).hexdigest() != manifest[name]:
            raise ValueError(f"Digest mismatch: {name}")
        if name.endswith(".png") and not data.startswith(b"\x89PNG\r\n\x1a\n"):
            raise ValueError(f"Invalid PNG signature: {name}")
        if name.endswith(".ttf") and not data.startswith(b"\x00\x01\x00\x00"):
            raise ValueError(f"Expected a native TrueType font: {name}")
        payloads[name] = data
    # Validation precedes writes. Never modify a source-controlled checkout.
    target.mkdir(parents=True)
    try:
        for name, data in payloads.items():
            (target / name).write_bytes(data)
        pubspec.write_text(text.replace(MARKER, DECLARATIONS), encoding="utf-8")
    except OSError:
        shutil.rmtree(target)
        pubspec.write_text(text, encoding="utf-8")
        raise


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--checkout", required=True, type=Path)
    parser.add_argument("--source", required=True, type=Path,
                        help="Approved local asset directory containing sha256.json")
    args = parser.parse_args()
    prepare(args.checkout, args.source)
    print("Brand inputs staged in disposable checkout; use GR8_BRAND_ASSETS=true")


if __name__ == "__main__":
    main()
