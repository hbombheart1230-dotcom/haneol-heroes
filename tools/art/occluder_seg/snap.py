import numpy as np, importlib, sys
from build import poly_mask
from feat import *
sid, mod = sys.argv[1], sys.argv[2]; idx = [int(v) for v in sys.argv[3].split(",")]
C = importlib.import_module(mod)
img = Image.open(R/f"assets/backgrounds/{sid}.png").convert("RGB")
lab = rgb2lab(np.asarray(img).astype(np.float32)); chroma = np.hypot(lab[..., 1], lab[..., 2])
gray = np.pad((chroma < 14).astype(np.float32), 100)
out = {}
for i in idx:
    p = C.CFG[i]["fill"][0]
    xs = [q[0] for q in p]; ys = [q[1] for q in p]
    x0, y0, x1, y1 = min(xs)-40, min(ys)-40, max(xs)+40, max(ys)+40
    best = None
    for dx in range(-35, 36, 3):
        for dy in range(-35, 36, 3):
            m = Image.new("L", (x1-x0, y1-y0)); ImageDraw.Draw(m).polygon([(x-x0+dx, y-y0+dy) for x, y in p], fill=1)
            m = np.asarray(m) > 0
            g = gray[y0+100:y1+100, x0+100:x1+100]
            s = g[m].mean() - 0.5*g[~m].mean()
            if best is None or s > best[0]: best = (s, dx, dy, g[m].mean())
    print(i, best); out[i] = (best[1], best[2])
print('SHIFT =', out)
