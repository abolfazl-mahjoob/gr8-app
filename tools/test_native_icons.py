"""Guard the checked-in native assets and source artwork without Pillow."""
import hashlib
import json
from pathlib import Path
import struct
import unittest

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = json.loads((ROOT / "assets/brand-source/native-icons.json").read_text())


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


class NativeIconTest(unittest.TestCase):
    def test_source_and_generated_hashes(self):
        for path, expected in MANIFEST["sources"].items():
            with self.subTest(path=path):
                self.assertEqual(digest(ROOT / path), expected)
        for path, metadata in MANIFEST["generated"].items():
            with self.subTest(path=path):
                self.assertEqual(digest(ROOT / path), metadata["sha256"])

    def test_png_dimensions_and_opaque_apple_icons(self):
        for path, metadata in MANIFEST["generated"].items():
            if "size" not in metadata:
                continue
            with self.subTest(path=path):
                data = (ROOT / path).read_bytes()
                self.assertEqual(data[:8], b"\x89PNG\r\n\x1a\n")
                self.assertEqual(list(struct.unpack(">II", data[16:24])), metadata["size"])
                if "AppIcon.appiconset/" in path:
                    self.assertEqual(data[25], 2, "Apple launcher PNG must be RGB")

    def test_apple_catalog_coverage(self):
        for platform in ("ios", "macos"):
            directory = f"{platform}/Runner/Assets.xcassets/AppIcon.appiconset"
            catalog = json.loads((ROOT / directory / "Contents.json").read_text())
            expected = {
                f"{directory}/{entry['filename']}": round(
                    float(entry["size"].split("x")[0]) * int(entry["scale"][:-1])
                )
                for entry in catalog["images"]
            }
            actual = {
                path: metadata["size"][0]
                for path, metadata in MANIFEST["generated"].items()
                if path.startswith(directory + "/")
            }
            self.assertEqual(actual, expected)

    def test_windows_ico_sizes(self):
        path = "windows/runner/resources/app_icon.ico"
        data = (ROOT / path).read_bytes()
        reserved, kind, count = struct.unpack_from("<HHH", data)
        self.assertEqual((reserved, kind), (0, 1))
        sizes = []
        for index in range(count):
            width, height, _, _, _, _, length, offset = struct.unpack_from(
                "<BBBBHHII", data, 6 + index * 16
            )
            self.assertEqual(width, height)
            sizes.append(width or 256)
            self.assertGreaterEqual(offset, 6 + count * 16)
            self.assertLessEqual(offset + length, len(data))
        self.assertEqual(sorted(sizes), [16, 24, 32, 48, 64, 128, 256])


if __name__ == "__main__":
    unittest.main()
