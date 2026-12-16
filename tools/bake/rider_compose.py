"""기병 역사 장면 플립북 (12-16, 만주·신라): 구운 말 달리기 띠(horse_strip.gd) + 기수 윗몸 그림 한 장 → 쪽빛 먹 플립북 한 줄.

말: Quaternius LowPoly Animated Animals Horse (CC0) Run을 옆에서 구운 칸들 — 오른쪽을 보게 뒤집고, 밝기를 쪽빛 먹 두 색 사이로
옮기고 종이 결 잡티 + 먹 테두리. 기수: 흰 바탕 먹 그림 한 장 (이미지 생성) — 흰 바탕을 투명으로 (어두운 만큼 진하게),
같은 쪽빛으로 물들이고 허리(belt_y)에서 잘라 말 등 위에 얹는다. 말 등 자리는 칸마다 몸통 가운데 줄의 맨 윗 점을 따라가
기수가 말과 함께 오르내린다.

python tools/bake/rider_compose.py <말 띠 png> <기수 png> <출력 png> [칸 수=8] [가로 칸 수=4]  (출력은 가로 칸 수 × 줄 격자)
"""
import sys

import numpy as np
from PIL import Image, ImageFilter

DARK = np.array([0.09, 0.12, 0.23])
LIGHT = np.array([0.36, 0.46, 0.68])  # 말은 짙게, 기수는 밝게 (Codex 12-16)
RIDER_LIGHT = np.array([0.80, 0.87, 0.98])  # 기수는 말보다 밝게 — 말 덩어리와 갈라져 읽히게 (Codex 12-16)
CELL = (352, 320)          # 출력 칸 (너비, 높이): 깃털·창끝이 들어가게
HORSE_AT = (24, 40)        # 말 칸(256)을 출력 칸 안 어디에
RIDER_H = 136              # 기수 윗몸(투구 깃털 끝 → 허리) 높이(px)
BELT_Y = 0.70              # 기수 그림에서 허리 높이 (그림 높이 비)
SADDLE_X = 0.47            # 말 몸 너비 중 안장 자리 (꼬리 쪽 0 → 머리 쪽 1)
SINK = 0.36                # 기수 허리를 말 등선보다 얼마나 내리나 (기수 높이 비) — 엉덩이·다리가 말 몸에 묻히게


def ink_horse(cell):
    a = np.asarray(cell.convert("RGBA")).astype(float) / 255.0
    al = a[..., 3]
    lum = a[..., 0] * 0.3 + a[..., 1] * 0.59 + a[..., 2] * 0.11
    m = al > 0.5
    if m.any():
        lum = (lum - lum[m].min()) / (np.ptp(lum[m]) + 1e-6)
    lum = np.clip(lum, 0.0, 1.0)
    rng = np.random.default_rng(7)
    rgb = DARK + (LIGHT - DARK) * (lum[..., None] ** 0.8)
    rgb = np.clip(rgb + rng.normal(0, 0.035, lum.shape)[..., None], 0, 1)
    edge = np.asarray(Image.fromarray((al * 255).astype("uint8")).filter(ImageFilter.MaxFilter(5))).astype(float) / 255.0
    out = np.zeros_like(a)
    out[..., :3] = np.where(al[..., None] > 0.5, rgb, DARK * 0.6)
    out[..., 3] = np.maximum(al, edge * 0.85)
    return Image.fromarray((out * 255).astype("uint8"))


def ink_rider(img):
    a = np.asarray(img.convert("RGB")).astype(float) / 255.0
    lum = a[..., 0] * 0.3 + a[..., 1] * 0.59 + a[..., 2] * 0.11
    h, w = lum.shape
    lum[: int(h * 0.03), int(w * 0.84):] = 1.0  # 잡힌 화면 단추 자리 (오른쪽 위 모서리) 지움
    alpha = np.clip((0.93 - lum) / 0.55, 0.0, 1.0)  # 흰 종이 → 투명, 먹 → 진함
    tone = np.clip(lum / 0.9, 0.0, 1.0)
    rgb = DARK + (RIDER_LIGHT - DARK) * tone[..., None]
    out = np.zeros((h, w, 4))
    out[..., :3] = rgb
    out[..., 3] = alpha
    cut = int(h * BELT_Y)
    rows = np.where(alpha[:cut].max(axis=1) > 0.2)[0]
    top = int(rows[0]) if rows.size else 0
    out = out[top:cut]
    fade = np.ones(out.shape[0])
    n = max(int(out.shape[0] * 0.06), 1)
    fade[-n:] = np.linspace(1.0, 0.0, n)  # 허리 아래 끝은 붓으로 흐리게 (말 몸에 묻힘)
    out[..., 3] *= fade[:, None]
    im = Image.fromarray((out * 255).astype("uint8"))
    k = RIDER_H / im.height
    im = im.resize((max(int(im.width * k), 1), RIDER_H), Image.LANCZOS)
    # 먹 테두리: 불투명 자리를 넓혀 짙은 먹을 뒤에 깐다 — 말 몸 위에서 기수 윤곽이 갈라져 보이게
    a = np.asarray(im).astype(float) / 255.0
    mask = Image.fromarray(((a[..., 3] > 0.12) * 255).astype("uint8")).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3))
    solid = np.asarray(mask).astype(float) / 255.0  # 기수 안쪽 (속이 비치지 않게 밝은 먹으로 메움)
    edge = np.asarray(mask.filter(ImageFilter.MaxFilter(5))).astype(float) / 255.0
    back = np.zeros_like(a)
    back[..., :3] = np.where(solid[..., None] > 0.5, RIDER_LIGHT * 0.82, DARK * 0.7)
    back[..., 3] = np.maximum(solid, edge * 0.9)
    base = Image.fromarray((back * 255).astype("uint8"))
    base.alpha_composite(im)
    b = np.asarray(base).astype(float)
    n = max(int(b.shape[0] * 0.14), 1)
    b[-n:, :, 3] *= np.linspace(1.0, 0.0, n)[:, None]  # 허리 아래는 말 몸 속으로 흐리게 (곧은 자른 자국 없이)
    return Image.fromarray(b.astype("uint8"))


def saddle(horse):
    al = np.asarray(horse)[..., 3]
    cols = np.where(al.max(axis=0) > 128)[0]
    if cols.size == 0:
        return horse.width // 2, horse.height // 2
    x = int(cols[0] + (cols[-1] - cols[0]) * SADDLE_X)
    rows = np.where(al[:, x] > 128)[0]
    return x, int(rows[0]) if rows.size else horse.height // 2


def main():
    strip, rider_png, out_png = sys.argv[1], sys.argv[2], sys.argv[3]
    n = int(sys.argv[4]) if len(sys.argv) > 4 else 8
    cols = int(sys.argv[5]) if len(sys.argv) > 5 else 4
    rows = (n + cols - 1) // cols
    src = Image.open(strip).convert("RGBA")
    cw = src.width // n
    rider = ink_rider(Image.open(rider_png))
    sheet = Image.new("RGBA", (CELL[0] * cols, CELL[1] * rows), (0, 0, 0, 0))
    # 기수 그림에서 허리 가운데 x (불투명 아래 줄들의 무게 중심)
    ra = np.asarray(rider)[..., 3].astype(float)
    low = ra[int(ra.shape[0] * 0.8):]
    xs = np.arange(ra.shape[1])
    hip_x = int((low.sum(axis=0) * xs).sum() / max(low.sum(), 1.0))
    for i in range(n):
        horse = ink_horse(src.crop((i * cw, 0, (i + 1) * cw, src.height)).transpose(Image.FLIP_LEFT_RIGHT))
        cell = Image.new("RGBA", CELL, (0, 0, 0, 0))
        cell.alpha_composite(horse, HORSE_AT)
        sx, sy = saddle(horse)
        at = (HORSE_AT[0] + sx - hip_x, HORSE_AT[1] + sy - int(RIDER_H * (1.0 - SINK)))
        layer = Image.new("RGBA", CELL, (0, 0, 0, 0))
        layer.alpha_composite(rider, (max(at[0], 0), max(at[1], 0)))
        cell = Image.alpha_composite(cell, layer)
        sheet.alpha_composite(cell, ((i % cols) * CELL[0], (i // cols) * CELL[1]))
    sheet.save(out_png, optimize=True)
    print("saved", out_png, sheet.size)


if __name__ == "__main__":
    main()
