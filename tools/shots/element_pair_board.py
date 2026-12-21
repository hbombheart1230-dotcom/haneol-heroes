#!/usr/bin/env python3
"""같은 칸 전후 판 (12-21 북방 원소 마무리): boss_fx_board.gd를 HH_BOARD_CLIP=1로 지금(0)·새로(1) 두 번 찍은 clip<n>/을
33ms 칸마다 짝지어 한 장으로 — 줄 짝마다 위 = 지금, 아래 = 새로. 칸 이름 = 친 순간 기준 ms (음수 = 예고).

python3 tools/shots/element_pair_board.py <지금 out> <새로 out> <기술 번호> <결과.png> [--pre 4] [--post 1.2] [--cols 10]
  [--crop x0,y0,x1,y1 (540x960 화면 기준)] [--scale 0.42]
친 순간 = clip<n>/hit.txt (60/초 칸 번호, 장 k = 칸 2k). 칸 이름 = (2k - 친 칸) × 16.7ms — 지금·새로가 같은 칸이면 같은 순간.
"""
import argparse
import os

from PIL import Image, ImageDraw

FRAME_MS = 1000.0 / 60.0


def frames(d):
    return sorted(f for f in os.listdir(d) if f.endswith(".png"))  # f0000.png …


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("old")
    ap.add_argument("new")
    ap.add_argument("move", type=int)
    ap.add_argument("out")
    ap.add_argument("--pre", type=int, default=4)
    ap.add_argument("--post", type=float, default=1.2)
    ap.add_argument("--cols", type=int, default=10)
    ap.add_argument("--crop", default="30,90,510,690")
    ap.add_argument("--scale", type=float, default=0.42)
    a = ap.parse_args()
    crop = tuple(int(v) for v in a.crop.split(","))
    od = os.path.join(a.old, "clip%d" % a.move)
    nd = os.path.join(a.new, "clip%d" % a.move)
    of, nf = frames(od), frames(nd)
    if len(of) != len(nf):
        print("WARN 장 수 다름", len(of), len(nf))
    call = int(open(os.path.join(od, "hit.txt")).read())
    if call != int(open(os.path.join(nd, "hit.txt")).read()):
        print("WARN 친 칸 다름 (같은 순간이 아님)")
    hit = (call + 1) // 2
    first = max(hit - a.pre, 0)
    last = min(hit + int(round(a.post * 30.0)), len(of) - 1, len(nf) - 1)
    idx = list(range(first, last + 1))
    cw = int((crop[2] - crop[0]) * a.scale)
    ch = int((crop[3] - crop[1]) * a.scale)
    lab = 16
    chunks = [idx[i:i + a.cols] for i in range(0, len(idx), a.cols)]
    W = a.cols * cw + 60
    H = len(chunks) * (2 * ch + lab + 6)
    board = Image.new("RGB", (W, H), (18, 18, 20))
    dr = ImageDraw.Draw(board)
    y = 0
    for ck in chunks:
        dr.text((4, y + lab + ch // 2), "now", fill=(230, 230, 230))
        dr.text((4, y + lab + ch + ch // 2), "new", fill=(150, 220, 255))
        for c, i in enumerate(ck):
            x = 60 + c * cw
            ms = (2 * i - call) * FRAME_MS
            dr.text((x + 4, y + 2), "%+dms" % round(ms), fill=(255, 220, 120) if i >= hit else (180, 180, 180))
            for r, (d, fl) in enumerate(((od, of), (nd, nf))):
                im = Image.open(os.path.join(d, fl[i])).convert("RGB").crop(crop).resize((cw, ch))
                board.paste(im, (x, y + lab + r * ch))
        y += 2 * ch + lab + 6
    os.makedirs(os.path.dirname(a.out) or ".", exist_ok=True)
    board.quantize(256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(a.out, optimize=True)  # 저장소 무게 (칸 비교엔 충분)
    print(a.out, "hit", hit, "cells", len(idx))


if __name__ == "__main__":
    main()
