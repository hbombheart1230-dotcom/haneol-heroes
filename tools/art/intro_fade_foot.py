"""등장 초상의 곧은 아랫단을 먹이 번지다 끊긴 끝으로 (37): 몸이 한 줄에서 툭 끝나는 그림만 (다른 초상은 이미 안개처럼 옅어진다).

  python tools/art/intro_fade_foot.py boss_general=905 four_garrisons_chief=925 myeong_inferno=802

숫자 = 곧은 끝의 줄 (px, 1024 기준). 그 위 DEEP px 안에서 가닥마다 다른 높이로 짙은 먹이 되다 사라진다. 색·투명도만 만진다. 원본에 한 번만 돌린다 (또 돌리면 더 짧아진다).
"""
import sys

import numpy as np
from PIL import Image

DEEP = 210


def wave(n, span, rng):
    """span px마다 하나씩 뽑은 값을 부드럽게 이은 줄 (0~1)."""
    k = rng.random(n // span + 3)
    x = np.arange(n) / span
    i = x.astype(int)
    t = x - i
    t = t * t * (3 - 2 * t)
    return k[i] * (1 - t) + k[i + 1] * t


def fade(name, line):
    p = "assets/ui/boss_intro/%s.png" % name
    im = np.asarray(Image.open(p).convert("RGBA")).astype(float)
    h, w = im.shape[:2]
    rng = np.random.default_rng(sum(map(ord, name)))
    # 가닥이 끊기는 줄: 큰 굴곡 + 작은 굴곡 + 붓털
    end = line - DEEP * (0.02 + 0.5 * wave(w, 170, rng) + 0.2 * wave(w, 46, rng) + 0.1 * wave(w, 5, rng))
    y = np.arange(h)[:, None]
    # 물기 얼룩: 끝이 매끈한 줄이 되지 않게 자리마다 조금씩 이르거나 늦게
    blot = sum(np.outer(wave(h, s, rng) - 0.5, wave(w, s * 2, rng) * 2.0) * g for s, g in ((60, 50.0), (17, 22.0)))
    near = np.clip((end[None, :] + blot - y) / 95.0, 0, 1)
    near = near * near * (3 - 2 * near)
    ink = np.clip((end[None, :] + blot - y) / 190.0, 0, 1)
    top = line - DEEP * 1.7  # 이 위(얼굴·가슴)는 건드리지 않는다
    k = np.clip((y - top) / 90.0, 0, 1)
    out = im.copy()
    dark = 1 - k * (1 - (0.22 + 0.78 * ink))
    out[..., :3] = im[..., :3] * dark[..., None]
    out[..., 3] = im[..., 3] * (1 - k * (1 - near))
    out[line - 4:, :, 3] = 0
    Image.fromarray(np.clip(out + 0.5, 0, 255).astype(np.uint8), "RGBA").save(p, optimize=True)


for a in sys.argv[1:]:
    n, v = a.split("=")
    fade(n, int(v))
