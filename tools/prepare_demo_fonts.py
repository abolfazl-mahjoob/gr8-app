"""Prepare the approved typefaces for native offline review builds."""
from pathlib import Path
import shutil

from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

SOURCE = Path("assets/brand-source/fonts")
TARGET = Path("assets/brand")
FONTS = (
    ("Dana-Regular.ttf", "Dana-Regular", "Dana", 400),
    ("Dana-Medium.ttf", "Dana-Medium", "Dana", 500),
    ("Dana-DemiBold.ttf", "Dana-DemiBold", "Dana", 600),
    ("Dana-Bold.ttf", "Dana-Bold", "Dana", 700),
    ("Pinar-Bold.ttf", "Pinar-Bold", "Pinar", 700),
    ("Nunito-Variable-Latin.woff2", "Nunito-Regular", "Nunito", 400),
    ("Nunito-Variable-Latin.woff2", "Nunito-SemiBold", "Nunito", 600),
    ("Nunito-Variable-Latin.woff2", "Nunito-Bold", "Nunito", 700),
)
PERSIAN = "ابتپچژگکی۰۱۲۳۴۵۶۷۸۹"
LATIN = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"


def main():
    TARGET.mkdir(parents=True, exist_ok=True)
    families = {}
    for source, output, family, weight in FONTS:
        path = TARGET / f"{output}.ttf"
        if source.endswith(".ttf"):
            shutil.copyfile(SOURCE / source, path)
        else:
            font = TTFont(SOURCE / source, recalcTimestamp=False)
            if "fvar" in font:
                axes = {axis.axisTag: axis.defaultValue for axis in font["fvar"].axes}
                if "wght" in axes:
                    axes["wght"] = weight
                font = instantiateVariableFont(font, axes, inplace=True)
            font.flavor = None
            font.save(path)
            font.close()
        with TTFont(path) as check:
            cmap = check.getBestCmap()
            required = LATIN if family == "Nunito" else PERSIAN
            if check.flavor is not None or not cmap or any(
                ord(char) not in cmap for char in required
            ):
                raise ValueError(f"Missing required native glyphs: {output}")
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
