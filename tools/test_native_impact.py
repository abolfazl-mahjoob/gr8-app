import unittest

from native_impact import TARGETS, affected


class NativeImpactTest(unittest.TestCase):
    def test_docs_and_feature_changes(self):
        self.assertEqual(affected(["README.md", "lib/features/home/page.dart"]), [])

    def test_native_changes(self):
        self.assertEqual(
            affected(["windows/runner/main.cpp", "ios/Runner/Info.plist"]),
            ["ios-simulator", "windows"],
        )

    def test_shared_inputs(self):
        for path in (
            "pubspec.lock",
            ".fvmrc",
            "lib/platform/player.dart",
            "lib/main.dart",
            "assets/icon.png",
            ".github/workflows/build.yml",
            "tools/native_impact.py",
            "unknown.file",
        ):
            with self.subTest(path=path):
                self.assertEqual(affected([path]), list(TARGETS))

    def test_deleted_native_file_is_still_affected(self):
        self.assertEqual(affected(["android/app/build.gradle.kts"]), ["android"])


if __name__ == "__main__":
    unittest.main()
