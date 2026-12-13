"""대장 영웅급 붓 그림 자르기 (hero_fx_howto_12-13 2절): 알파로 잘라 정사각 1024(바닥 자국 512) 또는 띠 폭 1024.
--hole: 영웅 자리에서 터지는 그림은 가운데를 투명하게 (반지름 0.30→0.56 부드럽게, Codex 규칙 5 영웅 덮음).
쓰기: python tools/vfx/cut_boss_art.py <원본.png> <출력.png> square|ground|strip [--hole]"""
import sys
import numpy as np
from PIL import Image


def cut(src, dst, mode, hole=False):
    im = Image.open(src).convert("RGBA")
    a = np.asarray(im)[..., 3]
    ys, xs = np.nonzero(a > 8)
    im = im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    w, h = im.size
    if mode == "strip":
        out = im.resize((1024, max(1, round(h * 1024 / w))), Image.LANCZOS)
    else:
        s = max(w, h)
        sq = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        sq.paste(im, ((s - w) // 2, (s - h) // 2))
        n = 512 if mode == "ground" else 1024
        out = sq.resize((n, n), Image.LANCZOS)
    if hole:
        arr = np.asarray(out).astype(np.float32)
        n = arr.shape[0]
        yy, xx = np.mgrid[0:n, 0:n]
        r = np.hypot(xx - n / 2, yy - n / 2) / (n / 2)
        k = np.clip((r - 0.30) / (0.56 - 0.30), 0, 1)
        arr[..., 3] *= k * k * (3 - 2 * k)
        out = Image.fromarray(arr.astype(np.uint8), "RGBA")
    out.save(dst, optimize=True)


if __name__ == "__main__":
    cut(sys.argv[1], sys.argv[2], sys.argv[3], "--hole" in sys.argv)
