"""대마도 화약통 시트 (12-29, 사용자 "화약통 아직도 입체감이 없어"): Codex image_gen 원본(#00FF00 바탕, 1254 x 1254)에서 초록을 빼고
한 장에 세 칸을 담는다 — 통 · 붙었을 때 겹치는 밝은 쇠테 (통 그림의 휜 쇠테 자리만) · 바닥 그림자. 한 시트라 그리기 호출이 묶인다.
빛은 왼쪽 위: 작게 줄여도 둥글게 읽히도록 몸통의 명암을 원통 꼴로 더 벌린다. 그림자는 다른 소품처럼 오른쪽 아래로 짧게 눕는다.
칸 자리는 data/stages/hazards/tsushima_keg.tres의 region과 같아야 한다.
쓰는 법: python tools/art/pack_powder_keg.py <원본.png> <낼 곳.png>
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

CELL = (213, 243)       # 통 칸 (예전 그림 142 x 162와 같은 비율)
PAD = 8                 # 칸 사이 (밉맵 번짐 막이)
TOP, FOOT = 12, 240     # 통이 칸에서 차지하는 줄 (예전 그림과 같은 키)
WIDE = 1.15             # 화면에서 몸 반지름 30에 맞게 조금 넓게
SIDE, BELOW = 0.25, 0.3  # prop_shadow.gd와 같다
SHADE = (36, 27, 18)    # 대마도 다른 소품 그림자와 같은 색 (prop_shadows.py)
LID = (625, 232, 345, 168)  # 원본에서 뚜껑과 테두리 타원 (가운데, 반지름)
X = (300, 400, 520, 625, 740, 850, 940)
HOOPS = (  # 원본에서 쇠테 둘: 왼쪽 끝, X마다 윗줄 y, 오른쪽 끝 / 아랫줄
    ((246, 250), (332, 384, 409, 414, 405, 376, 322), (996, 243), (230, 345), (414, 459, 486, 492, 486, 455, 406), (1016, 345)),
    ((229, 912), (974, 1029, 1058, 1067, 1059, 1030, 976), (1019, 908), (244, 1018), (1066, 1110, 1134, 1140, 1134, 1110, 1066), (1004, 1015)),
)

raw = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(np.float32)
H, W = raw.shape[:2]
spill = raw[..., 1] - np.maximum(raw[..., 0], raw[..., 2])
alpha = np.clip(1.0 - (spill - 16.0) / 90.0, 0.0, 1.0)
rgb = raw.copy()
rgb[..., 1] = np.minimum(rgb[..., 1], np.maximum(rgb[..., 0], rgb[..., 2]))
rgb = np.where(alpha[..., None] < 0.98, np.minimum(rgb, (24.0, 20.0, 18.0)), rgb)  # 가장자리는 먹 테 색

# 쇠테 자리
mask = Image.new("L", (W, H), 0)
for lt, top, rt, lb, low, rb in HOOPS:
    ImageDraw.Draw(mask).polygon([lt, *zip(X, top), rt, rb, *reversed(list(zip(X, low))), lb], fill=255)
mask = np.asarray(mask.filter(ImageFilter.GaussianBlur(3))).astype(np.float32) / 255.0 * alpha
rgb = rgb * (1.0 + (np.array([0.1, -0.02, -0.16], np.float32) * (1.0 - mask[..., None])))  # 나무만 조금 따뜻하게

# 원통 명암: 줄마다 왼끝 -1 ~ 오른끝 +1, 밝은 등성이는 왼쪽 3할
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
solid = alpha > 0.5
ys, xs = np.nonzero(solid.any(1))[0], np.nonzero(solid.any(0))[0]
mid, half = (xs.min() + xs.max()) * 0.5, (xs.max() - xs.min()) * 0.5
u = np.clip((xx - mid) / half, -1.0, 1.0)
v = np.clip((yy - ys.min()) / (ys.max() - ys.min()), 0.0, 1.0)
lit = np.sqrt(1.0 - u * u) * 0.84 - u * 0.54             # 왼쪽 위에서 온 빛을 받는 몫
body = np.clip(0.3 + 1.2 * np.clip(lit, 0.0, 1.0) ** 1.3, 0.3, 1.5) * (1.12 - 0.34 * v)
lid = Image.new("L", (W, H), 0)
ImageDraw.Draw(lid).ellipse((LID[0] - LID[2], LID[1] - LID[3], LID[0] + LID[2], LID[1] + LID[3]), fill=255)
lid = np.asarray(lid.filter(ImageFilter.GaussianBlur(5))).astype(np.float32) / 255.0
gain = (body * (1.0 - lid) + (1.36 - 0.3 * u) * lid)[..., None]
rgb = 255.0 * (1.0 - np.exp(-rgb / 255.0 * gain * 1.25)) / (1.0 - np.exp(-1.25))  # 밝은 쪽이 하얗게 날지 않게

# 밝은 쇠테: 쇠테 자리만 금빛으로, 쇠테가 가진 명암과 못을 남긴다
lum = np.clip(raw.mean(2) / 130.0, 0.0, 1.0) * (0.3 + 0.75 * np.clip(lit, 0.0, 1.0))
ramp = np.array([[92, 40, 10], [214, 128, 34], [255, 216, 116]], np.float32)
t = np.clip(0.18 + lum * 1.25, 0.0, 1.0)[..., None] * 2.0
gold = np.where(t < 1.0, ramp[0] + (ramp[1] - ramp[0]) * t, ramp[1] + (ramp[2] - ramp[1]) * (t - 1.0))


def cell(color, a):
    im = Image.fromarray(np.dstack([np.clip(color, 0, 255), a * 255.0]).astype(np.uint8), "RGBA")
    k = (FOOT - TOP) / (ys.max() - ys.min() + 1)
    small = im.convert("RGBa").resize((round(W * k * WIDE), round(H * k)), Image.LANCZOS).convert("RGBA")
    out = Image.new("RGBA", CELL)
    out.paste(small, (round(CELL[0] * 0.5 - mid * k * WIDE), round(TOP - ys.min() * k)))
    return out


keg, hoops = cell(rgb, alpha), cell(gold, mask)


def shadow():
    """밑면 타원에서 오른쪽 아래로 눕는 그림자 + 밑동에 붙은 짙은 자리."""
    size = (round(CELL[0] * (1 + SIDE * 2)), round(CELL[1] * (1 + BELOW)))
    ox = round(CELL[0] * SIDE)
    a = np.asarray(keg)[..., 3] > 128
    base = np.nonzero(a[FOOT - 34:FOOT].any(0))[0]
    cx, rx = ox + (base.min() + base.max()) * 0.5, (base.max() - base.min()) * 0.5
    ry, cy = rx * 0.4, FOOT - rx * 0.4
    def blob(steps, dx, dy, grow, blur, k):
        m = Image.new("L", size, 0)
        d = ImageDraw.Draw(m)
        for s in np.linspace(0.0, 1.0, steps):
            x, y, g = cx + dx * s, cy + dy * s, grow - 5.0 * s
            d.ellipse((x - rx - g, y - ry - g * 0.6, x + rx + g, y + ry + g * 0.6), fill=255)
        return np.asarray(m.filter(ImageFilter.GaussianBlur(blur))).astype(np.float32) / 255.0 * k
    cast = blob(24, 48, 18, 4, 5.0, 0.56)
    near = blob(12, 16, 9, 6, 3.5, 0.6)
    touch = blob(1, 0, 0, 3, 1.8, 0.75)
    al = 1.0 - (1.0 - cast) * (1.0 - near) * (1.0 - touch)
    im = Image.fromarray(np.dstack([np.full(al.shape, c, np.float32) for c in SHADE] + [al * 255.0]).astype(np.uint8), "RGBA")
    return im.resize((size[0] // 2, size[1] // 2), Image.LANCZOS)


sh = shadow()
x2, x3 = PAD * 2 + CELL[0], PAD * 3 + CELL[0] * 2
sheet = Image.new("RGBA", (x3 + sh.width + PAD, CELL[1] + PAD * 2))
sheet.paste(keg, (PAD, PAD))
sheet.paste(hoops, (x2, PAD))
sheet.paste(sh, (x3, PAD))
sheet.save(sys.argv[2], optimize=True)
print("시트", sheet.size, "통", (PAD, PAD, *CELL), "쇠테", (x2, PAD, *CELL), "그림자", (x3, PAD, *sh.size))
