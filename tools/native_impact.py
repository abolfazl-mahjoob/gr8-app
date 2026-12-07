"""Plan native build targets from the tested merge tree."""
import argparse
import json
import subprocess

TARGETS = ("android", "ios-simulator", "windows", "macos", "linux")
NATIVE = {
    "android/": "android",
    "ios/": "ios-simulator",
    "windows/": "windows",
    "macos/": "macos",
    "linux/": "linux",
}
SOURCE_ONLY = ("lib/", "test/", "integration_test/", "docs/", "licenses/")
SHARED = ("lib/platform/", "lib/app/bootstrap/", "assets/", ".github/", "tools/")


def affected(paths):
    selected = set()
    for path in paths:
        if path.endswith(".md") or path.startswith("licenses/"):
            continue
        if path.startswith(SHARED) or path in {
            ".fvmrc", ".metadata", "pubspec.yaml", "pubspec.lock", "lib/main.dart",
        }:
            return list(TARGETS)
        for prefix, target in NATIVE.items():
            if path.startswith(prefix):
                selected.add(target)
                break
        else:
            if not path.startswith(SOURCE_ONLY) and path not in {
                "analysis_options.yaml", ".gitignore",
            }:
                return list(TARGETS)
    return [target for target in TARGETS if target in selected]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--base")
    parser.add_argument("--target", choices=(*TARGETS, "all"))
    args = parser.parse_args()
    if args.target:
        result = list(TARGETS) if args.target == "all" else [args.target]
    elif args.base:
        # HEAD is the candidate merge commit checked out by pull_request.
        diff = subprocess.check_output(
            ["git", "diff", "--name-only", "--no-renames", "-z", args.base, "HEAD"]
        )
        result = affected(diff.decode("utf-8").split("\0")[:-1])
    else:
        parser.error("base or target is required")
    print(json.dumps(result))


if __name__ == "__main__":
    main()
