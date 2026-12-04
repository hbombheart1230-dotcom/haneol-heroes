#!/usr/bin/env python3
"""촬영 프레임 묶음(f_000.png …)을 mp4·gif로 만들고 원본 프레임은 아티팩트 밖으로 옮긴다. capture.yml이 부른다.

  python encode_frames.py <촬영 폴더> --raw-dir <원본 옮길 폴더> [--keep] [--slow 1.0]

- 묶음 = f_<숫자 3자리 이상>.png가 8장 넘게 있는 폴더 (frames_to_gif.py와 같은 약속). 다른 이름의 그림은 건드리지 않는다.
- 간격은 그 폴더 times.txt("ms 표시")가 장수와 맞으면 그대로, 아니면 초당 30장. --slow 배만큼 느리게.
- <촬영 폴더>/<폴더 이름>.mp4, 같은 이름 gif가 없으면 폭 360 gif도.
- --keep이 아니면 frames_to_gif.py가 원본 크기로 만든 같은 이름 gif(폭 360)와 띠 png(높이 320)도 줄인다. 만들기에 실패하면 원본을 그대로 둔다 (종료코드 1).
"""
import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile

from PIL import Image, ImageSequence

Image.MAX_IMAGE_PIXELS = None  # 우리가 CI에서 만든 긴 띠 (폭 수만 px)
STRIP_H = 320
FRAME = re.compile(r"f_(\d{3,})\.png")
MIN_FRAMES = 8
GIF_W = 360


def sequences(root):
    """(폴더, 번호 순 파일 이름) 목록."""
    out = []
    for d, _, files in os.walk(root):
        frames = sorted((f for f in files if FRAME.fullmatch(f)), key=lambda f: int(FRAME.fullmatch(f).group(1)))
        if len(frames) >= MIN_FRAMES:
            out.append((d, frames))
    return sorted(out)


def durations(folder, n, slow):
    """장마다 보여 줄 초."""
    p = os.path.join(folder, "times.txt")
    if os.path.exists(p):
        rows = [x for x in open(p, encoding="utf-8").read().splitlines() if x.strip()]
        if len(rows) == n:
            t = [int(x.split()[0]) for x in rows]
            return [max((b - a) * slow, 1) / 1000.0 for a, b in zip(t, t[1:] + [t[-1] + 33])]
    return [slow / 30.0] * n


def mp4(folder, frames, durs, out):
    with tempfile.NamedTemporaryFile("w", suffix=".txt", delete=False, encoding="utf-8") as f:
        for name, d in zip(frames, durs):
            f.write("file '%s'\nduration %.4f\n" % (os.path.abspath(os.path.join(folder, name)).replace("\\", "/"), d))
        f.write("file '%s'\n" % os.path.abspath(os.path.join(folder, frames[-1])).replace("\\", "/"))
    try:
        subprocess.run([os.environ.get("FFMPEG", "ffmpeg"), "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", f.name,
                        "-vf", "scale=trunc(iw/2)*2:trunc(ih/2)*2,format=yuv420p", "-fps_mode", "vfr",
                        "-c:v", "libx264", "-crf", "20", "-movflags", "+faststart", out], check=True)
    finally:
        os.remove(f.name)


def gif(folder, frames, durs, out):
    images = []
    for name in frames:
        im = Image.open(os.path.join(folder, name)).convert("RGB")
        if im.width > GIF_W:
            im = im.resize((GIF_W, round(im.height * GIF_W / im.width)), Image.LANCZOS)
        images.append(im)
    images[0].save(out, save_all=True, append_images=images[1:], duration=[max(int(d * 1000), 20) for d in durs], loop=0)


def shrink_gif(path):
    with Image.open(path) as src:
        if src.width <= GIF_W:
            return
        size = (GIF_W, round(src.height * GIF_W / src.width))
        images, durs = [], []
        for f in ImageSequence.Iterator(src):
            durs.append(f.info.get("duration", 33))
            images.append(f.convert("RGB").resize(size, Image.LANCZOS))
    images[0].save(path, save_all=True, append_images=images[1:], duration=durs, loop=0)


def shrink_strip(path):
    if not os.path.exists(path):
        return
    with Image.open(path) as src:
        if src.height <= STRIP_H:
            return
        small = src.convert("RGB").resize((round(src.width * STRIP_H / src.height), STRIP_H), Image.LANCZOS)
    small.save(path, optimize=True)


def encode(root, raw_dir, keep, slow):
    done, failed = [], []
    for folder, frames in sequences(root):
        rel = os.path.relpath(folder, root)
        name = "frames" if rel == "." else rel.replace(os.sep, "_")
        base = os.path.join(root, name)
        try:
            durs = durations(folder, len(frames), slow)
            mp4(folder, frames, durs, base + ".mp4")
            if not os.path.exists(base + ".gif"):
                gif(folder, frames, durs, base + ".gif")
        except (OSError, ValueError, subprocess.CalledProcessError) as e:
            failed.append("%s: %s" % (name, e))
            continue
        done.append("%s: 프레임 %d장 -> %s.mp4 · %s.gif" % (rel, len(frames), name, name))
        if not keep:
            shrink_gif(base + ".gif")
            shrink_strip(base + ".png")
            dest = os.path.join(raw_dir, name)
            os.makedirs(dest, exist_ok=True)
            for f in frames:
                shutil.move(os.path.join(folder, f), os.path.join(dest, f))
    return done, failed


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    ap = argparse.ArgumentParser()
    ap.add_argument("root")
    ap.add_argument("--raw-dir", required=True)
    ap.add_argument("--keep", action="store_true")
    ap.add_argument("--slow", type=float, default=1.0)
    a = ap.parse_args()
    done, failed = encode(a.root, a.raw_dir, a.keep, a.slow)
    print("\n".join(done or ["프레임 묶음 없음"]))
    print("\n".join("실패 " + x for x in failed))
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
