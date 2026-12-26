"""변형·짝패의 제 그림을 만든다 (32): 원본(assets/concept/upgrade_icons/forms/<패 id>.png) → 수묵 보정 → assets/ui/icons/forms/<패 id>.png (SIZE px).
틀과 표지는 두르지 않는다: 고르는 화면(FormPairArt)이 구릿빛·노란 테를 그린다.

  python tools/art/make_form_art.py
"""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
import ink_icons  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC, OUT, SIZE = "assets/concept/upgrade_icons/forms", "assets/ui/icons/forms", 256
HERO = {"pair_wave": "yi_sun_sin", "pair_dragon": "yi_sun_sin", "pair_ground": "gwanggaeto", "conq_spread": "gwanggaeto",
        "trail_spread": "gwanggaeto", "pair_noon": "sejong", "pair_letters": "sejong", "pair_bloom": "shin_saimdang",
        "pair_ink": "shin_saimdang", "canvas_unroll": "shin_saimdang"}

if __name__ == "__main__":
    os.makedirs(os.path.join(ROOT, OUT), exist_ok=True)
    for uid, hero in HERO.items():
        img = Image.open(os.path.join(ROOT, SRC, uid + ".png")).convert("RGBA").resize((SIZE, SIZE), Image.LANCZOS)
        ink_icons.ink(img, ink_icons.LEVELS[ink_icons.APPLIED], ink_icons.HEROES[hero][0]).save(os.path.join(ROOT, OUT, uid + ".png"), optimize=True)
