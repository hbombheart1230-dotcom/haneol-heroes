"""모으기 조준이 바닥과 얼마나 다른지 (aim_floor_shot.gd의 그림에서). 조준이 바꾼 칸마다 맨바닥 그림의 같은 칸과 밝기(0~255) 차를 재고,
바뀐 칸 가운데 차이가 큰 위 STROKE 몫(옅은 번짐 말고 획)의 평균을 낸다. 전·후를 같은 칸 수로 견준다.
쓰는 법: python tools/shots/aim_floor_measure.py <그림 폴더> [나란히 그림.png]"""
import glob
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

KINDS = ["fan", "path", "circle", "stars", "wait"]
STROKE = 0.15
SHEET = ["noryang_1598_z1", "chochungdo_z1"]
CROP = (128, 60, 628, 560)


def lum(path):
    return np.asarray(Image.open(path).convert("RGB")).astype(float) @ [0.2126, 0.7152, 0.0722]


def main(d, sheet=None):
    print("zone kind floor before after")
    for f in sorted(glob.glob(os.path.join(d, "*_floor.png"))):
        base = f[: -len("_floor.png")]
        g = lum(f)
        for k in KINDS:
            a, b = lum(f"{base}_{k}_0.png"), lum(f"{base}_{k}_1.png")
            da, db = np.abs(a - g), np.abs(b - g)
            mask = db > 12  # 새 획이 덮은 칸 (둘레 바닥 = 같은 칸의 맨바닥)
            n = max(int(mask.sum() * STROKE), 1)
            top = lambda q: np.sort(q[mask | (da > 12)])[-n:].mean()
            print(f"{os.path.basename(base)} {k} {np.median(g[mask]):.0f} {top(da):.0f} {top(db):.0f}")
    if sheet:
        w, h = CROP[2] - CROP[0], CROP[3] - CROP[1]
        im = Image.new("RGB", (w * 4, h * 4), (0, 0, 0))
        for zi, z in enumerate(SHEET):
            for ki, k in enumerate(KINDS[:4]):
                for s in (0, 1):
                    im.paste(Image.open(os.path.join(d, f"{z}_{k}_{s}.png")).convert("RGB").crop(CROP), (ki * w, (zi * 2 + s) * h))
        dr = ImageDraw.Draw(im)
        for r, t in enumerate(["Noryang BEFORE", "Noryang AFTER", "Chochungdo BEFORE", "Chochungdo AFTER"]):
            dr.text((8, r * h + 8), t, fill=(255, 255, 255), stroke_width=2, stroke_fill=(0, 0, 0))
        im.save(sheet)


if __name__ == "__main__":
    main(*sys.argv[1:])
