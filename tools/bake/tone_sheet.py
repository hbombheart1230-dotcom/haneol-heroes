"""구운 시트 PNG에 칙칙함 고치기 색 보정을 바로 입힌다 (원본 3D 모델이 이 PC에 없는 시트용, 12-09).

ink_post.gdshader의 tone_map과 같은 식·같은 값(bright_look.TONE)을 쓴다: 중간톤 올림 → 3단 명도(일부) →
색 있는 곳 채도 올림·그림자 색 살림. 다시 굽는 길과 달리 번짐·먹선은 이미 구워져 있어 그대로 두고,
먹선(어둡고 색 없는 화소)은 건드리지 않는다 (밝기 0.10~0.20에서 서서히 들어감).

  python tools/bake/tone_sheet.py <시트 이름>...     assets/sprites/<이름>/*.png를 덮어쓴다 (한 번만: 표시 파일 .toned)
"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
import bright_look as BL  # noqa: E402

LUM = np.array([0.299, 0.587, 0.114], dtype=np.float32)
MARK = ".toned"


def _smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def tone_map(c, tone=None):
    """c: (..., 3) float 0~1. ink_post.gdshader tone_map과 같은 식."""
    p = dict(BL.TONE)
    if tone:
        p.update(tone)
    L0 = c @ LUM
    L = np.clip(L0 + p["mid_lift"] * 4.0 * L0 * (1.0 - L0), 0.0, 1.0)
    sh = 0.18 + np.clip(L / 0.3, 0.0, 1.0) * 0.14
    bd = 0.48 + np.clip((L - 0.3) / 0.4, 0.0, 1.0) * 0.20
    hi = 0.75 + np.clip((L - 0.7) / 0.3, 0.0, 1.0) * 0.15
    T = sh + (bd - sh) * _smooth(0.24, 0.34, L)
    T = T + (hi - T) * _smooth(0.66, 0.76, L)
    T = L0 + (T - L0) * p["tone"]
    c2 = c * (T / np.maximum(L0, 0.02))[..., None]
    mx = c.max(axis=-1)
    sat = (mx - c.min(axis=-1)) / np.maximum(mx, 0.02)
    key = _smooth(0.08, 0.25, sat)
    boost = 1.0 + p["tone"] * key * (p["sat_boost"] + p["shadow_hue"] * (1.0 - _smooth(0.22, 0.42, T)))
    g = (c2 @ LUM)[..., None]
    c2 = g + (c2 - g) * boost[..., None]
    return np.clip(c2, 0.0, 1.0), L0


def tone_image(img):
    a = np.asarray(img.convert("RGBA")).astype(np.float32) / 255.0
    rgb, alpha = a[..., :3], a[..., 3]
    out, L0 = tone_map(rgb)
    w = (_smooth(0.10, 0.20, L0) * (alpha > 0.0))[..., None]  # 먹선(어둡고 무채)은 그대로
    rgb = rgb + (out - rgb) * w
    res = np.concatenate([rgb, alpha[..., None]], axis=-1)
    return Image.fromarray((np.clip(res, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8), "RGBA")


def tone_sheet(name, root="."):
    d = os.path.join(root, "assets/sprites", name)
    if os.path.exists(os.path.join(d, MARK)):
        print("skip (already toned)", name)
        return
    n = 0
    for f in sorted(os.listdir(d)):
        if f.endswith(".png"):
            p = os.path.join(d, f)
            tone_image(Image.open(p)).save(p, optimize=False)
            n += 1
    open(os.path.join(d, MARK), "w").write("tone_sheet.py %s\n" % BL.TONE)
    print("toned", name, n)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    for nm in sys.argv[1:]:
        tone_sheet(nm)
