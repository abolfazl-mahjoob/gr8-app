"""Generate bundled local demo assets; only run in the disposable demo build."""
from pathlib import Path
from create_player_probe import main

root = Path("assets/demo")
main(root / "video", duration=180, with_audio=True)
main(root / "audio", audio=True, duration=180)
# Flutter directory declarations are non-recursive.
pubspec = Path("pubspec.yaml")
original = pubspec.read_text()
assert original.endswith("\n") and "    - assets/demo/" not in original
directories = [
    root / "video",
    root / "video/v0",
    root / "video/v1",
    root / "video/keys",
    root / "audio",
    root / "audio/v0",
    root / "audio/keys",
    root / "documents",
]
for directory in directories:
    assert directory.is_dir()
# In CI the prepared media and separate declarations are transported together.
Path("build/demo-assets.yaml").write_text(
    "".join(f"    - {directory.as_posix()}/\n" for directory in directories)
)
