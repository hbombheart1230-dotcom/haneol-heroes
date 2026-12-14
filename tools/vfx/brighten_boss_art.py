"""대장 영웅급 붓 그림을 '밝게': 혼불 빛깔 화소를 밝은 빛깔로 올리고, 가장 밝은 결(불꽃 등줄기)을 흰 심으로 (영웅 효과처럼).
알파는 그대로 (가운데 비운 그림은 비운 채). 먹 검정·흰 바람결은 그대로. 빨강·금색은 만들지 않는다 (빛깔 각도만 유지).

쓰기: python tools/vfx/brighten_boss_art.py <원본 폴더> <출력 폴더> [빛깔 r,g,b] [이름 ...]
  예: python tools/vfx/brighten_boss_art.py assets/vfx/enemy/waki assets/vfx/enemy/waki_bright 0.62,0.5,1.0 (푸른 보라 — 분홍 쪽이면 빨강 예고로 읽힘, Codex 12-13)
메인 12-13 (사용자 '추천'): 와키자카 보라가 어두운 바다 위에서 묻힘 → 가) 밝고 진하게 나) 흰 심.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

LIFT = 1.8       # 빛깔 화소 밝기 배율 (값 V)
CORE_LO = 0.9    # 이 분위(빛깔 화소 밝기, 올린 뒤)부터 흰 심이 섞이기 시작
CORE_HI = 0.985  # 이 분위에서 거의 흰색
CORE_MAX = 0.92  # 흰 심 최대 섞임 (완전 흰색이면 붓결이 사라짐)


def _smooth(x, lo, hi):
    t = np.clip((x - lo) / max(hi - lo, 1e-6), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def brighten(img: Image.Image, tint) -> Image.Image:
    a = np.asarray(img.convert("RGBA")).astype(np.float32) / 255.0
    rgb, alpha = a[..., :3], a[..., 3:4]
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    sat = (mx - mn) / (mx + 1e-6)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    vio = (sat > 0.25) & (b > g) & (r > g * 0.9) & (alpha[..., 0] > 0.02)
    w_vio = _smooth(sat, 0.15, 0.35) * vio  # 빛깔 화소 가중 (먹·흰 결은 0)
    tint = np.array(tint, np.float32)
    # 가) 밝고 진하게: 빛깔은 tint 쪽으로, 밝기는 LIFT배 (붓결 명암은 원래 밝기 비율로 남김)
    v = np.clip(mx * LIFT, 0.0, 1.0)
    lilac = tint[None, None, :] * (v / tint.max())[..., None]
    out = rgb * (1.0 - w_vio[..., None]) + lilac * w_vio[..., None]
    # 나) 흰 심: 올린 빛깔 화소 가운데 가장 밝은 결만 흰색 쪽으로
    if vio.any():
        vv = v[vio]
        lo, hi = np.quantile(vv, CORE_LO), np.quantile(vv, CORE_HI)
        # 붓결만 (Codex 12-13: 흰 심이 매끈한 띠처럼 보임): 둘레보다 밝은 결(털 자국)에만 심을 둔다
        lum = Image.fromarray((mx * 255).astype(np.uint8))
        blur = np.asarray(lum.filter(ImageFilter.GaussianBlur(3)), np.float32) / 255.0
        bristle = _smooth(mx - blur, 0.0, 0.06)
        core = _smooth(v, lo, hi) * w_vio * bristle * CORE_MAX
        out = out * (1.0 - core[..., None]) + core[..., None]
    res = np.concatenate([np.clip(out, 0.0, 1.0), alpha], -1)
    return Image.fromarray((res * 255.0 + 0.5).astype(np.uint8), "RGBA")


def main() -> None:
    src, dst = sys.argv[1], sys.argv[2]
    tint = [float(x) for x in (sys.argv[3] if len(sys.argv) > 3 else "0.62,0.5,1.0").split(",")]
    names = sys.argv[4:] or sorted(f[:-4] for f in os.listdir(src) if f.endswith(".png"))
    os.makedirs(dst, exist_ok=True)
    for n in names:
        im = Image.open(os.path.join(src, n + ".png"))
        brighten(im, tint).save(os.path.join(dst, n + ".png"), optimize=True)
        print("brightened", n)


if __name__ == "__main__":
    main()
