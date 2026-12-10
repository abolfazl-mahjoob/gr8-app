"""Guard the review-only Windows exclusion contract."""
from pathlib import Path
import unittest


class WindowsCaptureContractTest(unittest.TestCase):
    def test_handler_only_enables_exclusion(self):
        handler = Path("windows/runner/content_protection_handler.cpp").read_text()
        self.assertNotIn("WDA_MONITOR", handler)
        self.assertNotIn("SetWindowDisplayAffinity(hwnd, WDA_NONE)", handler)
        self.assertEqual(handler.count("SetWindowDisplayAffinity("), 1)
        self.assertIn("affinity == WDA_EXCLUDEFROMCAPTURE", handler)
        self.assertIn("minimum.dwBuildNumber = 19041", handler)
        self.assertIn('result->Error("capture_unavailable"', handler)

    def test_runner_registers_handler_and_defers_until_show(self):
        runner = Path("windows/runner/flutter_window.cpp").read_text()
        handler = Path("windows/runner/content_protection_handler.cpp").read_text()
        cmake = Path("windows/runner/CMakeLists.txt").read_text()
        self.assertIn('"content_protection_handler.cpp"', cmake)
        self.assertNotIn("SetWindowDisplayAffinity", runner)
        self.assertNotIn("WM_ACTIVATEAPP", runner)
        self.assertNotIn("RedrawWindow", runner)
        self.assertLess(runner.index("this->Show()"), runner.index("OnWindowShown()"))
        self.assertIn("if (!window_shown_)", handler)
        self.assertIn('call.method_name() != "enable"', handler)


if __name__ == "__main__":
    unittest.main()
