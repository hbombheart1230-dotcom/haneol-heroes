"""초충도 풀 그림의 곧게 잘린 변을 마른 붓처럼 들쭉날쭉 걷는다 (38: 싸움 화면에서 밑동이 자로 자른 듯 보였다).

병풍에서 상자로 오려 온 그림이라(cut_chochungdo.py) 상자에 걸린 풀과 흙이 곧은 선으로 끝난다. 새로 그리지 않고 투명도만 깎는다:
색, 그림 크기, 자리, 막는 원은 그대로. 상자에 안 걸린 자리는 손대지 않는다. 같은 그림에 두 번 돌리면 더 깎이니 다시 자른 뒤 한 번만.
python tools/art/fade_cut_edges.py [입력 폴더] [출력 폴더]
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import binary_dilation as grow, label

DIR = "assets/props/chochungdo"
NAMES = ["cockscomb", "cucumber", "daylily", "eggplant", "orange_flower", "poppy", "smartweed", "watermelon"]
SHALLOW, DEEP = 2.0, 17.0  # 걷는 깊이 (px, 그림 한 변 300 기준)
SOFT = 9.0  # 털 끝이 스미는 폭
CRUMB = 130  # 이보다 작은 부스러기 (px 수)
REACH = 14  # 잘린 자리 옆으로 이어 걷는 폭


def smooth(v: np.ndarray, n: float) -> np.ndarray:
    k = np.exp(-0.5 * (np.arange(-int(n * 3), int(n * 3) + 1) / n) ** 2)
    pad = len(k) // 2
    return np.convolve(np.pad(v, pad, mode="edge"), k / k.sum(), "valid")


def ragged(n: int, rng) -> np.ndarray:
    """붓털 자리마다의 깊이: 넓은 굴곡 + 가는 털."""
    def noise(width: float) -> np.ndarray:
        v = smooth(rng.standard_normal(n), width)
        return (v - v.mean()) / (v.std() + 1e-6)
    v = 0.5 + 0.26 * noise(11.0) + 0.13 * noise(1.6)
    return SHALLOW + (DEEP - SHALLOW) * np.clip(v, 0.0, 1.0)


def fade_top(al: np.ndarray, rng) -> np.ndarray:
    """윗변(0번 줄)에서 잘린 자리만 걷는다."""
    h, w = al.shape
    hit = (al[:3].max(axis=0) > 0.45).astype(float)
    # 가는 줄기 끝 하나는 잘려도 안 보인다: 이어진 폭 8px부터
    run = np.convolve(hit, np.ones(9) / 9, "same") > 0.8
    near = np.clip(np.convolve(run.astype(float), np.ones(2 * REACH + 1), "same"), 0, 1)
    depth = ragged(w, rng) * smooth(near, 4.0)
    y = np.arange(h)[:, None] + 0.5
    k = np.clip((y - depth[None, :] + SOFT * 0.5) / SOFT, 0, 1)
    k = np.where(depth[None, :] < 0.5, 1.0, k * k * (3 - 2 * k))
    return al * k


def crumbs(before: np.ndarray, after: np.ndarray) -> np.ndarray:
    """걷고 나서 부스러기만 남은 것 (상자에 반쯤 걸린 나비 끝)은 마저 지운다."""
    seen, n = label(after > 0.08)
    for i in range(1, n + 1):
        part = seen == i
        if part.sum() < CRUMB and (before - after)[grow(part, iterations=4)].max() > 0.3:
            after = np.where(part, 0.0, after)
    return after


def fade(img: Image.Image, seed: int) -> Image.Image:
    a = np.asarray(img.convert("RGBA")).copy()
    al = a[..., 3] / 255.0
    rng = np.random.default_rng(seed)
    for turn in range(4):  # 위, 오른쪽, 아래, 왼쪽을 차례로 윗변으로 돌려서
        al = np.rot90(fade_top(np.rot90(al, turn), rng), -turn)
    al = crumbs(a[..., 3] / 255.0, al)
    a[..., 3] = np.round(al * 255).astype(np.uint8)
    return Image.fromarray(a)


def main(src: str = DIR, out: str = DIR) -> None:
    for i, name in enumerate(NAMES):
        f = "screen_%s.png" % name
        fade(Image.open(os.path.join(src, f)), 38 + i).save(os.path.join(out, f), optimize=True)
        print("fade", f)


if __name__ == "__main__":
    main(*sys.argv[1:])
