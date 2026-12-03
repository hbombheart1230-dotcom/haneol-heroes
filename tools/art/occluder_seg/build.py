import sys, importlib, json, numpy as np
from scipy import ndimage as ndi
from common import *
S = 0.5
def poly_mask(polys, w, h, scale):
    m = Image.new("L", (w, h), 0); d = ImageDraw.Draw(m)
    for p in polys: d.polygon([(x*scale, y*scale) for x, y in p], fill=255)
    return np.asarray(m) > 0
def build(sid, cfg_mod):
    C = importlib.import_module(cfg_mod)
    img, br, circ, boxes, sx, sy = load(sid)
    W, H = img.size
    P = np.load(OUT/f"P_{sid}.npy"); h, w = P.shape
    Ps = ndi.gaussian_filter(P, 1.5)
    Pf = ndi.gaussian_filter(np.load(OUT/f"Pf_{sid}.npy"), 1.0)
    yy, xx = np.mgrid[0:h, 0:w]
    full = np.zeros((h, w), np.float32)
    out_boxes = []; report = []
    for i, ((bx0, by0, bx1, by1), (cx, cy, r)) in enumerate(zip(boxes, circ)):
        c = C.CFG.get(i, {"cls": True})
        if c.get("drop"): report.append((i, "drop")); continue
        base = c.get("base", by1)
        obj = np.zeros((h, w), bool)
        if c.get("fill"): obj |= poly_mask(c["fill"], w, h, S)
        if c.get("cls"):
            roi = poly_mask([c["roi"]], w, h, S) if c.get("roi") else np.zeros((h, w), bool)
            if not c.get("roi"):
                roi[max(0, int(by0*S)):int(base*S), max(0, int(bx0*S)):int(bx1*S)] = True
            roi[int(base*S)+1:, :] = False
            b = (Ps > c.get("thr", 0.5)) & roi
            b = ndi.binary_opening(b, iterations=2)
            lab, n = ndi.label(b)
            core = ((xx - cx*S)**2 + (yy - cy*S)**2) < (0.7*r*S)**2
            if c.get("seed"): core = poly_mask([c["seed"]], w, h, S)
            minsz = c.get("minsz", 1e9)
            ids = [k for k in range(1, n+1) if (core & (lab == k)).sum() > 0.03*max(1, core.sum()) or (lab == k).sum() > minsz]
            o = np.isin(lab, ids)
            o = (ndi.binary_closing(o, iterations=c.get("close", 3)) if c.get("close", 3) else o) & roi
            o = ndi.binary_fill_holes(o)
            if c.get("erode", 1): o = ndi.binary_erosion(o, iterations=c.get("erode", 1))
            if c.get("fine", 0.45): o &= ndi.binary_closing(Pf > c.get("fine", 0.45), iterations=2)
            o = ndi.binary_opening(o, iterations=1)
            obj |= o
        if c.get("cut"): obj &= ~poly_mask(c["cut"], w, h, S)
        if obj.sum() < 20: report.append((i, "empty")); continue
        full = np.maximum(full, obj)
        ys, xs = np.nonzero(obj)
        nb = (int(xs.min()/S) - 6, int(ys.min()/S) - 6, int(xs.max()/S) + 7, int(base))
        nb = (max(0, nb[0]), max(0, nb[1]), min(W, nb[2]), nb[3])
        out_boxes.append(nb); report.append((i, nb))
    m = Image.fromarray((full*255).astype(np.uint8)).resize((512, 768), Image.BILINEAR)
    m = Image.fromarray(ndi.gaussian_filter(np.asarray(m).astype(np.float32), 0.7).clip(0, 255).astype(np.uint8))
    m.save(OUT/f"mask_{sid}.png")
    json.dump({"boxes": out_boxes}, open(OUT/f"boxes_{sid}.json", "w"))
    o = overlay(img, m, out_boxes, [])
    o.resize((int(W*700/H), 700), Image.LANCZOS).save(OUT/f"final_{sid}.png")
    for rr in report: print(rr)
if __name__ == "__main__":
    build(sys.argv[1], sys.argv[2])
