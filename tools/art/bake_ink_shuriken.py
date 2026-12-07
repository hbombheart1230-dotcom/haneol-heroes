"""명량 해골 자객 표창 그림을 절차적으로 굽는다 (외부 이미지 없음, 적 다양화 4묶음 12-08).

  python tools/art/bake_ink_shuriken.py
만드는 것 (assets/vfx/):
  ink_shuriken.png  96x40  네 날 쇠 표창 (가운데 구멍, 날마다 밝은 윗면) + 뒤로 짧게 흩어지는 먹 꼬리 획.
                           오른쪽이 날아가는 쪽, 표창 가운데가 (76, 20). ShotLookData.art로 쓴다.
같은 씨앗이라 다시 구워도 같다. 가장자리는 갈필처럼 거칠게 (기본 도형 금지 12-02: 매끈한 별이 아니라 붓 결).
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets/vfx")
rng = np.random.default_rng(20261208)

S = 4
W, H = 96, 40
CX, CY = 76, 20


def P(x, y):
    return (x * S, y * S)


def blade(d, ang, r_out, r_in, fill, lit):
    """날 하나: 가운데에서 바깥 끝으로 휘어진 잎 모양 (바람개비처럼 한쪽으로 살짝 굽음)."""
    a0 = ang
    tip = (CX + math.cos(a0) * r_out, CY + math.sin(a0) * r_out)
    l = (CX + math.cos(a0 - 0.62) * r_in, CY + math.sin(a0 - 0.62) * r_in)
    r = (CX + math.cos(a0 + 0.62) * r_in, CY + math.sin(a0 + 0.62) * r_in)
    mid = (CX + math.cos(a0 + 0.18) * r_out * 0.55, CY + math.sin(a0 + 0.18) * r_out * 0.55)
    d.polygon([P(*l), P(*mid), P(*tip), P(*r), P(CX, CY)], fill=fill)
    if lit:  # 윗면 쇠빛: 날 한쪽 반만
        d.polygon([P(*l), P(*mid), P(*tip), P(CX, CY)], fill=(150, 156, 172, 255))


def make() -> None:
    im = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # 먹 꼬리: 표창 뒤(왼쪽)로 가늘어지는 획 셋 (돌며 날아가는 결)
    for k, (dy, ln, th, al) in enumerate(((0.0, 64, 3.4, 150), (-5.5, 44, 1.8, 110), (5.0, 38, 1.6, 100))):
        x1 = CX - 8
        x0 = x1 - ln
        pts = [P(x0, CY + dy * 0.6), P(x1, CY + dy - th), P(x1, CY + dy + th)]
        d.polygon(pts, fill=(24, 22, 28, al))
    for x, y, r in ((CX - 62, CY - 3, 1.2), (CX - 50, CY + 6, 1.0), (CX - 70, CY + 2, 0.9)):
        d.ellipse([P(x - r, y - r), P(x + r, y + r)], fill=(24, 22, 28, 150))
    # 네 날: 먹 테두리(조금 크게) → 쇠 몸 → 윗면 빛
    for i in range(4):
        blade(d, math.pi * 0.5 * i + 0.3, 17.5, 6.2, (14, 12, 16, 255), False)
    for i in range(4):
        blade(d, math.pi * 0.5 * i + 0.3, 15.5, 5.0, (52, 54, 64, 255), True)
    # 가운데 구멍 (먹)
    d.ellipse([P(CX - 2.6, CY - 2.6), P(CX + 2.6, CY + 2.6)], fill=(10, 9, 12, 255))
    im = im.resize((W, H), Image.LANCZOS)
    a = np.asarray(im).astype(np.float64) / 255.0
    # 갈필: 알파에 잔 결 빈틈 (가장자리일수록 많이) — 매끈한 도형으로 안 보이게
    alpha = a[..., 3]
    edge = np.clip(1.0 - np.abs(alpha - 0.5) * 2.0, 0, 1)
    grain = rng.uniform(0, 1, alpha.shape)
    alpha = np.clip(alpha - edge * (grain * 0.55), 0, 1)
    a[..., 3] = alpha
    Image.fromarray((a * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, "ink_shuriken.png"), optimize=True)


if __name__ == "__main__":
    make()
    print("구움: assets/vfx/ink_shuriken.png")
