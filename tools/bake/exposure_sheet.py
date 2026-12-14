"""구운 시트 노출 맞추기 (12-10 사용자 '신라구원 적들 허옇게 떴다'): 칙칙함 고치기(tone)가 이미 원화 밝기였던 시트까지 올려
허옇게 뜬 것을 굽기 빛 쪽에서만 되돌린다. 색은 다시 칠하지 않는다.

밝기에 감마(L' = L^g)를 걸고 RGB를 밝기 비로 곱한다 — 색상·HSV 채도 그대로, 흰 쪽·검은 쪽 끝은 덜 움직인다.
먹선(밝기 0.1 아래)과 알파는 그대로. 시트 평균 밝기(알파 > 0.5)가 factor배가 되게 g를 이분법으로 찾는다.
폴더에 .exposed 표시 (한 번만; 다시 하려면 git에서 PNG를 되돌린 뒤).

  python tools/bake/exposure_sheet.py <시트 이름>=<배율> ...     예: silla_wae_soldier=0.75
  python tools/bake/exposure_sheet.py <시트 이름>=g:<감마> ...   감마 바로 (1보다 작으면 밝게)
"""
import json
import os
import sys

import numpy as np
from PIL import Image

MARK = ".exposed"
W = np.array([0.299, 0.587, 0.114])


def _smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def _apply(rgb, g):
    L0 = rgb @ W
    L = np.power(np.clip(L0, 1e-6, 1.0), g)
    k = _smooth(0.08, 0.18, L0)  # 먹선 보호
    L = L0 + (L - L0) * k
    out = rgb * (L / np.maximum(L0, 1e-6))[..., None]
    return np.clip(out, 0.0, 1.0)


def _gamma_for(imgs, factor):
    px = np.concatenate([a[..., :3][a[..., 3] > 0.5] for a in imgs])
    base = (px @ W).mean()
    lo, hi = 0.3, 3.0
    for _ in range(30):
        mid = (lo + hi) / 2
        if (_apply(px, mid) @ W).mean() > base * factor:
            lo = mid
        else:
            hi = mid
    return (lo + hi) / 2, base


def expose_gamma(name, g, root="."):
    """감마를 바로 준다 (후보 비교용, 1보다 작으면 밝게). 표시 파일에 감마를 남긴다."""
    d = os.path.join(root, "assets", "sprites", name)
    files = sorted(f for f in os.listdir(d) if f.endswith(".png"))
    for f in files:
        a = np.asarray(Image.open(os.path.join(d, f)).convert("RGBA")).astype(np.float64) / 255.0
        out = a.copy()
        out[..., :3] = _apply(a[..., :3], g)
        Image.fromarray(np.round(out * 255.0).astype(np.uint8), "RGBA").save(os.path.join(d, f))
    with open(os.path.join(d, MARK), "w", newline="\n") as fh:
        fh.write(json.dumps({"gamma": round(g, 4)}) + "\n")


def gamma_for_factor(name, factor, root="."):
    d = os.path.join(root, "assets", "sprites", name)
    a = np.asarray(Image.open(os.path.join(d, "idle.png")).convert("RGBA")).astype(np.float64) / 255.0
    return _gamma_for([a], factor)[0]


def expose(name, factor, root="."):
    d = os.path.join(root, "assets", "sprites", name)
    if os.path.exists(os.path.join(d, MARK)):
        print("skip (already exposed)", name)
        return
    files = sorted(f for f in os.listdir(d) if f.endswith(".png"))
    imgs = [np.asarray(Image.open(os.path.join(d, f)).convert("RGBA")).astype(np.float64) / 255.0 for f in files]
    g, base = _gamma_for(imgs[:1], factor)  # 쉬기 시트로 g를 정하고 모든 동작에 같은 g
    for f, a in zip(files, imgs):
        out = a.copy()
        out[..., :3] = _apply(a[..., :3], g)
        Image.fromarray(np.round(out * 255.0).astype(np.uint8), "RGBA").save(os.path.join(d, f))
    with open(os.path.join(d, MARK), "w", newline="\n") as fh:
        fh.write(json.dumps({"factor": factor, "gamma": round(g, 4), "base_L": round(base, 4)}) + "\n")
    print("exposed %s factor %.3f gamma %.3f (L %.3f)" % (name, factor, g, base))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    for arg in sys.argv[1:]:
        n, f = arg.split("=")
        if f.startswith("g:"):
            expose_gamma(n, float(f[2:]))
        else:
            expose(n, float(f))
