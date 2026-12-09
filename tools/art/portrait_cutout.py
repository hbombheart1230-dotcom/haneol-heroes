"""우두머리 소개 누끼 원화: portrait_render.gd가 찍은 투명 바탕 상반신 → 허리 아래가 먹물처럼 스며 사라지는 누끼 PNG.

  python tools/art/portrait_cutout.py <원본 폴더> <작업 맵 json> <출력 폴더>

작업 맵 json = {"<적 id>": "<굽기 작업 이름>"} (원본 폴더의 <작업 이름>.png → 출력 폴더의 <적 id>.png).
사용자 12-09 "누끼따고 넓게 쓰자 화면을": 한지 틀 없이 인물만 화면 폭 가득 (BossIntroCard). 바탕·테두리 없음,
아래쪽은 잡음으로 흔든 먹 번짐 경계로 투명해진다 (반듯한 선 없음). 결정적 (같은 입력 = 같은 그림).
"""
import json
import os
import sys

import numpy as np
from PIL import Image

# 아래로 사라지기 시작하는 높이 (그림 높이 비율)와 다 사라지는 높이.
FADE_TOP = 0.70
FADE_BOTTOM = 0.98


def noise(h, w, rng, scale, octaves=3):
    """부드러운 잡음 0~1."""
    out = np.zeros((h, w))
    amp, total = 1.0, 0.0
    for o in range(octaves):
        s = max(2, int(scale / (2 ** o)))
        small = Image.fromarray((rng.random((max(2, h // s), max(2, w // s))) * 255).astype(np.uint8))
        out += amp * np.asarray(small.resize((w, h), Image.BICUBIC), float) / 255.0
        total += amp
        amp *= 0.5
    return out / total


def cutout(src, seed: int = 7) -> Image.Image:
    """src = 경로 또는 RGBA 그림."""
    rng = np.random.default_rng(seed)
    im = (src if isinstance(src, Image.Image) else Image.open(src)).convert("RGBA")
    w, h = im.size
    a = np.asarray(im, float)
    yy = np.mgrid[0:h, 0:w][0].astype(float)
    wob = (noise(h, w, rng, 28) - 0.5) * h * 0.12 + (noise(h, w, rng, 6, 2) - 0.5) * h * 0.03
    fade = np.clip((h * FADE_BOTTOM - (yy + wob)) / (h * (FADE_BOTTOM - FADE_TOP)), 0.0, 1.0) ** 1.4
    a[..., 3] *= fade
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


def main(argv):
    if len(argv) != 3:
        sys.exit(__doc__)
    src_dir, map_path, out_dir = argv
    with open(map_path, encoding="utf-8") as f:
        jobs = json.load(f)
    os.makedirs(out_dir, exist_ok=True)
    for enemy_id, job in sorted(jobs.items()):
        cutout(os.path.join(src_dir, job + ".png")).save(os.path.join(out_dir, enemy_id + ".png"), optimize=True)
        print(enemy_id, "<-", job)


if __name__ == "__main__":
    main(sys.argv[1:])
