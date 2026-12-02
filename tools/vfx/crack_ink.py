"""갈라진 땅 그림을 진한 먹색으로, 틈 사이로만 금빛이 새게 바꾼다 (광개토 4단계, 사용자 결정 2026-12-02).

  python tools/vfx/crack_ink.py <원본 png> <출력 png>

- 밝은 곳(틈의 빛)만 금빛으로 남기고, 바위 조각은 먹색, 푸른 번개 기운은 먹선으로.
- 빨강 없음. 투명도는 원본 그대로 (모양이 같다).
- 결과는 ink_tone.py의 원본(assets/concept/vfx_src/...)으로 두고 ink_tone을 돌린다.
"""
import sys

import numpy as np
from PIL import Image

INK = np.array([0.08, 0.07, 0.07], dtype=np.float32)
ROCK = np.array([0.20, 0.17, 0.14], dtype=np.float32)  # 먹이 밴 흙빛 (아주 어둡게)
GOLD = np.array([1.0, 0.9, 0.55], dtype=np.float32)
GOLD_DEEP = np.array([0.98, 0.7, 0.22], dtype=np.float32)


def smooth(e0: float, e1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def recolor(img: Image.Image) -> Image.Image:
    a = np.asarray(img.convert("RGBA")).astype(np.float32) / 255.0
    rgb, al = a[..., :3], a[..., 3:]
    lum = (rgb * np.array([0.299, 0.587, 0.114], dtype=np.float32)).sum(-1, keepdims=True)
    blue = np.clip(rgb[..., 2:3] - rgb[..., :2].max(-1, keepdims=True), 0.0, 1.0)
    blueness = smooth(0.05, 0.25, blue)
    glow = smooth(0.55, 0.88, lum) * (1.0 - blueness)  # 틈의 빛만
    base = ROCK * (0.6 + 0.8 * lum)  # 바위 결은 밝기만 살짝 남긴다
    base = base * (1.0 - blueness) + INK * blueness  # 푸른 기운 = 먹선
    gold = GOLD_DEEP + (GOLD - GOLD_DEEP) * smooth(0.62, 0.92, lum)
    out = base * (1.0 - glow) + gold * glow
    return Image.fromarray((np.dstack([np.clip(out, 0, 1), al]) * 255 + 0.5).astype(np.uint8), "RGBA")


if __name__ == "__main__":
    recolor(Image.open(sys.argv[1])).save(sys.argv[2], optimize=True)
    print("ok", sys.argv[2])
