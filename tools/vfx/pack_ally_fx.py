"""아군 전장 사건 모습 그림 (코덱스 image_gen 붓 그림 4장 + 저장소 붓 그림 2장)을 한 장의 아틀라스로 담는다 (12-13, 안 C 1단계).

  python tools/vfx/pack_ally_fx.py <원본 폴더>
원본 폴더 안: a_ship/a_ship.png · a_riders · a_rocket · a_smoke (build/ally_fx/out/, 부탁 글은 build/ally_fx/prompts/).
결과: assets/vfx/ally/ally_fx.png (1024 × 1024) + 원본 사본 assets/concept/vfx_src/ally/*.png.
칸 자리는 REGIONS (data/vfx/ally/*.tres의 AllyShowData *_region과 같아야 함 — 실행하면 줄마다 찍는다).

- 한 장에 담는 까닭: 배·포탄·연기·자취가 한 노드에서 같은 텍스처로 그려져 그리기가 묶인다.
- 색은 쪽빛 먹 그림 그대로. 붉은 쪽(빨강~주황)·금빛(노랑) 색상은 빼낸다 (빨강 = 적 예고, 금 = 무력화 성공 전용).
- 자취(streak)·포탄(ball)은 저장소 붓 그림 (assets/vfx/ink_streak.png, brush_dot.png) — 흰색, 코드가 색을 곱한다.
"""
import os
import shutil
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from gpt_to_vfx import _clean  # noqa: E402  안개 깎기·색 물듦 제거·여백 자르기

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SIZE = 1024
PAD = 6
## 이름: (원본 — 코덱스 이름 또는 res 경로, x, y, w, h, 맞춤 fit/stretch)
REGIONS = {
    "ship": ("a_ship", 0, 0, 512, 352, "fit"),
    "riders": ("a_riders", 512, 0, 512, 352, "fit"),
    "rocket": ("a_rocket", 0, 352, 768, 192, "fit"),
    "smoke": ("a_smoke", 768, 352, 256, 256, "fit"),
    "streak": ("assets/vfx/ink_streak.png", 0, 544, 512, 64, "stretch"),
    "ball": ("assets/vfx/brush_dot.png", 512, 544, 128, 128, "fit"),
}


def fit(img: Image.Image, w: int, h: int, mode: str) -> Image.Image:
    w, h = w - 2 * PAD, h - 2 * PAD
    if mode == "stretch":
        small = img.resize((w, h), Image.LANCZOS)
    else:
        s = min(w / img.width, h / img.height)
        small = img.resize((max(round(img.width * s), 1), max(round(img.height * s), 1)), Image.LANCZOS)
    out = Image.new("RGBA", (w + 2 * PAD, h + 2 * PAD))
    out.paste(small, (PAD + (w - small.width) // 2, PAD + (h - small.height) // 2))
    return out


def no_warm(rgba: np.ndarray) -> np.ndarray:
    """빨강~주황·노랑(금) 색상을 뺀다: 붉거나 누런 픽셀은 같은 밝기의 크림빛 흰색 쪽으로 (불꽃은 흰 불로)."""
    r, g, b = rgba[..., 0], rgba[..., 1], rgba[..., 2]
    warm = (r > b + 0.10) & (np.maximum(r, g) > 0.25)
    lum = 0.3 * r + 0.59 * g + 0.11 * b
    for i, k in enumerate((0.97, 0.97, 1.0)):
        rgba[..., i] = np.where(warm, np.clip(lum * 1.15, 0, 1) * k, rgba[..., i])
    return rgba


def pack(src_dir: str) -> None:
    atlas = Image.new("RGBA", (SIZE, SIZE))
    keep = os.path.join(ROOT, "assets/concept/vfx_src/ally")
    os.makedirs(keep, exist_ok=True)
    for name, (src, x, y, w, h, mode) in REGIONS.items():
        if src.startswith("assets/"):
            img = Image.open(os.path.join(ROOT, src)).convert("RGBA")
        else:
            path = os.path.join(src_dir, src, f"{src}.png")
            shutil.copyfile(path, os.path.join(keep, f"{src}.png"))
            raw = np.asarray(Image.open(path).convert("RGBA")).astype(np.float32) / 255.0
            img = _clean(no_warm(raw))
        atlas.paste(fit(img, w, h, mode), (x, y))
        print(f"{name}: Rect2({x}, {y}, {w}, {h})")
    out = os.path.join(ROOT, "assets/vfx/ally")
    os.makedirs(out, exist_ok=True)
    atlas.save(os.path.join(out, "ally_fx.png"), optimize=True)
    print("ok", os.path.join(out, "ally_fx.png"))


if __name__ == "__main__":
    pack(sys.argv[1])
