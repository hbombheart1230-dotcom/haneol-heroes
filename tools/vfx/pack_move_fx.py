"""중장·정예 공용 기술 그림 16장 (코덱스 image_gen 회색 붓 그림)을 한 장의 아틀라스로 담는다 (12-13, 메인 '같은 기술은 같은 그림').

  python tools/vfx/pack_move_fx.py <원본 폴더>
원본 폴더 안: m_<이름>/m_<이름>.png (build/move_fx/out/, 부탁 글은 build/move_fx/prompts/ — 저장소 밖).
결과: assets/vfx/moves/moves.png (2048 × 1664) + 원본 사본 assets/concept/vfx_src/moves/m_*.png.
칸 자리는 CELLS (data/vfx/moves/move_vfx.tres의 AtlasTexture region과 같아야 함 — 실행하면 줄마다 찍는다).

- 색은 빼고 밝기만 남긴다 (무채색, 먹 0 → 흰 1로 늘임): 게임이 군대 색 띠(EnemyFxSet.move_ramp)로 물들인다.
- 한 장에 담는 까닭: 같은 텍스처라 여럿 떠도 그리기가 묶인다 (군대 벌 아틀라스와 같은 방식).
- 기2 뛰어 찍기는 가운데를 더 넓게 비운다 (Codex 12-13: 떨어지는 자리가 메워짐).
- 영웅 자리에서 터지는 그림(내려찍기·화살 비)과 몸 둘레 그림은 가운데를 비운다 (영웅·몸을 덮지 않게, Codex 12-10·12-13 규칙).
- 서랍 번호(칼1 …)와 뜻은 노트 shared_move_library_12-13.md 표 1.
"""
import os
import shutil
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from gpt_to_vfx import _clean  # noqa: E402  안개 깎기·색 물듦 제거·여백 자르기
from pack_enemy_fx import fit, hollow, thin_core  # noqa: E402  칸 맞춤·가운데 비우기·먹 속심 옅게

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
W, H = 2048, 1664
## 원본 이름: (서랍, 칸 x, y, w, h, 맞춤). 그림(decal)은 정사각 512, 띠(strip)는 1024 × 128 (오른쪽이 앞).
CELLS = {
    "k1": ("칼1 내려찍기", 0, 0, 512, 512, "fit"),
    "k2_fan": ("칼2 베고 들이치기 (부채꼴)", 512, 0, 512, 512, (500, 390)),
    "k3": ("칼3 한 바퀴 베기", 1024, 0, 512, 512, "fit"),
    "b1": ("방1 밀쳐내기", 1536, 0, 512, 512, "fit"),
    "g2": ("기2 뛰어 찍기", 0, 512, 512, 512, "fit"),
    "j1": ("지1 부르기", 512, 512, 512, 512, "fit"),
    "j2": ("지2 울림", 1024, 512, 512, 512, "fit"),
    "j3": ("지3 장판", 1536, 512, 512, 512, "fit"),
    "w1": ("원1 3연발", 0, 1024, 512, 512, "fit"),
    "w2": ("원2 화살 비", 512, 1024, 512, 512, "fit"),
    "k2_band": ("칼2 베고 들이치기 (들이치기 띠)", 1024, 1024, 1024, 128, "stretch"),
    "k4": ("칼4 발도 일섬", 1024, 1152, 1024, 128, "stretch"),
    "c1": ("창1 찌르기", 1024, 1280, 1024, 128, "stretch"),
    "c2": ("창2 갈고리·올가미", 1024, 1408, 1024, 128, "stretch"),
    "g1": ("기1 돌진", 0, 1536, 1024, 128, "stretch"),
    "w3": ("원3 한 줄 띠", 1024, 1536, 1024, 128, "stretch"),
}
## 가운데 비우기 (uv 반지름 r0 → r1 서서히): 영웅 자리 터짐·몸 둘레 고리.
HOLLOW = {"k1": (0.1, 0.26), "w2": (0.1, 0.26), "g2": (0.22, 0.4), "b1": (0.16, 0.34), "k3": (0.2, 0.36),
          "j1": (0.14, 0.3), "j2": (0.16, 0.32)}
## 먹 속심 옅게 (군대 벌과 같은 값: 휘두름 자취·터짐이 영웅을 덜 덮게).
## 밝은 끝 낮추기 (흰 속심이 바래 보이지 않게, Codex 12-13 칼2 들이치기 띠): 밝기 상한.
LUM_TOP = {"k2_band": 0.82, "g1": 0.62}  # 기1 돌진은 어둑한 흙먼지로 (칼2 띠의 밝은 칼날과 갈리게, Codex 12-13)
THIN_CORE = {"k1": 0.45, "w2": 0.5, "k2_fan": 0.5, "k2_band": 0.85, "c1": 0.85, "c2": 0.85, "g1": 0.85, "w3": 0.85}


def grey(img: Image.Image, top: float = 1.0) -> Image.Image:
    """색을 빼고 밝기만: 보이는 픽셀의 밝기 2%→0.04, 99%→1로 늘인다 (띠의 어두운 끝~밝은 끝을 다 쓰게)."""
    a = np.asarray(img.convert("RGBA")).astype(np.float32) / 255.0
    lum = a[..., :3] @ np.array([0.299, 0.587, 0.114], np.float32)
    seen = lum[a[..., 3] > 0.5]
    lo, hi = (np.percentile(seen, 2), np.percentile(seen, 99)) if seen.size else (0.0, 1.0)
    lum = np.clip((lum - lo) / max(hi - lo, 1e-3), 0, 1) * (top - 0.04) + 0.04
    a[..., 0] = a[..., 1] = a[..., 2] = lum
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), "RGBA")


def pack(src_dir: str) -> None:
    atlas = Image.new("RGBA", (W, H))
    keep = os.path.join(ROOT, "assets/concept/vfx_src/moves")
    os.makedirs(keep, exist_ok=True)
    for name, (label, x, y, w, h, mode) in CELLS.items():
        path = os.path.join(src_dir, f"m_{name}", f"m_{name}.png")
        shutil.copyfile(path, os.path.join(keep, f"m_{name}.png"))
        raw = np.asarray(Image.open(path).convert("RGBA")).astype(np.float32) / 255.0
        cell = np.asarray(fit(grey(_clean(raw), LUM_TOP.get(name, 1.0)), w, h, mode)).astype(np.float32) / 255.0
        if name in HOLLOW:
            cell = hollow(cell, *HOLLOW[name])
        if name in THIN_CORE:
            cell = thin_core(cell, THIN_CORE[name])
        atlas.paste(Image.fromarray((np.clip(cell, 0, 1) * 255).astype(np.uint8), "RGBA"), (x, y))
        print(f"{name} ({label}): Rect2({x}, {y}, {w}, {h})")
    out = os.path.join(ROOT, "assets/vfx/moves")
    os.makedirs(out, exist_ok=True)
    atlas.save(os.path.join(out, "moves.png"), optimize=True)
    print("ok", os.path.join(out, "moves.png"))


if __name__ == "__main__":
    pack(sys.argv[1])
