"""신라 400 고구려 보병 달리기 시트 (35): 초록 바탕 자세 띠 세 장 → 초록 빼기 → 허리띠 맞춤 → 가로 8 × 세로 3 시트와 디딘 발 자리(gait).
쓰기: python tools/art/make_goguryeo_foot.py   (원본 assets/concept/vfx_src/ally/goguryeo_foot_{shield,spear,flag}.png)
한 바퀴 = 왼발 닿음·눌림·차고 오름·뜸, 오른발 넷. 원본에는 한쪽 발의 눌림·차고 오름·뜸이 있다: 반대쪽은 치마 아래 다리만 좌우로 뒤집고,
닿음은 눌림의 다리를 위아래로 줄인다 (뒤에서 보면 앞으로 내디딘 다리는 짧아 보인다). 몸은 허리띠 높이로 맞춰 발만 앞뒤로 오간다."""
import re

import numpy as np
from PIL import Image, ImageChops
from scipy import ndimage

SRC = "assets/concept/vfx_src/ally/goguryeo_foot_%s.png"
OUT = "assets/sprites/ally_goguryeo_foot/run.png"
CELL = (384, 512)
FOOT = (0.5, 0.93)  # 칸 안에서 발이 닿는 자리
BODY = 268  # 눌린 자세의 투구 꼭대기에서 발까지 (px)
GAIT = "data/vfx/ally/setpiece/gait_goguryeo_foot.tres"
REACH = 0.7  # 닿음: 다리를 이만큼으로 줄인다
# 자세마다 (원본 그림 번호, 다리 뒤집기): 왼발로 디딘 반 바퀴의 눌림·차고 오름·뜸. tall = 투구 꼭대기~발 (눌림).
# belt·hem = 그림마다 허리띠 가운데 (x, y)와 다리를 자를 치마 끝 y (원본 폭 1500으로 맞춘 px).
POSES = {
    "shield": {"tall": 377, "half": [(1, False), (0, False), (3, False)], "belt": {0: (160, 463), 1: (535, 460), 3: (1285, 460)}, "hem": {0: 522, 1: 519, 3: 516}},
    "spear": {"tall": 284, "half": [(1, False), (0, True), (3, True)], "belt": {0: (184, 1224), 1: (559, 1212), 3: (1313, 1212)}, "hem": {0: 1290, 1: 1276, 3: 1276}},
    "flag": {"tall": 590, "half": [(1, False), (0, False), (3, False)], "belt": {0: (111, 2081), 1: (475, 2073), 3: (1182, 2071)}, "hem": {0: 2172, 1: 2161, 3: 2166}},
}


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
        out.append((xs.start, ys.start, Image.fromarray(c, "RGBA")))
    return sorted(out, key=lambda t: t[0])


def legs(im, belt_x, hem, flip, squash):
    """치마 끝 아래 다리만 허리 축으로 뒤집거나 줄인다."""
    low = im.crop((0, hem, im.width, im.height))
    out = im.copy()
    out.paste(Image.new("RGBA", low.size), (0, hem))
    if flip:
        low = low.transpose(Image.FLIP_LEFT_RIGHT)
        low = ImageChops.offset(low, 2 * round(belt_x) - low.width + 1, 0)
        a = np.asarray(low).copy()  # 뒤집은 허벅지가 치마 끝보다 넓으면 모서리가 삐져나온다: 치마 끝 너비에서 비스듬히 넓어지게 깎는다
        skirt = np.where(np.asarray(im)[hem - 3 : hem, :, 3].max(0) > 90)[0]
        for y in range(min(low.height, 90)):
            wide = 0.8 * y - 3
            a[y, : max(int(skirt[0] - wide), 0), 3] = 0
            a[y, int(skirt[-1] + wide) + 1 :, 3] = 0
        low = Image.fromarray(a, "RGBA")
    if squash != 1.0:
        low = low.resize((low.width, round(low.height * squash)), Image.LANCZOS)
    under = Image.new("RGBA", im.size)
    under.paste(low, (0, hem))
    under.alpha_composite(out)
    return under


def main():
    sheet = Image.new("RGBA", (CELL[0] * 8, CELL[1] * len(POSES)))
    feet = []
    top = 0
    for row, (name, p) in enumerate(POSES.items()):
        src = key(Image.open(SRC % name))
        z = src.width / 1500.0
        figs = {k: f for k, f in enumerate(figures(src))}
        k = BODY / (p["tall"] * z)
        ground = None
        for c in range(8):
            pose = {0: 0, 1: 0, 2: 1, 3: 2}[c % 4]
            n, flip = p["half"][pose]
            fig = figs[n]
            bx, by = p["belt"][n][0] * z - fig[0], (p["belt"][n][1] - top) * z - fig[1]
            hem = round((p["hem"][n] - top) * z - fig[1])
            wide = Image.new("RGBA", (fig[2].width * 3, fig[2].height + 40))
            wide.paste(fig[2], (fig[2].width, 0))
            f = legs(wide, bx + fig[2].width, hem, flip != (c >= 4), REACH if c % 4 == 0 else 1.0)
            m = f.resize((round(f.width * k), round(f.height * k)), Image.LANCZOS)
            if ground is None:  # 눌린 자세의 발이 땅 (허리띠에서 발까지)
                n1 = p["half"][0][0]
                ground = (figs[n1][1] + figs[n1][2].height - (p["belt"][n1][1] - top) * z) * k
            cell = Image.new("RGBA", CELL)
            x = round(CELL[0] * FOOT[0] - (bx + fig[2].width) * k)
            y = round(CELL[1] * FOOT[1] - ground - by * k)
            cell.paste(m, (x, y))
            sheet.paste(cell, (c * CELL[0], row * CELL[1]))
            al = np.asarray(cell)[..., 3] > 90
            low = np.where(al.any(1))[0][-1]
            xs = np.where(al[low - 14 : low + 1].any(0))[0]
            feet += [((xs[0] + xs[-1]) / 2 / CELL[0], (low - 3) / CELL[1])]
            print(name, c, "발", round(feet[-1][0], 3), round(feet[-1][1], 3))
        top += 1500 * src.height // src.width
    sheet.save(OUT, optimize=True)
    text = open(GAIT, encoding="utf8").read()
    line = "feet = PackedVector2Array(" + ", ".join("%.4f, %.4f" % f for f in feet) + ")"
    open(GAIT, "w", encoding="utf8", newline="\n").write(re.sub(r"feet = PackedVector2Array\(.*\)", line, text))


if __name__ == "__main__":
    main()
