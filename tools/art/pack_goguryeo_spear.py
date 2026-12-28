"""신라 400 고구려 원군의 싸우는 자세 (36): 초록 바탕 4 x 3 그림(방패·긴 창·깃발 x 겨눔·당김·내지름·세움)을 달리기 시트 아래 두 줄에 붙인다.
쓰기: python tools/art/pack_goguryeo_spear.py <그림.png>   (make_goguryeo_foot.py 다음에. 원본은 저장소 밖 build/)
땅을 디딘 발(가장 낮은 발)을 칸의 발 자리에 맞춘다: 자세가 바뀌어도 발은 그 자리. 내지른 창끝 자리(tips)를 출력해 silla_wall.tres에 적는다.
방패·긴 창의 첫 칸(옆으로 겨눔)은 적이 위에 있어 쓰지 않고 비워 둔다. 긴 창의 당김·세움은 뒤집어 창이 내지르는 쪽(오른쪽 위)을 향하게 한다."""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

OUT = "assets/sprites/ally_goguryeo_foot/run.png"
CELL = (384, 512)
FOOT = (192, 476)
SKIP = {(0, 0), (1, 0)}
FLIP = {(1, 1), (1, 3)}
NUDGE = {(2, 2): -14}  # 깃발 끝이 칸을 넘지 않게


def key(im):
    a = np.asarray(im.convert("RGB")).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    spill = np.clip(g - np.maximum(r, b), 0, 255)
    alpha = np.clip(1.0 - (spill - 24.0) / 110.0, 0, 1)
    g = np.minimum(g, np.maximum(r, b) * 1.02)
    k = np.where(alpha < 0.99, np.maximum(alpha, 0.35), 1.0)[..., None]
    rgb = np.clip(np.dstack([r, g, b]) / k, 0, 255)
    return np.dstack([rgb, alpha * 255]).astype(np.uint8)


a = key(Image.open(sys.argv[1]))
lab, n = ndimage.label(a[..., 3] > 40)
size = np.bincount(lab.ravel())
size[0] = 0
old = Image.open(OUT).convert("RGBA").crop((0, 0, CELL[0] * 8, CELL[1] * 3))
sheet = Image.new("RGBA", (CELL[0] * 8, CELL[1] * 5))
sheet.paste(old)
for k in np.argsort(-size)[:12]:
    ys, xs = ndimage.find_objects(lab)[k - 1]
    row, col = int((ys.start + ys.stop) / 2 * 3 / a.shape[0]), int((xs.start + xs.stop) / 2 * 4 / a.shape[1])
    if (row, col) in SKIP:
        continue
    y0, y1, x0, x1 = max(ys.start - 2, 0), ys.stop + 2, max(xs.start - 2, 0), xs.stop + 2
    c = a[y0:y1, x0:x1].copy()
    c[..., 3] = np.where(ndimage.binary_dilation(lab[y0:y1, x0:x1] == k, iterations=2), c[..., 3], 0)
    if (row, col) in FLIP:
        c = c[:, ::-1]
    solid = c[..., 3] > 128
    low = np.nonzero(solid.any(1))[0][-1]
    fx = np.nonzero(solid[low - 24 : low + 1].any(0))[0].mean()
    at = (round(FOOT[0] - fx) + NUDGE.get((row, col), 0), FOOT[1] - low)
    cell = Image.new("RGBA", CELL)
    cell.paste(Image.fromarray(c, "RGBA"), at)
    i = 24 + row * 4 + col
    sheet.paste(cell, (i % 8 * CELL[0], i // 8 * CELL[1]))
    print(row, col, "넘침" if at[0] < 0 or at[1] < 0 or at[0] + c.shape[1] > CELL[0] else "")
    if col == 2 and row < 2:
        m = np.asarray(cell)[..., 3] > 128
        y = np.nonzero(m.any(1))[0][0]
        print("tip", row, round(np.nonzero(m[y + 2])[0].mean() / CELL[0], 4), round(y / CELL[1], 4))
sheet.save(OUT)
