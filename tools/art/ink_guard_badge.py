"""막기 패 그림 넷(사용자 원화)의 붉은 둥근 표만 먹색으로. 원본(c9806ccc)에서 다시 시작하고,
금테 안쪽 원판만 칠한다 (원판 = "가장자리 바로 안은 진홍, 바로 밖은 금색"인 원을 찾아서).
"""
import io
import os
import subprocess

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
INK = np.array([34, 27, 22], float)
CREAM = np.array([255, 240, 220], float)
ANG = np.linspace(0, 2 * np.pi, 180, endpoint=False)

for hero in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
    rel = f"assets/ui/icons/upgrades/{hero}/guard.png"
    raw = subprocess.run(["git", "show", f"c9806ccc:{rel}"], cwd=ROOT, capture_output=True, check=True).stdout
    a = np.array(Image.open(io.BytesIO(raw)).convert("RGBA")).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    crimson = (r > 55) & (g < 0.45 * r) & (b >= g * 0.85) & (b < 0.7 * r)
    gold = (r > 120) & (g > 0.55 * r) & (b < g * 0.9)

    def ring(mask, cx, cy, rad):
        x = np.clip(np.round(cx + rad * np.cos(ANG)).astype(int), 0, mask.shape[1] - 1)
        y = np.clip(np.round(cy + rad * np.sin(ANG)).astype(int), 0, mask.shape[0] - 1)
        return mask[y, x].mean()

    best = (0.0, None)
    for cx in np.arange(132, 172, 0.5):
        for cy in np.arange(132, 172, 0.5):
            for rad in np.arange(24, 40, 0.5):
                if cx + rad + 4 > 192 or cy + rad + 4 > 192:
                    continue
                score = ring(crimson, cx, cy, rad - 2.0) * ring(gold, cx, cy, rad + 2.5)
                if score > best[0] + 1e-9 or (abs(score - best[0]) < 1e-9 and best[1] and rad > best[1][2]):
                    best = (score, (cx, cy, rad))
    cx, cy, rad = best[1]
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    dist = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
    inside = dist <= rad + 0.8
    # 원판 안의 붉은 기(바탕과 흰 방패 경계의 분홍)만. 금테(파랑 < 초록)는 그대로.
    mask = inside & (r - g > 10) & (b >= g * 0.75)
    red_g = float(np.median(g[inside & crimson]))
    t = np.clip((g - red_g) / (235.0 - red_g), 0.0, 1.0)
    new = INK + (CREAM - INK) * t[..., None]
    a[..., :3][mask] = new[mask]
    Image.fromarray(a.round().astype(np.uint8), "RGBA").save(f"{ROOT}/{rel}", optimize=True)
    left = int((inside & crimson & ~mask).sum())
    print(hero, "disc", (float(cx), float(cy), float(rad)), "score", round(float(best[0]), 2), "painted", int(mask.sum()), "left", left)
