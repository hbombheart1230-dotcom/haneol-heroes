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
SRC, OUT, SIZE, PAD = "assets/concept/upgrade_icons/forms", "assets/ui/icons/forms", 256, 32
HERO = {"pair_wave": "yi_sun_sin", "pair_dragon": "yi_sun_sin", "pair_ground": "gwanggaeto", "conq_spread": "gwanggaeto",
        "trail_spread": "gwanggaeto", "pair_noon": "sejong", "pair_letters": "sejong", "pair_bloom": "shin_saimdang",
        "pair_ink": "shin_saimdang", "canvas_unroll": "shin_saimdang"}

DARK, LIGHT, CURVE = 22, 211, 0.35  # 옛 기술 그림의 가장 어두운 곳·밝은 곳 (밝기 1%·99%), 중간 어둠을 누르는 세기


def depth(img: Image.Image, trim: int = 0) -> Image.Image:
    """수묵 보정이 들어 올린 어둠을 되돌린다: 저마다의 1%·99% 밝기를 옛 그림의 값으로 펴고, 어두운 쪽만 조금 더 누른다."""
    hist, seen, cut = img.crop((trim, trim, img.width - trim, img.height - trim)).convert("L").histogram(), 0, []
    total = sum(hist)
    for v, n in enumerate(hist):
        seen += n
        if len(cut) == 0 and seen >= total * 0.01 or len(cut) == 1 and seen >= total * 0.99:
            cut.append(v)
    lo, hi = cut
    lut = []
    for v in range(256):
        k = (v - lo) / (hi - lo)
        if 0.0 < k < 1.0:
            k -= CURVE * k * (1.0 - k) ** 2  # 밝은 끝은 그대로
        lut.append(max(0, min(255, round(DARK + (LIGHT - DARK) * k))))
    return Image.merge("RGB", [c.point(lut) for c in img.convert("RGB").split()])


# 제 그림이 없는 변형의 바탕: 기술 그림(assets/ui/icons/<이름>.png)의 어둠만 같은 방법으로 누른다 → forms/base_<이름>.png
BASES = ("haeryong", "pado", "haeil", "counter", "quake", "thunder_trail", "lightning", "conqueror", "jeongeum", "meteor",
         "constellation", "sundial", "critters", "ink_bleed", "canvas", "plum")
TRIM = 22  # 금테 (FormPairUiData.icon_trim): 밝기를 잴 때 뺀다


if __name__ == "__main__":
    os.makedirs(os.path.join(ROOT, OUT), exist_ok=True)
    for uid, hero in HERO.items():
        img = Image.open(os.path.join(ROOT, SRC, uid + ".png")).convert("RGBA").resize((SIZE, SIZE), Image.LANCZOS)
        wide = img.resize((SIZE + PAD * 2, SIZE + PAD * 2), Image.LANCZOS)  # ink는 바깥 7.5%를 금테로 물들인다: 그 자리는 잘라 낸다
        wide.paste(img, (PAD, PAD))
        depth(ink_icons.ink(wide, ink_icons.LEVELS[ink_icons.APPLIED], ink_icons.HEROES[hero][0]).crop((PAD, PAD, PAD + SIZE, PAD + SIZE))).save(os.path.join(ROOT, OUT, uid + ".png"), optimize=True)
    for name in BASES:
        icon = Image.open(os.path.join(ROOT, "assets/ui/icons", name + ".png")).convert("RGB")
        depth(icon, TRIM).save(os.path.join(ROOT, OUT, "base_" + name + ".png"), optimize=True)
