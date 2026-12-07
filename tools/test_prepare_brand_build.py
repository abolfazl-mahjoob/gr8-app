import hashlib
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from prepare_brand_build import FILES, MARKER, prepare


class BrandBuildTest(unittest.TestCase):
    def setUp(self):
        self.temp = TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        root = Path(self.temp.name)
        self.checkout = root / "checkout"
        self.checkout.mkdir()
        self.source = root / "source"
        self.source.mkdir()
        self.pubspec = self.checkout / "pubspec.yaml"
        self.original = "name: gr8_app\nflutter:\n" + MARKER
        self.pubspec.write_text(self.original, encoding="utf-8")
        manifest = {}
        for name in FILES:
            # Synthetic headers exercise the staging boundary, not font decoding.
            data = b"\x89PNG\r\n\x1a\n" if name.endswith(".png") else b"\x00\x01\x00\x00"
            data += b"synthetic"
            (self.source / name).write_bytes(data)
            manifest[name] = hashlib.sha256(data).hexdigest()
        (self.source / "sha256.json").write_text(json.dumps(manifest), encoding="utf-8")

    def test_isolated_staging(self):
        prepare(self.checkout, self.source)
        self.assertIn("family: Dana", self.pubspec.read_text(encoding="utf-8"))
        self.assertEqual(set(FILES), {p.name for p in (self.checkout / "assets/brand").iterdir()})
        with self.assertRaises(ValueError):
            prepare(self.checkout, self.source)

    def test_digest_failure_leaves_checkout_unchanged(self):
        (self.source / FILES[0]).write_bytes(b"changed")
        with self.assertRaises(ValueError):
            prepare(self.checkout, self.source)
        self.assertEqual(self.original, self.pubspec.read_text(encoding="utf-8"))
        self.assertFalse((self.checkout / "assets").exists())

    def test_git_checkout_rejected(self):
        (self.checkout / ".git").mkdir()
        with self.assertRaises(ValueError):
            prepare(self.checkout, self.source)
        self.assertFalse((self.checkout / "assets").exists())


if __name__ == "__main__":
    unittest.main()
