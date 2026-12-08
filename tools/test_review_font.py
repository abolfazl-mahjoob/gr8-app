import unittest

from resolve_review_font import missing_glyphs


class ReviewFontTest(unittest.TestCase):
    def test_requires_both_scripts_and_separators(self):
        sample = "GR8 / مبانی"
        self.assertIn("G", missing_glyphs("600-6ff", sample))
        self.assertIn("/", missing_glyphs("600-6ff", sample))
        self.assertIn("ی", missing_glyphs("20-7e", sample))
        self.assertEqual(missing_glyphs("20-7e 600-6ff", sample), [])

    def test_single_codepoint_is_accepted(self):
        self.assertEqual(missing_glyphs("2f", "/"), [])
