"""Generate short, synthetic encrypted HLS VOD for native capability tests.

No production data, private endpoints or keys. Short periods accelerate the test.
"""
from pathlib import Path
import hashlib
import re
import subprocess
import sys


def run(*args, **kwargs):
    return subprocess.run(args, check=True, **kwargs)


def main(root, audio=False, duration=12, with_audio=False):
    root.mkdir(parents=True, exist_ok=True)
    (root / "keys").mkdir(exist_ok=True)
    master = ["#EXTM3U", "#EXT-X-VERSION:3"]
    variants = [(0, 0, 128000)] if audio else [(320, 180, 400000), (480, 270, 800000)]
    for variant, (width, height, bitrate) in enumerate(variants):
        folder = root / f"v{variant}"
        folder.mkdir(exist_ok=True)
        if audio:
            run(
                "ffmpeg", "-nostdin", "-loglevel", "error", "-y",
                "-f", "lavfi", "-i", "sine=frequency=440:sample_rate=48000",
                "-t", str(duration), "-vn", "-c:a", "aac", "-b:a", "128k",
                "-f", "hls", "-hls_time", "2", "-hls_playlist_type", "vod",
                "-hls_segment_filename", str(folder / "seg-%06d.ts"),
                str(folder / "index.m3u8"),
            )
        else:
            run(
                "ffmpeg", "-nostdin", "-loglevel", "error", "-y",
                "-f", "lavfi", "-i", f"testsrc2=size={width}x{height}:rate=24",
                *(["-f", "lavfi", "-i", "sine=frequency=440:sample_rate=48000"] if with_audio else []),
                "-t", str(duration),
                *(["-c:a", "aac", "-b:a", "64k", "-af", "volume=0.08"] if with_audio else ["-an"]),
                "-c:v", "libx264", "-threads", "1",
                "-pix_fmt", "yuv420p", "-preset", "ultrafast", "-b:v", str(bitrate),
                "-g", "48", "-sc_threshold", "0", "-f", "hls", "-hls_time", "2",
                "-hls_playlist_type", "vod", "-hls_flags", "independent_segments",
                "-hls_segment_filename", str(folder / "seg-%06d.ts"),
                str(folder / "index.m3u8"),
            )
        lines = (folder / "index.m3u8").read_text().splitlines()
        output = []
        segments = 0
        for index, line in enumerate(lines):
            if line.startswith("#EXTINF:"):
                name = lines[index + 1]
                if not re.fullmatch(r"seg-[0-9]{6}\.ts", name):
                    raise ValueError("unexpected fixture name")
                period = segments // 2
                key = hashlib.sha256(f"synthetic-gr8-period-{period}".encode()).digest()[:16]
                iv = hashlib.sha256(f"synthetic-iv-{variant}-{segments}".encode()).digest()[:16]
                key_name = f"key-{period:06d}"
                (root / "keys" / key_name).write_bytes(key)
                segment = folder / name
                encrypted = run(
                    "openssl", "enc", "-aes-128-cbc", "-K", key.hex(), "-iv", iv.hex(),
                    input=segment.read_bytes(), stdout=subprocess.PIPE,
                ).stdout
                segment.write_bytes(encrypted)
                output.append(
                    f'#EXT-X-KEY:METHOD=AES-128,URI="../keys/{key_name}",IV=0x{iv.hex()}'
                )
                segments += 1
            output.append(line)
        if segments < 6:
            raise ValueError("too few fixture segments")
        (folder / "index.m3u8").write_text("\n".join(output) + "\n")
        master.extend([
            f"#EXT-X-STREAM-INF:BANDWIDTH={bitrate}" + ("" if audio else f",RESOLUTION={width}x{height}"),
            f"v{variant}/index.m3u8",
        ])
    (root / "master.m3u8").write_text("\n".join(master) + "\n")
    print("Synthetic two-rendition encrypted HLS fixture created")


if __name__ == "__main__":
    main(Path(sys.argv[1]).resolve(), audio="--audio" in sys.argv[2:])
