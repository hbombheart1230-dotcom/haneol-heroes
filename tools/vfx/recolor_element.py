"""대장 원소 획 다시 칠하기 (12-21 element-misc): 와키 바람 획을 밝기 따라 원소 띠로 다시 매긴다 (알파 그대로).
python tools/vfx/recolor_element.py  → assets/vfx/enemy/element/*.png
불·흙·쇠는 밝기를 뒤집어 먹 심을 밝은 심으로, 화약은 먹 연기 심 그대로 + 불꽃 주황 가장자리.
"""
from PIL import Image
import numpy as np

W = "assets/vfx/enemy/waki/wind/"
E = "assets/vfx/enemy/element/"
FIRE = [(0.0, (0.10, 0.05, 0.03)), (0.25, (0.45, 0.14, 0.04)), (0.5, (0.92, 0.42, 0.10)), (0.75, (1.0, 0.70, 0.28)), (1.0, (1.0, 0.95, 0.80))]
EARTH = [(0.0, (0.12, 0.09, 0.06)), (0.25, (0.33, 0.25, 0.16)), (0.5, (0.62, 0.49, 0.32)), (0.75, (0.80, 0.69, 0.50)), (1.0, (0.93, 0.88, 0.76))]
IRON = [(0.0, (0.06, 0.06, 0.07)), (0.3, (0.22, 0.23, 0.25)), (0.6, (0.42, 0.44, 0.47)), (0.9, (0.62, 0.64, 0.68)), (0.97, (0.80, 0.82, 0.85)), (1.0, (1.0, 1.0, 1.0))]
POWDER = [(0.0, (0.05, 0.045, 0.04)), (0.35, (0.20, 0.17, 0.15)), (0.6, (0.45, 0.38, 0.33)), (0.8, (0.95, 0.55, 0.18)), (1.0, (1.0, 0.90, 0.66))]


def make(src, dst, stops, invert):
    im = np.array(Image.open(src).convert("RGBA")).astype(float) / 255
    lum = im[..., :3].mean(-1)
    if invert:
        lum = 1 - lum
    out = np.zeros_like(im[..., :3])
    for i in range(len(stops) - 1):
        l0, c0 = stops[i]
        l1, c1 = stops[i + 1]
        m = (lum >= l0) & (lum <= l1)
        t = ((lum - l0) / (l1 - l0))[m][:, None]
        out[m] = np.array(c0) * (1 - t) + np.array(c1) * t
    Image.fromarray((np.dstack([out, im[..., 3]]) * 255).clip(0, 255).astype("uint8")).save(dst)


if __name__ == "__main__":
    make(W + "wind_stroke.png", E + "fire_stroke.png", FIRE, True)
    make(W + "wind_stroke.png", E + "earth_stroke.png", EARTH, True)
    make(W + "wind_dust.png", E + "earth_dust.png", EARTH, True)
    make(W + "wind_stroke.png", E + "iron_stroke.png", IRON, True)
    make(W + "wind_stroke.png", E + "powder_stroke.png", POWDER, False)
