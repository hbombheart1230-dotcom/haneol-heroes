"""글 받침 먹 번짐 assets/vfx/ink_bleed.png (256x128, 흰 바탕, 절차로 구움 = 외부 이미지 없음).

  python tools/art/bake_ink_bleed.py
양 끝 96px은 둥글게 스며 사라지는 끝, 가운데 64px은 가로로 늘여 쓰는 몸 (scripts/ui/ink_plate.gd가 셋으로 나눠 그린다).
네모 판(ink_wash_rect)은 글 뒤에 깔면 상자로 읽혔다 (메인 12-28 "네모 판이 아니라 번짐").
"""
import os

import numpy as np
from PIL import Image, ImageFilter

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "assets/vfx/ink_bleed.png"))
W, H, CAP = 256, 128, 96
rng = np.random.default_rng(20261228)


def noise(kx: float, ky: float) -> np.ndarray:
    """-1~1 부드러운 얼룩."""
    a = Image.fromarray(rng.uniform(0, 255, (int(ky), int(kx))).astype(np.uint8))
    n = np.asarray(a.resize((W, H), Image.BICUBIC), dtype=float)
    n -= n.mean()
    return n / max(np.abs(n).max(), 1e-6)


yy, xx = np.mgrid[0:H, 0:W].astype(float)
half = H / 2
ry = np.abs(yy - (H - 1) / 2) / half
rx = np.maximum(np.maximum(CAP - xx, xx - (W - 1 - CAP)), 0) / CAP
r = (rx ** 2.3 + ry ** 2.3) ** (1 / 2.3)  # 1 = 가장자리
wob = 0.10 * noise(9, 5) + 0.07 * noise(22, 11) + 0.04 * noise(50, 26)
mid = np.clip((np.minimum(xx, W - 1 - xx) - CAP + 24) / 24, 0, 1)  # 늘여 쓰는 가운데는 가로 얼룩을 줄인다
wob = wob * (1 - mid) + wob.mean(axis=1, keepdims=True) * mid
t = np.clip((1.0 - r + wob * np.clip(r * 1.6, 0, 1)) / 0.62, 0, 1)
a = t * t * (3 - 2 * t)
edge = np.clip(np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy)) / 5.0, 0, 1)
a = a * edge
img = np.dstack([np.full((H, W, 3), 255.0), a * 255.0])
Image.fromarray(img.astype(np.uint8), "RGBA").save(OUT, optimize=True)
print("구움:", OUT)
