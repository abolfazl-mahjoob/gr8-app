#!/usr/bin/env python3
"""Regenerate native artwork from the two owner-approved PNGs (Pillow required)."""
import argparse
import hashlib
import json
from pathlib import Path

from PIL import Image


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def generate(root):
    source = root / "assets/brand-source"
    symbol = Image.open(source / "app-icon.png").convert("RGBA")
    logo = Image.open(source / "logo.png").convert("RGBA")
    if symbol.size != (1024, 1024) or logo.size != (1260, 1008):
        raise ValueError("Unexpected source artwork size; review new artwork before regenerating")
    # The original mark remains unchanged. An opaque white backing makes the
    # navy symbol legible on dark launchers and meets iOS's no-alpha rule.
    plate = Image.new("RGBA", symbol.size, "white")
    plate.alpha_composite(symbol)
    plate = plate.convert("RGB")
    outputs = {}

    def png(path, image, size):
        target = root / path
        target.parent.mkdir(parents=True, exist_ok=True)
        image.resize(size, Image.Resampling.LANCZOS).save(target, optimize=True)
        outputs[path] = {"sha256": digest(target), "size": list(size)}

    for density, size in {"mdpi": 48, "hdpi": 72, "xhdpi": 96,
                          "xxhdpi": 144, "xxxhdpi": 192}.items():
        png(f"android/app/src/main/res/mipmap-{density}/ic_launcher.png", plate, (size, size))
    foreground = Image.new("RGBA", (1024, 1024))
    inset = symbol.resize((768, 768), Image.Resampling.LANCZOS)
    foreground.alpha_composite(inset, (128, 128))
    png("android/app/src/main/res/drawable-xxxhdpi/ic_launcher_foreground.png", foreground, (432, 432))

    for platform, prefix in (("ios", "Icon-App-"), ("macos", "app_icon_")):
        directory = f"{platform}/Runner/Assets.xcassets/AppIcon.appiconset"
        catalog = json.loads((root / directory / "Contents.json").read_text())
        sizes = {}
        for entry in catalog["images"]:
            name = entry["filename"]
            size = round(float(entry["size"].split("x")[0]) * int(entry["scale"][:-1]))
            if name in sizes and sizes[name] != size:
                raise ValueError(f"Conflicting size for {name}")
            sizes[name] = size
        for name, size in sorted(sizes.items()):
            png(f"{directory}/{name}", plate, (size, size))

    for scale, suffix in ((1, ""), (2, "@2x"), (3, "@3x")):
        png(f"ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage{suffix}.png", logo, (160 * scale, 128 * scale))

    path = "windows/runner/resources/app_icon.ico"
    target = root / path
    target.parent.mkdir(parents=True, exist_ok=True)
    sizes = [16, 24, 32, 48, 64, 128, 256]
    plate.convert("RGBA").save(target, sizes=[(n, n) for n in sizes])
    outputs[path] = {"sha256": digest(target), "sizes": sizes}
    png("linux/runner/resources/app_icon.png", plate, (256, 256))
    manifest = {
        "sources": {f"assets/brand-source/{name}": digest(source / name)
                    for name in ("app-icon.png", "logo.png")},
        "generated": dict(sorted(outputs.items())),
    }
    (source / "native-icons.json").write_text(json.dumps(manifest, indent=2) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    generate(parser.parse_args().root.resolve())
