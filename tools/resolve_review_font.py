#!/usr/bin/env python3
"""Resolve a mixed-script, test-only font and reject missing glyphs."""
import subprocess

REQUIRED = (
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"
    " /:.-·%٪۰۱۲۳۴۵۶۷۸۹"
    "ابتثجچحخدذرزژسشصضطظعغفقکگلمنوهیءآأؤئ"
)


def missing_glyphs(charset, required=REQUIRED):
    intervals = []
    for token in charset.split():
        limits = token.split("-")
        intervals.append((int(limits[0], 16), int(limits[-1], 16)))
    return [
        ch for ch in sorted(set(required))
        if not any(start <= ord(ch) <= end for start, end in intervals)
    ]


def main():
    pattern = "DejaVu Sans:style=Book:lang=fa"
    family = subprocess.check_output(
        ["fc-match", "-f", "%{family}", pattern], text=True,
    )
    if family.split(",")[0] != "DejaVu Sans":
        raise SystemExit(f"Expected DejaVu Sans review fallback, got {family}")
    path = subprocess.check_output(
        ["fc-match", "-f", "%{file}", pattern], text=True,
    )
    charset = subprocess.check_output(
        ["fc-query", "-f", "%{charset}", path], text=True,
    )
    missing = missing_glyphs(charset)
    if missing:
        raise SystemExit(
            "Review font is missing: " + ", ".join(
                f"U+{ord(ch):04X}" for ch in missing
            )
        )
    print(path)


if __name__ == "__main__":
    main()
