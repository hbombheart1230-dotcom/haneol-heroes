"""소품 그림(Codex 등 채색 그림)을 게임 바닥에 어우러지게 수묵 처리 (사용자 2026-12-04 목책 "좀 수묵 처리해서 배경과 어우러지게").

  python -I tools/art/ink_prop.py <원본.png> <결과.png> [높이px]

- 기술 그림 수묵 톤(tools/vfx/ink_tone.py tone: 채도 낮춤·어두운 곳 먹·가장자리 먹선·하이라이트 한지색)을 그대로 쓰고,
- 더 낮춘 채도(SAT_KEEP)로 바닥 흙색에 가깝게, 종이 결(GRAIN)을 곱하고,
- 바깥에 옅은 먹 번짐(BLEED: 흐린 알파를 먹색으로 깔고 가장자리를 붓처럼 흔듦)을 둘러 바닥에 스며 보이게 한다.
- 목책인 건 읽히게: 밝기 대비는 남긴다 (나무 밝은 면은 한지색 쪽).
같은 원본이면 늘 같은 결과 (잡음 씨앗 고정).
"""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "vfx"))
from ink_tone import INK, PAPER, tone  # noqa: E402

TONE_MIX = 0.55   # 수묵 톤(tone)과 원래 색을 섞는 비율 (tone만 쓰면 돌처럼 회색, 2026-12-04 미리보기)
SAT_KEEP = 0.85   # 섞은 뒤 채도
SEPIA = np.array([1.0, 0.84, 0.64], dtype=np.float32)  # 바닥 흙·옹기 쪽 따뜻한 먹빛
SEPIA_MIX = 0.2
GRAIN = 0.10      # 종이 결 세기 (곱하기)
BLEED_PX = 7      # 바깥 먹 번짐 폭 (결과 크기 기준 px)
BLEED_ALPHA = 0.38
SEED = 20261204


def ink_prop(img: Image.Image, height: int = 0) -> Image.Image:
    img = img.convert("RGBA")
    if height:
        k = height / img.size[1]
        img = img.resize((max(1, round(img.size[0] * k)), height), Image.LANCZOS)
    pad = BLEED_PX * 2
    big = Image.new("RGBA", (img.size[0] + pad * 2, img.size[1] + pad * 2), (0, 0, 0, 0))
    big.alpha_composite(img, (pad, pad))
    t = np.asarray(tone(big)).astype(np.float32) / 255.0
    o = np.asarray(big).astype(np.float32) / 255.0
    rgb, al = t[..., :3] * TONE_MIX + o[..., :3] * 0.92 * (1.0 - TONE_MIX), t[..., 3]
    lum = (rgb * np.array([0.299, 0.587, 0.114], dtype=np.float32)).sum(-1, keepdims=True)
    rgb = lum + (rgb - lum) * SAT_KEEP
    rgb = rgb * (1.0 - SEPIA_MIX) + lum * SEPIA * SEPIA_MIX
    rng = np.random.default_rng(SEED)
    noise = rng.random(al.shape).astype(np.float32)
    grain = np.asarray(Image.fromarray((noise * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))).astype(np.float32) / 255.0
    rgb = rgb * (1.0 - GRAIN * (grain[..., None] - 0.5) * 2.0)
    # 바깥 먹 번짐: 넓힌 알파를 흐리게, 잡음으로 붓 가장자리처럼 흔들어 먹색으로 깐다 (몸 안쪽은 원래 그림)
    a8 = Image.fromarray((al * 255).astype(np.uint8))
    wide = np.asarray(a8.filter(ImageFilter.MaxFilter(BLEED_PX | 1)).filter(ImageFilter.GaussianBlur(BLEED_PX * 0.6))).astype(np.float32) / 255.0
    rough = np.asarray(Image.fromarray((noise * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.5))).astype(np.float32) / 255.0
    bleed = np.clip(wide * (0.6 + 0.8 * rough), 0, 1) * BLEED_ALPHA
    out_a = al + bleed * (1.0 - al)
    out_rgb = (rgb * al[..., None] + INK * (bleed * (1.0 - al))[..., None]) / np.maximum(out_a[..., None], 1e-4)
    out = np.dstack([np.clip(out_rgb, 0, 1), np.clip(out_a, 0, 1)])
    res = Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA")
    return res.crop(res.getbbox())


if __name__ == "__main__":
    src, dst = sys.argv[1], sys.argv[2]
    h = int(sys.argv[3]) if len(sys.argv) > 3 else 0
    ink_prop(Image.open(src), h).save(dst, optimize=True)
    print("ok", dst)
