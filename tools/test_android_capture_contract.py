"""Protect the native Android window contract in the review candidate."""
from pathlib import Path
import unittest


class AndroidCaptureContractTest(unittest.TestCase):
    def test_secure_before_flutter_and_no_disable(self):
        activity = Path(
            "android/app/src/main/kotlin/academy/gr8/gr8_app/MainActivity.kt"
        ).read_text()
        self.assertLess(
            activity.index("window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)"),
            activity.index("super.onCreate(savedInstanceState)"),
        )
        self.assertIn("window.attributes.flags and WindowManager.LayoutParams.FLAG_SECURE", activity)
        self.assertIn('call.method != "enable"', activity)
        self.assertIn('result.error("capture_unavailable"', activity)
        self.assertNotIn("clearFlags", activity)


if __name__ == "__main__":
    unittest.main()
