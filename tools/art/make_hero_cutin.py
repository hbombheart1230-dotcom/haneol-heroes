"""영웅 대사 컷인 누끼 (HeroData.line_art = assets/ui/hero_cut/<영웅>.png).

  python tools/art/make_hero_cutin.py [--src <폴더>]

사용자 12-09 "영웅 선택 화면 … 고른 뒤 그림(2번째 원화)을 컷인으로": 영웅 고르기 '고른 뒤 그림'(select_art)과 같은 원본
(build/stage_src/hero_select_src/chosen, 1024x1536 흰 바탕, 사용자 원화)을 make_hero_chosen.cut_soft로 같은 기준으로 누끼 따고
(효과 번짐은 반투명으로 남김), 머리부터 허벅지까지(위 CROP_H 비율)를 잘라 아래가 먹처럼 스며 사라지게 (portrait_cutout과 같은 경계),
미리 곱한 알파로 OUT_W 폭으로 줄인다 (어두운 띠 위 흰 테 없음).
"""
import argparse
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_hero_chosen import HEROES, INK_GAP_BOX, SRC, cut_soft  # noqa: E402
from portrait_cutout import cutout  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "ui", "hero_cut")
OUT_W = 768
CROP_H = 0.74  # 원본 높이 가운데 위쪽 비율 (머리·무기 끝 ~ 허벅지)


def make(src_dir: str, hero: str) -> Image.Image:
    fname, reach, light = HEROES[hero]
    img = Image.open(os.path.join(src_dir, fname)).convert("RGB")
    cut = cut_soft(img, reach, light, INK_GAP_BOX.get(hero))
    w, h = cut.size
    part = cut.crop((0, 0, w, int(h * CROP_H)))
    part = cutout(part)  # 아래가 먹 번짐처럼 투명해짐
    oh = int(part.height * OUT_W / part.width)
    return part.convert("RGBa").resize((OUT_W, oh), Image.LANCZOS).convert("RGBA")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default=SRC)
    a = ap.parse_args()
    os.makedirs(OUT, exist_ok=True)
    for hero in HEROES:
        out = make(a.src, hero)
        out.save(os.path.join(OUT, hero + ".png"), optimize=True)
        print(hero, out.size)


if __name__ == "__main__":
    main()
