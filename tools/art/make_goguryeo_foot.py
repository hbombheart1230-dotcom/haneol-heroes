"""신라 400 고구려 보병 시트 (35): 초록 바탕 걸음 띠 세 장(자세마다 넷) → 초록 빼기 → 발·키 맞춤 → 가로 4 × 세로 3 시트.
쓰기: python tools/art/make_goguryeo_foot.py   (원본 assets/concept/vfx_src/ally/goguryeo_foot_{shield,spear,flag}.png)
방패병 셋째 걸음은 원본이 첫 걸음과 같은 다리라 치마 아래 다리만 좌우로 뒤집는다."""
import numpy as np
from PIL import Image
from scipy import ndimage

SRC = "assets/concept/vfx_src/ally/goguryeo_foot_%s.png"
OUT = "assets/sprites/ally_goguryeo_foot/run.png"
CELL = (384, 512)
FOOT = (0.5, 0.93)  # 칸 안에서 발이 닿는 자리
BODY = 268  # 투구 꼭대기에서 발까지 (px)
# 자세: tall = 원본에서 투구 꼭대기부터 발까지 px, flip = 다리 뒤집는 칸, hem = 발에서 치마 끝까지 px
POSES = {"shield": {"tall": 366, "flip": 2, "hem": 138}, "spear": {"tall": 430}, "flag": {"tall": 591}}


def key(im):
    a = np.asarray(im.convert("RGB")).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    spill = np.clip(g - np.maximum(r, b), 0, 255)
    alpha = np.clip(1.0 - (spill - 24.0) / 110.0, 0, 1)
    g2 = np.minimum(g, np.maximum(r, b) * 1.02)
    k = np.maximum(alpha, 0.01)[..., None]
    rgb = np.dstack([r, g2, b])
    rgb = np.clip(rgb / np.where(alpha[..., None] < 0.99, np.maximum(k, 0.35), 1.0), 0, 255)
    return Image.fromarray(np.dstack([rgb, alpha * 255]).astype(np.uint8), "RGBA")


def figures(im, n=4):
    """이어진 덩이 가운데 큰 n개, 왼쪽부터 (깃발이 옆 사람 위로 넘어와도 안 섞인다)."""
    a = np.asarray(im)
    lab, _ = ndimage.label(a[..., 3] > 40)
    boxes = ndimage.find_objects(lab)
    sizes = np.bincount(lab.ravel())[1:]
    out = []
    for k in np.argsort(-sizes)[:n]:
        ys, xs = boxes[k]
        c = a[ys, xs].copy()
        near = ndimage.binary_dilation(lab[ys, xs] == k + 1, iterations=2)
        c[..., 3] = np.where(near, c[..., 3], 0)
        out.append((xs.start, Image.fromarray(c, "RGBA")))
    return [f for _, f in sorted(out, key=lambda t: t[0])]


def center(fig, tall):
    """몸 축 x: 허리께(발에서 키의 38~55%) 알맹이의 가운데."""
    al = np.asarray(fig)[..., 3] > 60
    h = round(tall)
    xs = np.where(al[al.shape[0] - int(h * 0.55):al.shape[0] - int(h * 0.38)].any(0))[0]
    return (xs[0] + xs[-1]) / 2.0


def main():
    sheet = Image.new("RGBA", (CELL[0] * 4, CELL[1] * len(POSES)))
    for row, (name, p) in enumerate(POSES.items()):
        figs = figures(key(Image.open(SRC % name)))
        assert len(figs) == 4, name
        tall = p["tall"]
        for c, f in enumerate(figs):
            if p.get("flip") == c:
                y = f.height - p["hem"]
                legs = f.crop((0, y, f.width, f.height)).transpose(Image.FLIP_LEFT_RIGHT)
                al = np.asarray(f)[..., 3] > 60
                xs = np.where(al[y + 6])[0]
                shift = int(round(xs[0] + xs[-1] - (f.width - 1)))
                g = f.copy()
                g.paste(Image.new("RGBA", legs.size), (0, y))
                g.paste(legs, (shift, y), legs)
                f = g
            k = BODY / tall
            m = f.resize((round(f.width * k), round(f.height * k)), Image.LANCZOS)
            x = CELL[0] * FOOT[0] - center(m, BODY)
            yy = CELL[1] * FOOT[1] - m.height
            cell = Image.new("RGBA", CELL)
            cell.paste(m, (round(x), round(yy)))
            print(name, c, m.size, "자리", round(x), round(yy))
            sheet.paste(cell, (c * CELL[0], row * CELL[1]))
    sheet.save(OUT, optimize=True)


if __name__ == "__main__":
    main()
