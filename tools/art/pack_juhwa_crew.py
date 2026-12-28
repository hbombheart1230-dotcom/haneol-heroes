"""경복궁 주화 장면의 군기감 군사와 화살통 시트 (36): Codex image_gen 원본(#00FF00 바탕, 4 x 3)에서 초록을 빼고 256x200 칸에 담는다.
1·2줄 군사 (나옴 · 불붙임 · 몸 숙임 · 올려다봄, 뒷발을 맞춤), 3줄 찬 통 · 빈 통 (밑동 가운데를 맞춤) · 주화 · 굵은 주화 (촉 끝을 칸 오른쪽에).
쓰는 법: python tools/art/pack_juhwa_crew.py <원본.png> <낼 곳.png>
"""
import sys
import numpy as np
from PIL import Image

CELL = (256, 200)
SCALE = 0.6
HEEL, FLOOR, MID = 52, 188, 115  # 뒷발 끝의 x, 바닥 줄의 y, 통 밑동 가운데의 x
ROCKET = 244  # 주화 그림의 길이 (px)

a = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(np.float32)
spill = a[..., 1] - np.maximum(a[..., 0], a[..., 2])
alpha = np.clip(1.0 - (spill - 16.0) / 90.0, 0.0, 1.0)
a[..., 1] = np.minimum(a[..., 1], np.maximum(a[..., 0], a[..., 2]))
a = 255.0 * (a / 255.0) ** 0.8
edge = np.where(alpha[..., None] < 0.98, np.minimum(a, (34.0, 32.0, 36.0)), a)  # 가장자리는 먹 테 색으로
src = Image.fromarray(np.dstack([edge, alpha * 255.0]).astype(np.uint8), "RGBA")
w, h = src.width / 4, src.height / 3
out = Image.new("RGBA", (CELL[0] * 4, CELL[1] * 3))
for r in range(3):
    for c in range(4):
        one = src.crop((round(c * w), round(r * h), round((c + 1) * w), round((r + 1) * h)))
        m = np.asarray(one)[..., 3] > 128
        ys, xs = np.nonzero(m.any(1))[0], np.nonzero(m.any(0))[0]
        k = ROCKET / (xs.max() - xs.min() + 1) if r == 2 and c >= 2 else SCALE
        small = one.convert("RGBa").resize((round(one.width * k), round(one.height * k)), Image.LANCZOS).convert("RGBA")
        if r == 2 and c >= 2:
            at = (CELL[0] - 4 - round(xs.max() * k), CELL[1] // 2 - round((ys.min() + ys.max()) * 0.5 * k))
        else:
            base = np.nonzero(m[ys.max() - (60 if r == 2 else 26):ys.max() + 1].any(0))[0]
            at = (MID - round((base.min() + base.max()) * 0.5 * k) if r == 2 else HEEL - round(base.min() * k), FLOOR - round(ys.max() * k))
        big = Image.new("RGBA", (CELL[0] * 3, CELL[1] * 3))
        big.alpha_composite(small, (CELL[0] + at[0], CELL[1] + at[1]))
        rest = np.asarray(big)[..., 3].copy()
        rest[CELL[1]:CELL[1] * 2, CELL[0]:CELL[0] * 2] = 0
        assert rest.max() < 40, (r, c, "칸을 넘는다")
        out.paste(big.crop((CELL[0], CELL[1], CELL[0] * 2, CELL[1] * 2)), (CELL[0] * c, CELL[1] * r))
out.save(sys.argv[2], optimize=True)
print(out.size)
