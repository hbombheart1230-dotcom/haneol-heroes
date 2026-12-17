"""여러 장 효과 시트 자르기·맞추기 (12-17, FlipbookData용).

칸 출처 셋 다 받는다 → 같은 크기 칸 아틀라스 + 기준점:
- Codex image_gen 시트 (한 장에 cols x rows 칸): sheet = PNG 파일.
- 영상에서 뽑은 칸 · 3D를 구운 칸 (낱장 PNG들): sheet = 폴더 (이름 차례로) 또는 "폴더/*.png" 같은 글롭, --every N으로 N장마다 하나.
- 배경: 투명이면 그대로, 아니면 --key 색(기본 #00FF00)을 알파로 뺀다. 알파 --cut 밑(옅은 안개)은 0으로.
- 칸 고르기: --pick 0,1,2,3,5 (어긋난 칸 빼기·차례 바꾸기).
- 맞추기(--align): 칸마다 기준점을 찾아 모든 칸에서 같은 자리(--pivot)에 놓는다.
    centroid = 알파 무게 중심, left = 그림 왼끝 x + 왼쪽 1/4의 무게 중심 y (옆으로 뻗는 것: 용 목 뿌리),
    bottom = 그림 아래끝 y + 아래 1/4의 무게 중심 x (솟는 것: 물기둥 밑동), none = 칸 그대로.
- 크기: 모든 칸에 같은 배율 (칸끼리 크기 차이 = 동작이라 칸마다 늘이지 않는다). 가장 큰 칸이 잘리지 않게 자동.
- 쓰기: 아틀라스 PNG (--out), 미리보기(--preview, 바다빛 바탕), 메타 JSON(pivot·hframes·vframes) 표준출력.
쓰임: python tools/vfx/flipbook_sheet.py sheet.png --cols 3 --rows 2 --cell 256 --align left --pivot 0.12,0.6 --out assets/vfx/flipbook/x.png
"""
import argparse
import glob
import json
import os

import numpy as np
from PIL import Image


def key_out(rgba, key, tol):
    if rgba[..., 3].min() < 250:  # 이미 투명 배경
        return rgba
    d = np.abs(rgba[..., :3].astype(int) - np.array(key)).sum(axis=2)
    a = np.clip((d - tol) / float(tol), 0.0, 1.0)
    out = rgba.copy()
    out[..., 3] = (a * 255).astype(np.uint8)
    g = out[..., 1].astype(int)  # 초록 번짐 빼기
    out[..., 1] = np.minimum(g, np.maximum(out[..., 0], out[..., 2])).astype(np.uint8)
    return out


def anchor(a, mode):
    h, w = a.shape
    ys, xs = np.nonzero(a > 0)
    if len(xs) == 0 or mode == "none":
        return np.array([w * 0.5, h * 0.5])
    wsum = a.sum()
    cy = (a.sum(axis=1) * np.arange(h)).sum() / wsum
    cx = (a.sum(axis=0) * np.arange(w)).sum() / wsum
    if mode == "centroid":
        return np.array([cx, cy])
    x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
    if mode == "left":
        band = a[:, x0:x0 + max(1, (x1 - x0) // 4)]
        return np.array([x0, (band.sum(axis=1) * np.arange(h)).sum() / max(band.sum(), 1e-6)])
    if mode == "bottom":
        band = a[y1 - max(1, (y1 - y0) // 4):y1 + 1, :]
        return np.array([(band.sum(axis=0) * np.arange(w)).sum() / max(band.sum(), 1e-6), y1])
    raise SystemExit("align: centroid|left|bottom|none")


def main():
    p = argparse.ArgumentParser()
    p.add_argument("sheet")
    p.add_argument("--cols", type=int, default=3)
    p.add_argument("--rows", type=int, default=2)
    p.add_argument("--pick", default="")
    p.add_argument("--every", type=int, default=1, help="낱장 폴더에서 N장마다 하나 (영상 칸)")
    p.add_argument("--cell", type=int, default=256, help="출력 칸 한 변 px")
    p.add_argument("--align", default="centroid")
    p.add_argument("--pivot", default="0.5,0.5", help="출력 칸 안 기준점 (0~1)")
    p.add_argument("--cut", type=int, default=14, help="이 알파 밑은 0 (옅은 안개)")
    p.add_argument("--alpha-gamma", type=float, default=1.0, help="알파 ** 이 값 (2 = 반투명 번짐 띠를 부드럽게 걷음, 진한 획은 그대로)")
    p.add_argument("--key", default="00FF00")
    p.add_argument("--margin", type=float, default=0.03)
    p.add_argument("--out-cols", type=int, default=0)
    p.add_argument("--out", required=True)
    p.add_argument("--preview", default="")
    o = p.parse_args()

    key = [int(o.key[i:i + 2], 16) for i in (0, 2, 4)]

    def clean(a):
        a = key_out(a, key, 60)
        if o.alpha_gamma != 1.0:
            a[..., 3] = (255.0 * (a[..., 3] / 255.0) ** o.alpha_gamma).astype(np.uint8)
        a[..., 3] = np.where(a[..., 3] < o.cut, 0, a[..., 3])
        return a

    files = sorted(glob.glob(os.path.join(o.sheet, "*.png"))) if os.path.isdir(o.sheet) else \
        (sorted(glob.glob(o.sheet)) if any(ch_ in o.sheet for ch_ in "*?") else [])
    if files:  # 낱장 (영상 칸·3D 구운 칸): 가장 큰 크기 칸에 가운데 맞춰 넣는다
        ims = [np.array(Image.open(f).convert("RGBA")) for f in files[::max(o.every, 1)]]
        ch, cw = max(a.shape[0] for a in ims), max(a.shape[1] for a in ims)
        cells = []
        for a in ims:
            pad = np.zeros((ch, cw, 4), np.uint8)
            y, x = (ch - a.shape[0]) // 2, (cw - a.shape[1]) // 2
            pad[y:y + a.shape[0], x:x + a.shape[1]] = clean(a)
            cells.append(pad)
    else:
        src = clean(np.array(Image.open(o.sheet).convert("RGBA")))
        H, W = src.shape[:2]
        ch, cw = H // o.rows, W // o.cols
        cells = [src[r * ch:(r + 1) * ch, c * cw:(c + 1) * cw] for r in range(o.rows) for c in range(o.cols)]
    picks = [int(s) for s in o.pick.split(",")] if o.pick else list(range(len(cells)))
    cells = [cells[i] for i in picks]
    anchors = [anchor(c[..., 3].astype(float), o.align) for c in cells]

    px, py = [float(v) for v in o.pivot.split(",")]
    pv = np.array([px, py]) * o.cell
    # 한 배율: 기준점에서 그림 끝까지 거리가 출력 칸(여백 빼고)에 들어가게
    lim = o.cell * (1.0 - o.margin)
    k = o.cell / float(max(cw, ch)) * 4.0
    for c, an in zip(cells, anchors):
        ys, xs = np.nonzero(c[..., 3] > 0)
        if len(xs) == 0:
            continue
        for d, room in ((an[0] - xs.min(), pv[0] - o.cell * o.margin), (xs.max() - an[0], lim - pv[0]),
                        (an[1] - ys.min(), pv[1] - o.cell * o.margin), (ys.max() - an[1], lim - pv[1])):
            if d > 0:
                k = min(k, room / d)
    n = len(cells)
    oc = o.out_cols or n if n <= 4 else (o.out_cols or (n + 1) // 2)
    orows = (n + oc - 1) // oc
    atlas = Image.new("RGBA", (oc * o.cell, orows * o.cell), (0, 0, 0, 0))
    for i, (c, an) in enumerate(zip(cells, anchors)):
        im = Image.fromarray(c)
        im = im.resize((max(1, round(cw * k)), max(1, round(ch * k))), Image.LANCZOS)
        off = (pv - an * k).round().astype(int)
        cellim = Image.new("RGBA", (o.cell, o.cell), (0, 0, 0, 0))
        cellim.alpha_composite(im, (0, 0), (max(0, -off[0]), max(0, -off[1]))) if (off < 0).any() else cellim.alpha_composite(im, tuple(off))
        atlas.alpha_composite(cellim, ((i % oc) * o.cell, (i // oc) * o.cell))
    atlas.save(o.out, optimize=True)
    if o.preview:
        bg = Image.new("RGBA", atlas.size, (58, 128, 118, 255))
        bg.alpha_composite(atlas)
        bg.convert("RGB").save(o.preview)
    print(json.dumps({"hframes": oc, "vframes": orows, "frames": n, "pivot": [px, py], "scale": round(k, 4),
                      "cell": o.cell, "picks": picks, "out": o.out}))


if __name__ == "__main__":
    main()
