import sys, numpy as np
from scipy import ndimage as ndi
from sklearn.ensemble import RandomForestClassifier
from feat import *
S = 0.5
for sid in (sys.argv[1:] or IDS):
    img, br, circ, boxes, sx, sy = load(sid)
    F, lab = features(img, S)
    h, w, nf = F.shape
    poly = walk_poly(sid, br, sx, sy)
    wm = Image.new("L", (w, h), 0); ImageDraw.Draw(wm).polygon([(x*S, y*S) for x, y in poly], fill=255)
    walk = np.asarray(wm) > 0
    yy, xx = np.mgrid[0:h, 0:w]
    excl = np.zeros((h, w), bool); pos = np.zeros((h, w), bool)
    for (cx, cy, r) in circ:
        d2 = (xx - cx*S)**2 + (yy - cy*S)**2
        excl |= d2 < (1.4*r*S)**2
        excl |= (np.abs(xx - cx*S) < 1.3*r*S) & (yy < cy*S) & (yy > (cy - 4*r)*S)
        pos |= d2 < (0.5*r*S)**2
    for (x0, y0, x1, y1) in boxes: excl[int(y0*S):int(y1*S), int(x0*S):int(x1*S)] = True
    neg = walk & ~excl
    bs = F[..., 5]  # b* smoothed sigma 6
    if sid == "hansan_1592": neg |= ~walk & (bs < -1)
    if sid == "manchuria_395":
        neg |= (yy < 175) & (bs < 3); neg[0:130, 420:685] = True
    pos &= ~neg
    rng = np.random.default_rng(0)
    X = F.reshape(-1, nf)
    ni = rng.choice(np.flatnonzero(neg.ravel()), 30000, replace=False)
    pi = np.flatnonzero(pos.ravel()); pi = rng.choice(pi, min(30000, len(pi)), replace=False)
    clf = RandomForestClassifier(60, min_samples_leaf=20, n_jobs=-1, random_state=0)
    clf.fit(np.r_[X[ni], X[pi]], np.r_[np.zeros(len(ni)), np.ones(len(pi))])
    P = clf.predict_proba(X)[:, 1].reshape(h, w).astype(np.float32)
    np.save(OUT/f"P_{sid}.npy", P)
    fi = [0, 1, 2, 6, 8]
    clf2 = RandomForestClassifier(60, min_samples_leaf=20, n_jobs=-1, random_state=0)
    clf2.fit(np.r_[X[ni][:, fi], X[pi][:, fi]], np.r_[np.zeros(len(ni)), np.ones(len(pi))])
    np.save(OUT/f"Pf_{sid}.npy", clf2.predict_proba(X[:, fi])[:, 1].reshape(h, w).astype(np.float32))
    m = Image.fromarray((P*255).astype(np.uint8)).resize((512, 768), Image.BILINEAR)
    m.save(OUT/f"rawP_{sid}.png")
    o = overlay(img, m, boxes, circ, scale=700/3072); ImageDraw.Draw(o).polygon([(x*700/3072, y*700/3072) for x, y in poly], outline=(255,255,0))
    o.save(OUT/f"v2_{sid}.png"); print(sid, neg.sum(), pos.sum())
