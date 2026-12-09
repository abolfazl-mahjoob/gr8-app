"""Prepare the approved typefaces for native offline review builds."""
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

SOURCE = Path("assets/brand-source/fonts")
TARGET = Path("assets/brand")
FONTS = (
    ("Dana-Regular", "Dana-Regular", "Dana", 400),
    ("Dana-DemiBold", "Dana-DemiBold", "Dana", 600),
    ("Dana-Bold", "Dana-Bold", "Dana", 700),
    ("Pinar-Bold", "Pinar-Bold", "Pinar", 700),
    ("Nunito-Variable-Latin", "Nunito-Regular", "Nunito", 400),
)


def main():
    TARGET.mkdir(parents=True, exist_ok=True)
    families = {}
    for source, output, family, weight in FONTS:
        font = TTFont(SOURCE / f"{source}.woff2", recalcTimestamp=False)
        if "fvar" in font:
            axes = {axis.axisTag: axis.defaultValue for axis in font["fvar"].axes}
            if "wght" in axes:
                axes["wght"] = weight
            font = instantiateVariableFont(font, axes, inplace=True)
        font.flavor = None
        path = TARGET / f"{output}.ttf"
        font.save(path)
        font.close()
        with TTFont(path) as check:
            if check.flavor is not None or not check.getBestCmap():
                raise ValueError(f"Invalid native font: {output}")
        if path.read_bytes()[:4] != b"\x00\x01\x00\x00":
            raise ValueError(f"Expected TrueType font: {output}")
        families.setdefault(family, []).append((path, weight))

    lines = ["  fonts:"]
    for family, entries in families.items():
        lines.extend([f"    - family: {family}", "      fonts:"])
        for path, weight in entries:
            lines.extend([f"        - asset: {path.as_posix()}", f"          weight: {weight}"])
    Path("build/demo-fonts.yaml").write_text("\n".join(lines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
