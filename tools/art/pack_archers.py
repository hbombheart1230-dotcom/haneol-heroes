"""요동 화살 비의 고구려 궁수 시트 (36): Codex image_gen 원본(#00FF00 바탕, 궁수 셋 × 자세 다섯)에서 초록을 빼고, 뒷발과 바닥 줄을 맞춰 256x200 칸에 담는다.
맨 아랫줄 첫 칸에는 화살 둘(날아가는 것 · 촉이 묻힌 것)을 그린다: 화살대·깃·촉에 먹 테.
쓰는 법: python tools/art/pack_archers.py <원본.png> <낼 곳.png>
"""
import sys
import numpy as np
from PIL import Image, ImageDraw

CELL = (256, 200)
SCALE = 0.6
HEEL, FLOOR = 52, 188  # 칸 안에서 뒷발 끝의 x, 바닥 줄의 y

a = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(np.float32)
spill = a[..., 1] - np.maximum(a[..., 0], a[..., 2])
alpha = np.clip(1.0 - (spill - 16.0) / 90.0, 0.0, 1.0)
a[..., 1] = np.minimum(a[..., 1], np.maximum(a[..., 0], a[..., 2]))
a = 255.0 * (a / 255.0) ** 0.74  # 밤 얼음판에서도 읽히게 가운데 밝기만 올린다 (먹 테는 그대로 어둡다)
edge = np.where(alpha[..., None] < 0.98, np.minimum(a, (34.0, 32.0, 36.0)), a)  # 가장자리는 먹 테 색으로
src = Image.fromarray(np.dstack([edge, alpha * 255.0]).astype(np.uint8), "RGBA")
w, h = src.width / 5, src.height / 3
out = Image.new("RGBA", (CELL[0] * 5, CELL[1] * 4))
for r in range(3):
    for c in range(5):
        one = src.crop((round(c * w), round(r * h), round((c + 1) * w), round((r + 1) * h)))
        m = np.asarray(one)[..., 3] > 128
        floor = np.nonzero(m.any(1))[0].max()
        heel = np.nonzero(m[floor - 26:floor + 1].any(0))[0].min()
        small = one.convert("RGBa").resize((round(one.width * SCALE), round(one.height * SCALE)), Image.LANCZOS).convert("RGBA")
        big = Image.new("RGBA", (CELL[0] * 3, CELL[1] * 3))
        big.alpha_composite(small, (CELL[0] + HEEL - round(heel * SCALE), CELL[1] + FLOOR - round(floor * SCALE)))
        rest = np.asarray(big)[..., 3].copy()
        rest[CELL[1]:CELL[1] * 2, CELL[0]:CELL[0] * 2] = 0
        assert rest.max() < 40, (r, c, "칸을 넘는다")
        out.paste(big.crop((CELL[0], CELL[1], CELL[0] * 2, CELL[1] * 2)), (CELL[0] * c, CELL[1] * r))

INK, WOOD, PALE, STEEL = (28, 24, 28, 255), (196, 162, 112, 255), (238, 238, 230, 255), (206, 214, 224, 255)
K = 4
for n in range(2):
    im = Image.new("RGBA", (CELL[0] * K, 40 * K))
    dr = ImageDraw.Draw(im)
    y = 20 * K
    tip = 252 * K if n == 0 else 254 * K
    neck = tip - 34 * K if n == 0 else tip
    def shape(pts, fill, grow):
        dr.polygon(pts, fill=fill)
        dr.line(pts + pts[:1], fill=fill, width=grow, joint="curve") if grow else None
    feathers = [[(8 * K, y - 15 * K), (26 * K, y - 16 * K), (64 * K, y - 3 * K), (20 * K, y - 2 * K)], [(8 * K, y + 15 * K), (26 * K, y + 16 * K), (64 * K, y + 3 * K), (20 * K, y + 2 * K)]]
    head = [(neck - 4 * K, y - 5 * K), (neck + 8 * K, y - 11 * K), (tip, y), (neck + 8 * K, y + 11 * K), (neck - 4 * K, y + 5 * K)]
    dr.rectangle((4 * K, y - 7 * K, neck, y + 7 * K), fill=INK)
    for f in feathers + ([head] if n == 0 else []):
        shape(f, INK, 5 * K)
    dr.rectangle((7 * K, y - 4 * K, neck, y + 4 * K), fill=WOOD)
    dr.rectangle((7 * K, y + 1 * K, neck, y + 4 * K), fill=(150, 116, 76, 255))
    for f in feathers:
        shape(f, PALE, 0)
        for t in (0.25, 0.5, 0.75):  # 깃결
            p = [f[1][0] + (f[2][0] - f[1][0]) * t, f[1][1] + (f[2][1] - f[1][1]) * t]
            dr.line((p[0], p[1], p[0] - 12 * K, y), fill=(150, 156, 168, 255), width=K)
    if n == 0:
        shape(head, STEEL, 0)
        dr.polygon([(neck - 4 * K, y), (tip, y), (neck + 8 * K, y + 11 * K), (neck - 4 * K, y + 5 * K)], fill=(150, 160, 176, 255))
    out.paste(im.convert("RGBa").resize((CELL[0], 40), Image.LANCZOS).convert("RGBA"), (0, CELL[1] * 3 + 40 * n))
out.save(sys.argv[2], optimize=True)
print(out.size)
