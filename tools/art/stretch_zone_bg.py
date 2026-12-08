"""구역 배경을 세로로 늘이기 (12-08 '묵포도는 아직도 좁은데'): 걸을 곳 안의 빈 종이만 늘이고 위·아래 그림(넝쿨·시렁)은 그대로.

열(x)마다 걸을 곳의 위 끝 top(x)~아래 끝 bottom(x) 사이 종이 구간을 길이 L → L+Δ로 늘인다 (아래 그림은 Δ만큼 내려감).
같은 전장의 구역 그림은 한 영역(StageTheme.background_rect)을 같이 쓰므로 Δ는 모두 같다. 새 영역은 가운데 정렬.

  python tools/art/stretch_zone_bg.py <배경 png> <출력 png> <rect x,y,w,h> <걸을 곳 x,y,...> <Δ 세계 px>

같은 계산(map_point)을 자리 옮기기(전장 .tres 고치기)가 import해서 쓴다.
"""
import sys

import numpy as np
from PIL import Image


def span_at(poly, x):
    """세로선 x와 다각형의 (위, 아래) y. 다각형 밖 x면 가장 가까운 안쪽 x로."""
    xs = [p[0] for p in poly]
    x = min(max(x, min(xs) + 0.5), max(xs) - 0.5)
    ys = []
    n = len(poly)
    for i in range(n):
        (x1, y1), (x2, y2) = poly[i], poly[(i + 1) % n]
        if (x1 <= x < x2) or (x2 <= x < x1):
            ys.append(y1 + (x - x1) * (y2 - y1) / (x2 - x1))
    return (min(ys), max(ys)) if ys else (0.0, 0.0)


def map_point(poly, delta, x, y):
    """세계 점 (x, y) → 늘인 뒤 자리 (가운데 정렬 -Δ/2 포함)."""
    top, bot = span_at(poly, x)
    if y <= top:
        ny = y
    elif y >= bot:
        ny = y + delta
    else:
        ny = top + (y - top) * (bot - top + delta) / max(bot - top, 1.0)
    return x, ny - delta / 2.0


def stretch(src, rect, poly, delta):
    im = np.asarray(Image.open(src).convert("RGBA"), float)
    h, w = im.shape[:2]
    sx, sy = rect[2] / w, rect[3] / h  # 세계 px / 그림 px
    dpx = int(round(delta / sy))
    out = np.zeros((h + dpx, w, 4))
    for c in range(w):
        wx = rect[0] + (c + 0.5) * sx
        top, bot = span_at(poly, wx)
        t = int(round((top - rect[1]) / sy))
        b = int(round((bot - rect[1]) / sy))
        t, b = max(0, min(t, h - 2)), max(t + 2, min(b, h))
        out[:t, c] = im[:t, c]
        out[b + dpx :, c] = im[b:, c]
        seg = im[t:b, c]
        n = b - t + dpx
        src_y = np.linspace(0, len(seg) - 1, n)
        for ch in range(4):
            out[t : t + n, c, ch] = np.interp(src_y, np.arange(len(seg)), seg[:, ch])
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")


def main(argv):
    if len(argv) != 5:
        sys.exit(__doc__)
    rect = [float(v) for v in argv[2].split(",")]
    v = [float(t) for t in argv[3].split(",")]
    poly = list(zip(v[::2], v[1::2]))
    stretch(argv[0], rect, poly, float(argv[4])).save(argv[1], optimize=True)


if __name__ == "__main__":
    main(sys.argv[1:])
