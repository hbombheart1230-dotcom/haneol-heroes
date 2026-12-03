# gridview.py sid mask outname idx,... [x0,y0,x1,y1 custom region]
import sys
from common import *
from PIL import ImageFont
sid, mp, name = sys.argv[1:4]
img, br, circ, boxes, sx, sy = load(sid)
m = Image.open(mp).convert("L") if mp != "none" else Image.new("L", (8, 8), 0)
ov = overlay(img, m, [], [])
font = ImageFont.load_default(13)
import os
def tile(reg, label, b=None, c=None, H=int(os.environ.get("TH", 560))):
    x0, y0, x1, y1 = [int(v) for v in reg]
    x0, y0 = max(0, x0), max(0, y0); x1, y1 = min(img.width, x1), min(img.height, y1)
    s = H / (y1 - y0)
    out = []
    for src in ((img,) if mp == 'none' else (img, ov)):
        t = src.crop((x0, y0, x1, y1)).resize((int((x1-x0)*s), H), Image.LANCZOS)
        d = ImageDraw.Draw(t)
        step = 10 if (y1-y0) <= 220 else (20 if (y1-y0) < 500 else 50); lab_all = (y1-y0) <= 220
        for gx in range((x0//step+1)*step, x1, step):
            X = (gx-x0)*s; big = gx % (step*5) == 0
            d.line((X, 0, X, H), fill=(255, 255, 255) if big else (90, 200, 255), width=1)
            if big or (lab_all and gx % 20 == 0): d.text((X+2, 2 + 12*((gx//20) % 2)), str(gx), fill=(255, 255, 0), font=font)
        for gy in range((y0//step+1)*step, y1, step):
            Y = (gy-y0)*s; big = gy % (step*5) == 0
            d.line((0, Y, t.width, Y), fill=(255, 255, 255) if big else (90, 200, 255), width=1)
            if big or (lab_all and gy % 20 == 0): d.text((2, Y+2), str(gy), fill=(255, 255, 0), font=font)
        if b: d.rectangle([(b[0]-x0)*s, (b[1]-y0)*s, (b[2]-x0)*s, (b[3]-y0)*s], outline=(0, 255, 0), width=2)
        if c: d.ellipse([(c[0]-c[2]-x0)*s, (c[1]-c[2]-y0)*s, (c[0]+c[2]-x0)*s, (c[1]+c[2]-y0)*s], outline=(255, 120, 0), width=2)
        out.append(t)
    T = Image.new("RGB", (out[0].width*len(out)+6, H+18), (20, 20, 20))
    for k, o in enumerate(out): T.paste(o, (k*(out[0].width+6), 18))
    ImageDraw.Draw(T).text((4, 2), label, fill=(255, 255, 0), font=font)
    return T
tiles = []
for a in sys.argv[4].split(";"):
    if "," in a and len(a.split(",")) == 4:
        tiles.append(tile([float(v) for v in a.split(",")], a))
    else:
        i = int(a); b = boxes[i]; c = circ[i]; pad = 50
        tiles.append(tile((b[0]-pad, b[1]-pad, b[2]+pad, max(b[3], c[1]+1.2*c[2])+pad), f"box {i}", b, c))
rows, cur, cw = [], [], 0
for t in tiles:
    if cur and cw + t.width > 1600: rows.append(cur); cur, cw = [], 0
    cur.append(t); cw += t.width + 10
rows.append(cur)
G = Image.new("RGB", (max(sum(t.width+10 for t in r) for r in rows), sum(max(t.height for t in r) for r in rows)))
y = 0
for r in rows:
    x = 0
    for t in r: G.paste(t, (x, y)); x += t.width + 10
    y += max(t.height for t in r)
G.save(OUT/name); print(G.size)
