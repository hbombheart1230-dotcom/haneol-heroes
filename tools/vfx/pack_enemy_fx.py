"""지휘관 공격 이펙트 군대 벌 그림 (코덱스 image_gen 붓 그림 4장)을 한 장의 아틀라스로 담는다 (12-10, commander-fx 1단계).

  python tools/vfx/pack_enemy_fx.py <원본 폴더> <군대 이름> [원본 접두 (w)]
  예: waegun w (보라 혼불) · north n (북방 거란·여진·후연, 얼음 청록 혼불 — 2단계)
원본 폴더 안: <접두>_aura/<접두>_aura.png · _crescent · _band · _impact (build/commander_fx/out/, 부탁 글은 build/commander_fx/prompts/).
결과: assets/vfx/enemy/<군대>_fx.png (1024 × 1024) + 원본 사본 assets/concept/vfx_src/enemy/<군대>_*.png.
칸 자리는 REGIONS (data/vfx/enemy/<군대>_fx.tres의 AtlasTexture region과 같아야 함 — 실행하면 줄마다 찍는다).

- 한 장에 담는 까닭: 지휘관 이펙트가 한 프레임에 여럿 떠도 같은 텍스처라 그리기가 묶인다 (그리기 양 늘지 않게).
- 색은 그림 그대로 (군대 혼불 빛 + 먹). 빨강·금 없음은 부탁 글이 정하고, 여기서는 붉은 쪽 색상이 있으면
  왜군은 보라 쪽으로 밀고 (RED_TO_VIOLET), 다른 군대는 붉은 기만 빼 무채색으로 (그 군대 색을 흐리지 않게).
- aura는 가운데를 비운다 (그림이 적 위에 그려져도 몸이 보이게, HOLLOW).
- 칸마다 둘레 PAD px는 비운다 (흐린 거르기가 옆 칸을 읽지 않게).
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
## 이름: (원본 접미, 칸 x, y, w, h, 맞춤). 그림(decal)은 게임이 정사각형으로 그리므로 정사각형 칸, 띠(strip)만 가로로 긴 칸.
## "fit" = 비율 유지해 가운데, "stretch" = 칸에 맞춰 늘임, (w, h) 튜플 = 그 크기로 늘여 가운데 (초승달: 2:1 그림을 부채꼴 폭에 맞게 세로로 조금 늘림).
REGIONS = {
    "aura": ("aura", 0, 0, 512, 512, "fit"),
    "impact": ("impact", 512, 0, 512, 512, "fit"),
    "crescent": ("crescent", 0, 512, 512, 512, (500, 390)),
    "band": ("band", 512, 512, 512, 128, "stretch"),
    "mark": ("impact", 512, 640, 256, 256, "fit"),  # 바닥 자국: 터짐 그림을 어둡게 (흙에 밴 먹)
}
HOLLOW = {"aura": (0.16, 0.34)}  # 가운데 비우기: uv 반지름 안쪽 → 바깥까지 서서히
DARKEN = {"mark": 0.45}
## 먹 속심 옅게: 어두운(먹) 픽셀의 알파를 이 값까지 낮춘다 (보라 가장자리는 그대로) — 휘두름 자취가 영웅을 덜 덮게 (Codex 12-10).
THIN_CORE = {"crescent": 0.5, "band": 0.85, "impact": 0.4}
## 군대(또는 우두머리) 칸별 전체 알파 배율 — 흰 물보라처럼 밝은 그림은 THIN_CORE(먹만 옅게)로 안 옅어지니 (Codex 12-13 구루시마: 영웅을 덮음).
## 대장 고유 세트(구루시마 12-13에서 Codex로 맞춘 값)를 대장마다 같이 쓴다. 기본 '강하게'는 자료 hit_boost (EnemyFxSet).
## 시마즈부터(연기 그림): 터짐은 더 옅게·가운데 더 넓게 비움 (Codex 12-13 시마즈: 내려찍기 연기가 영웅을 덮음). 구루시마는 맞춘 값 그대로.
BOSS_SETS = ("kurushima", "shimazu", "tsushima", "murongxi", "galohan", "limanju", "galdahap", "oshiwake", "oidang", "jukrim")
_BOSS_ALPHA = {"aura": 0.6, "crescent": 0.55, "impact": 0.7, "band": 0.6}
CELL_ALPHA = {b: dict(_BOSS_ALPHA, impact=0.55, crescent=0.38) for b in BOSS_SETS}  # 초승달도 (시마즈 2차: 연기 낫이 영웅을 덮음)
CELL_ALPHA["kurushima"] = dict(_BOSS_ALPHA)
CELL_ALPHA["tsushima"] = dict(CELL_ALPHA["tsushima"], impact=0.75, band=0.8)  # 회색 연기라 모래 바닥에 흐림 (Codex 12-13 3차 너무 옅음). 맞닿음 터짐은 몸 아래 (impact_under_bodies)
CELL_ALPHA["oshiwake"] = dict(CELL_ALPHA["oshiwake"], impact=0.75, crescent=0.6, band=0.85)  # 자두빛이 모래 바닥에 묻힘 (Codex 12-13: 너무 옅음)
# 옅은 청록·물빛이라 밝게 떠 영웅을 덮음 (Codex 12-13 1차) → 너무 옅음 (2차): 가운데로. 터짐은 몸 아래 (impact_under_bodies)
CELL_ALPHA["galohan"] = dict(CELL_ALPHA["galohan"], impact=0.7, band=0.6, crescent=0.42)
CELL_ALPHA["galdahap"] = dict(CELL_ALPHA["galdahap"], impact=0.45, band=0.45, crescent=0.32)  # 흰 물빛 터짐이 커 보임 (2차): 더 옅고 짧게
## 군대별 칸 가운데 비우기 (반지름 비율 r0→r1) — 포탄 터짐이 표시 한가운데 영웅을 덮지 않게 (Codex 12-13 2차).
CELL_HOLLOW = {b: {"impact": (0.1, 0.28) if b == "kurushima" else (0.16, 0.36)} for b in BOSS_SETS}


def fit(img: Image.Image, w: int, h: int, mode: str) -> Image.Image:
    w, h = w - 2 * PAD, h - 2 * PAD
    if isinstance(mode, tuple):
        small = img.resize((mode[0] - 2 * PAD, mode[1] - 2 * PAD), Image.LANCZOS)
    elif mode == "stretch":
        small = img.resize((w, h), Image.LANCZOS)
    else:
        s = min(w / img.width, h / img.height)
        small = img.resize((max(round(img.width * s), 1), max(round(img.height * s), 1)), Image.LANCZOS)
    out = Image.new("RGBA", (w + 2 * PAD, h + 2 * PAD))
    out.paste(small, (PAD + (w - small.width) // 2, PAD + (h - small.height) // 2))
    return out


RED_TO_VIOLET = {"waegun"}


def no_red(rgba: np.ndarray, faction: str) -> np.ndarray:
    """붉은 색상(빨강~주황)은 빼낸다 (빨강은 적 예고 전용): 왜군은 같은 밝기의 자주로, 그 밖은 붉은 기만 뺀 회색으로."""
    r, g, b = rgba[..., 0], rgba[..., 1], rgba[..., 2]
    red = (r > g + 0.12) & (r > b + 0.12)
    if faction in RED_TO_VIOLET:
        rgba[..., 2] = np.where(red, np.maximum(b, r * 0.85), b)
    else:
        rgba[..., 0] = np.where(red, np.maximum(g, b), r)
    return rgba


def hollow(rgba: np.ndarray, r0: float, r1: float) -> np.ndarray:
    h, w = rgba.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.hypot((xx + 0.5) / w - 0.5, (yy + 0.5) / h - 0.5)
    t = np.clip((d - r0) / (r1 - r0), 0, 1)
    rgba[..., 3] *= t * t * (3 - 2 * t)
    return rgba


def thin_core(rgba: np.ndarray, k: float) -> np.ndarray:
    lum = rgba[..., :3].max(axis=2)
    t = np.clip((lum - 0.12) / 0.33, 0, 1)  # 먹(어두움) 0 → 보라 빛(밝음) 1
    rgba[..., 3] *= k + (1 - k) * t * t * (3 - 2 * t)
    return rgba


def pack(src_dir: str, faction: str, prefix: str) -> None:
    atlas = Image.new("RGBA", (SIZE, SIZE))
    keep = os.path.join(ROOT, "assets/concept/vfx_src/enemy")
    os.makedirs(keep, exist_ok=True)
    for name, (src, x, y, w, h, mode) in REGIONS.items():
        path = os.path.join(src_dir, f"{prefix}_{src}", f"{prefix}_{src}.png")
        shutil.copyfile(path, os.path.join(keep, f"{faction}_{src}.png"))
        raw = np.asarray(Image.open(path).convert("RGBA")).astype(np.float32) / 255.0
        cell = np.asarray(fit(_clean(no_red(raw, faction)), w, h, mode)).astype(np.float32) / 255.0
        if name in HOLLOW:
            cell = hollow(cell, *HOLLOW[name])
        if name in CELL_HOLLOW.get(faction, {}):
            cell = hollow(cell, *CELL_HOLLOW[faction][name])
        if name in THIN_CORE:
            cell = thin_core(cell, THIN_CORE[name])
        cell[..., 3] *= CELL_ALPHA.get(faction, {}).get(name, 1.0)
        if name in DARKEN:
            cell[..., :3] *= DARKEN[name]
        atlas.paste(Image.fromarray((np.clip(cell, 0, 1) * 255).astype(np.uint8), "RGBA"), (x, y))
        print(f"{name}: Rect2({x}, {y}, {w}, {h})")
    out = os.path.join(ROOT, "assets/vfx/enemy")
    os.makedirs(out, exist_ok=True)
    atlas.save(os.path.join(out, f"{faction}_fx.png"), optimize=True)
    print("ok", os.path.join(out, f"{faction}_fx.png"))


if __name__ == "__main__":
    pack(sys.argv[1], sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else "w")
