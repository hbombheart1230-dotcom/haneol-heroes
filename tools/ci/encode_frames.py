#!/usr/bin/env python3
"""촬영 프레임 묶음(f_000.png …)을 mp4·gif로 만들고 원본 프레임은 아티팩트 밖으로 옮긴다. capture.yml이 부른다.

  python encode_frames.py <촬영 폴더> --raw-dir <원본 옮길 폴더> [--keep] [--slow 1.0]

- 묶음 = times.txt와 f_<숫자 3자리 이상>.png 8장 이상이 함께 있는 폴더 (frames_to_gif.py와 같은 약속).
  times.txt가 없는 f_ 그림은 정지 그림 모음이라 건드리지 않는다. 다른 이름의 그림은 건드리지 않는다.
- 간격은 그 폴더 times.txt("ms 표시")가 장수와 맞으면 그대로, 아니면 초당 30장. --slow 배만큼 느리게.
- <촬영 폴더>/<폴더 이름>.mp4, 같은 이름 gif가 없으면 폭 360 gif도.
- --keep이 아니면 frames_to_gif.py가 원본 크기로 만든 같은 이름 gif(폭 360)와 띠 png(높이 320)도 줄인다. 만들기에 실패하면 원본을 그대로 둔다 (종료코드 1).
  python encode_frames.py <받은 폴더> --prune-for-check
- 그림 검사 앞: 인코딩한 묶음의 낱장(raw로 같이 올린 것)과 띠 png를 지워 gif만 보게 한다 (검사용 사본에서만).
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
        if len(frames) >= MIN_FRAMES and "times.txt" in files:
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
            # 그림 입력은 말 안 하면 25fps라 (concat) 60장/초 묶음이 25장으로 솎였다 (12-22) → 시간 눈금을 1000으로
            f.write("file '%s'\noption framerate 1000\nduration %.4f\n" % (os.path.abspath(os.path.join(folder, name)).replace("\\", "/"), d))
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


def real_fps(path, want):
    """mp4에 실제로 든 장 수·초당 장 수 (찍은 장 수와 다르면 알림 — 25fps로 솎인 것을 60fps로 알던 일, 12-22)."""
    try:
        out = subprocess.run([os.environ.get("FFPROBE", "ffprobe"), "-v", "error", "-select_streams", "v:0", "-count_packets",
                              "-show_entries", "stream=nb_read_packets:format=duration", "-of", "default=nw=1:nk=1", path],
                             check=True, capture_output=True, text=True).stdout.split()
        n, secs = int(out[0]), float(out[1])
    except Exception as e:
        return " · 실제 fps 못 잼 (%s)" % e
    return " · 실제 %d장 %.2f초 = %.1ffps%s" % (n, secs, n / max(secs, 0.001), "" if n >= want else " ⚠ 장이 %d개 빠짐" % (want - n))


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


def named(root):
    """(이름, 폴더, 프레임). a/b와 a_b처럼 이름이 겹치면 뒤에 번호."""
    used, out = set(), []
    for folder, frames in sequences(root):
        rel = os.path.relpath(folder, root)
        name = stem = "frames" if rel == "." else rel.replace(os.sep, "_")
        k = 2
        while name in used:
            name, k = "%s_%d" % (stem, k), k + 1
        used.add(name)
        out.append((name, folder, frames))
    return out


def prune_for_check(root):
    for name, folder, frames in named(root):
        if os.path.exists(os.path.join(root, name + ".mp4")):
            for f in frames:
                os.remove(os.path.join(folder, f))
    for f in os.listdir(root):
        strip = os.path.join(root, f[:-4] + ".png")
        if f.endswith(".mp4") and os.path.exists(strip):
            os.remove(strip)


def encode(root, raw_dir, keep, slow):
    done, failed = [], []
    for name, folder, frames in named(root):
        rel = os.path.relpath(folder, root)
        base = os.path.join(root, name)
        try:
            durs = durations(folder, len(frames), slow)
            mp4(folder, frames, durs, base + ".mp4")
            if not os.path.exists(base + ".gif"):
                gif(folder, frames, durs, base + ".gif")
            if not keep:
                shrink_gif(base + ".gif")
                shrink_strip(base + ".png")
        except Exception as e:  # 하나가 깨져도 나머지는 만들고, 깨진 것은 원본이 남는다
            failed.append("%s: %s" % (name, e))
            continue
        done.append("%s: 프레임 %d장 -> %s.mp4 · %s.gif%s" % (rel, len(frames), name, name, real_fps(base + ".mp4", len(frames))))
        if not keep:
            dest = os.path.join(raw_dir, name)
            os.makedirs(dest, exist_ok=True)
            for f in frames:
                shutil.move(os.path.join(folder, f), os.path.join(dest, f))
    return done, failed


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    ap = argparse.ArgumentParser()
    ap.add_argument("root")
    ap.add_argument("--raw-dir")
    ap.add_argument("--prune-for-check", action="store_true")
    ap.add_argument("--keep", action="store_true")
    ap.add_argument("--slow", type=float, default=1.0)
    a = ap.parse_args()
    if a.prune_for_check:
        prune_for_check(a.root)
        return
    if not a.raw_dir:
        ap.error("--raw-dir가 필요하다")
    done, failed = encode(a.root, a.raw_dir, a.keep, a.slow)
    print("\n".join(done or ["프레임 묶음 없음"]))
    print("\n".join("실패 " + x for x in failed))
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
