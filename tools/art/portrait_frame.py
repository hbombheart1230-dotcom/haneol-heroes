"""우두머리 소개 원화 틀: portrait_render.gd가 찍은 투명 바탕 상반신 → 한지 바탕 + 찢긴 종이 가장자리 + 먹 테두리.

  python tools/art/portrait_frame.py <입력 png> <출력 png> [--seed N]

- 바탕: 따뜻한 한지색 + 닥 섬유 결 + 옅은 먹 번짐 (인물 뒤).
- 가장자리: 잡음으로 흔든 찢긴 종이 선, 그 안쪽에 마른 붓처럼 끊기는 먹 테두리.
- 인물: 허리 아래는 종이로 스며 사라진다 (상반신 컷).
빨강 없음, 기본 도형 그대로 보이는 곳 없음 (모든 선이 잡음으로 흔들림). 결정적 (같은 seed = 같은 그림).
"""
import sys

import numpy as np
from PIL import Image, ImageFilter

PAPER = np.array([236, 226, 204], float)
INK = np.array([22, 20, 24], float)


def noise(h, w, rng, scale, octaves=3):
    """부드러운 잡음 0~1 (작은 무작위 그림을 키워 겹침)."""
    out = np.zeros((h, w))
    amp, total = 1.0, 0.0
    for o in range(octaves):
        s = max(2, int(scale / (2 ** o)))
        small = Image.fromarray((rng.random((max(2, h // s), max(2, w // s))) * 255).astype(np.uint8))
        big = np.asarray(small.resize((w, h), Image.BICUBIC), float) / 255.0
        out += amp * big
        total += amp
        amp *= 0.5
    return out / total


def frame(src, seed=1):
    rng = np.random.default_rng(seed)
    fig = Image.open(src).convert("RGBA")
    w, h = fig.size
    yy, xx = np.mgrid[0:h, 0:w]
    # 찢긴 종이: 가장자리까지 거리 + 잡음 흔들림
    edge = np.minimum.reduce([xx, w - 1 - xx, yy, h - 1 - yy]).astype(float)
    wob = (noise(h, w, rng, 40) - 0.5) * 34 + (noise(h, w, rng, 8, 2) - 0.5) * 8
    d = edge + wob
    margin = w * 0.045
    paper_a = np.clip((d - margin) / 3.0, 0, 1)
    # 한지: 섬유 결(가로로 늘인 잡음) + 얼룩
    fib = np.asarray(Image.fromarray((rng.random((h, w // 6 + 1)) * 255).astype(np.uint8)).resize((w, h), Image.BILINEAR), float) / 255
    blot = noise(h, w, rng, 90)
    base = PAPER[None, None, :] * (0.93 + 0.07 * fib[..., None]) - (blot[..., None] - 0.5) * 18
    # 인물 뒤 옅은 먹 번짐 (가운데 위쪽)
    cx, cy = w * 0.5, h * 0.42
    r = np.sqrt(((xx - cx) / (w * 0.42)) ** 2 + ((yy - cy) / (h * 0.5)) ** 2)
    wash = np.clip(1.0 - r, 0, 1) ** 1.6 * (0.55 + 0.45 * noise(h, w, rng, 60)) * 0.22
    img = base * (1 - wash[..., None]) + INK[None, None, :] * wash[..., None]
    # 인물 (허리 아래는 스며 사라짐)
    f = np.asarray(fig, float)
    fade = np.clip((h * 0.97 - yy) / (h * 0.2), 0, 1) * (0.85 + 0.15 * noise(h, w, rng, 20))
    fa = f[..., 3:4] / 255.0 * np.clip(fade, 0, 1)[..., None]
    img = img * (1 - fa) + f[..., :3] * fa
    # 먹 테두리: 종이 가장자리 안쪽 띠, 마른 붓처럼 끊김
    band = np.exp(-((d - margin - w * 0.022) / (w * 0.012)) ** 2)
    dry = np.clip((noise(h, w, rng, 14, 2) - 0.25) * 2.2, 0, 1)
    ink_a = np.clip(band * (0.35 + 0.65 * dry) * 1.15, 0, 0.95)
    img = img * (1 - ink_a[..., None]) + INK[None, None, :] * ink_a[..., None]
    out = np.dstack([np.clip(img, 0, 255), paper_a * 255]).astype(np.uint8)
    return Image.fromarray(out, "RGBA").filter(ImageFilter.SMOOTH)


def main(argv):
    seed = 1
    args = [a for a in argv if not a.startswith("--seed=")]
    for a in argv:
        if a.startswith("--seed="):
            seed = int(a[7:])
    if len(args) != 2:
        sys.exit(__doc__)
    frame(args[0], seed).save(args[1], optimize=True)


if __name__ == "__main__":
    main(sys.argv[1:])
