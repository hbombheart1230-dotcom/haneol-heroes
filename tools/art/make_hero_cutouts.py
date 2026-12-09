"""영웅 대사 컷인 누끼 (사용자 12-09 "컷인은 영웅 대사할 때 조금 길게"): 새 원화(assets/concept/redesign/heroes/<id>.png, 흰 바탕)에서
상반신을 잘라 흰 바탕을 투명하게 하고(make_portraits.portrait) 허리 아래를 먹처럼 스며 사라지게(portrait_cutout.cutout) 한다.

  python tools/art/make_hero_cutouts.py
출력: assets/ui/hero_cut/<id>.png (512px). assets/concept는 APK에서 빠지므로 게임용 사본을 여기에 둔다.
적 쪽 누끼(assets/ui/boss_intro, portrait_cutout.py)와 같은 짝 (HeroLineView 컷인 ↔ BossIntroCard).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from make_portraits import FACES, ROOT, portrait  # noqa: E402
from portrait_cutout import cutout  # noqa: E402

# 얼굴 자르기 한 변(210px)의 몇 배로 넓게, 얼굴에서 아래로 얼마나 (상반신이 담기게).
SCALE = 3.3
DROP = 0.2
SIZE = 512


def main() -> None:
    out = os.path.join(ROOT, "assets/ui/hero_cut")
    os.makedirs(out, exist_ok=True)
    for hero in FACES:
        y, side = FACES[hero][1], FACES[hero][2] * SCALE
        drop = max(DROP, 0.5 - y / side + 0.005)  # 자른 칸이 원화 위로 넘지 않게 (넘으면 검은 띠)
        cutout(portrait(hero, SCALE, drop, SIZE)).save(os.path.join(out, f"{hero}.png"), optimize=True)
        print(hero)


if __name__ == "__main__":
    main()
