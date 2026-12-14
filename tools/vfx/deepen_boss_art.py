"""대장 영웅급 그림 무겁게 (묵직함 우선, 사용자 12-14): 흰빛·밝은 화소를 대장 색 쪽 짙은 쪽으로 눌러 흰 덮임을 줄인다. 알파 그대로.
ink_tone.py는 흰 곳을 한지색(따뜻한 쪽)으로 미는데 얼음·물 빛 대장에는 안 맞아서 따로 둔다 (Codex 12-14 모용희 '흰빛 줄이기').
쓰기: python tools/vfx/deepen_boss_art.py <그림.png...> --tint r,g,b [--cap 0.72]
"""
import sys

import numpy as np
from PIL import Image


def deepen(path, tint, cap):
    im = Image.open(path).convert("RGBA")
    a = np.asarray(im).astype(np.float32) / 255
    rgb = a[..., :3]
    v = rgb.max(-1, keepdims=True)
    s = (v - rgb.min(-1, keepdims=True)) / np.maximum(v, 1e-6)
    k = np.clip((v - cap) / (1 - cap), 0, 1) * np.clip(1 - s * 1.5, 0, 1)  # 밝고 하얀 곳만
    target = np.array(tint, np.float32) * cap
    rgb = rgb * (1 - k) + target * k
    a[..., :3] = np.clip(rgb, 0, 1)
    Image.fromarray((a * 255).astype(np.uint8), "RGBA").save(path, optimize=True)


if __name__ == "__main__":
    args = sys.argv[1:]
    tint = [float(x) for x in args[args.index("--tint") + 1].split(",")]
    cap = float(args[args.index("--cap") + 1]) if "--cap" in args else 0.72
    for p in [x for x in args if x.endswith(".png")]:
        deepen(p, tint, cap)
