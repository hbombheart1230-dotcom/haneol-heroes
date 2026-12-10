"""오죽헌 뜰 구역 지도 3장 (Codex 그림, 2026-12-07 — 초충도 2 그림을 바꿈): 게임용 배경으로 다듬는다.

  python tools/art/make_ojukheon_maps.py            # 원본 → 지도·2배 배경
  python tools/art/make_ojukheon_maps.py --preview  # 걸을 곳 초안을 겹쳐 build/preview/ojukheon/ 에

- 원본은 build/stage_src/gpt_out/ojukheon/ (git 밖, 같은 그림이 build/codex_art/ojukheon/). 글자·낙관·사람·빨강은 세 장 모두 확인해 없음 (빨강 화소 0%).
- 지도 원본 크기: assets/concept/stages/maps/<id>.png, 게임용: make_hansan_ships.upscale (2배 Lanczos + 살짝 선명) → assets/backgrounds/<id>.png.
"""
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(__file__))
from make_hansan_ships import ROOT, raw_path, upscale  # noqa: E402
import ojukheon_layout as L  # noqa: E402

SRC = "build/stage_src/gpt_out/ojukheon"
MAPS = "assets/concept/stages/maps"


def build() -> None:
    os.makedirs(os.path.join(ROOT, "assets/backgrounds"), exist_ok=True)
    os.makedirs(os.path.join(ROOT, MAPS), exist_ok=True)
    for zid in L.ZONES:
        img = Image.open(raw_path(f"{SRC}/{L.SOURCES[zid]}")).convert("RGB")
        img.save(os.path.join(ROOT, MAPS, f"{zid}.png"), optimize=True)
        upscale(img).save(os.path.join(ROOT, "assets/backgrounds", f"{zid}.png"), optimize=True)
        print(zid, img.size, "->", (img.width * 2, img.height * 2))


def preview() -> None:
    out = os.path.join(ROOT, "build/preview/ojukheon")
    os.makedirs(out, exist_ok=True)
    for zid in L.ZONES:
        img = Image.open(os.path.join(ROOT, MAPS, f"{zid}.png")).convert("RGB")
        d = ImageDraw.Draw(img, "RGBA")
        d.polygon(L.WALK[zid], fill=(40, 200, 90, 70), outline=(40, 255, 120, 255))
        for name, p in L.CROSS.get(zid, {}).items():
            d.ellipse([p[0] - 18, p[1] - 18, p[0] + 18, p[1] + 18], fill=(255, 220, 0, 220))
        p = L.LAND[zid]
        d.ellipse([p[0] - 18, p[1] - 18, p[0] + 18, p[1] + 18], fill=(60, 140, 255, 220))
        for name, p in L.BOSS.get(zid, {}).items():
            d.ellipse([p[0] - 18, p[1] - 18, p[0] + 18, p[1] + 18], fill=(255, 255, 255, 220), outline=(0, 0, 0, 255))
        img.resize((512, 768)).save(os.path.join(out, f"{zid}.png"))
        print("preview", zid)


if __name__ == "__main__":
    if "--preview" in sys.argv:
        preview()
    else:
        build()
