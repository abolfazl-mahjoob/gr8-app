#!/usr/bin/env bash
# Temporary draft preparation, not a release or a substitute for locked CI.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cd "$root"
# The generator already validates the pinned SDK and runs its HTTP probe.
bash tools/verify_sdk.sh "$work/packages/gr8_api_client"
cp pubspec.yaml pubspec.lock "$work/"
python3 - "$work" <<'PY'
from pathlib import Path
import sys
root = Path(sys.argv[1])
p = root / "pubspec.yaml"
s = p.read_text()
needle = "  go_router: 16.2.1\n"
assert s.count(needle) == 1
p.write_text(s.replace(needle, needle + """  dio: 5.11.1
  flutter_secure_storage: 10.3.2
  gr8_api_client:
    path: packages/gr8_api_client
"""))
PY
cd "$work"
flutter pub get
# No secrets, environment addresses, private files or user data in this
# output. Export only the reviewed public generated SDK and solver lock.
python3 - <<'PY'
from pathlib import Path
import json
root = Path(".")
paths = [root / "pubspec.yaml", root / "pubspec.lock"]
paths += sorted(p for p in (root / "packages/gr8_api_client/lib").rglob("*") if p.is_file())
paths += [root / "packages/gr8_api_client/pubspec.yaml"]
for p in paths:
    print("GR8_PREP_FILE " + json.dumps({"path": p.as_posix(), "content": p.read_text()}, ensure_ascii=True))
print("GR8_PREP_COMPLETE " + str(len(paths)))
PY
