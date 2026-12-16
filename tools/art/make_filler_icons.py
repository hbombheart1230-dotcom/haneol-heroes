"""기본 보상 패 아이콘 (사용자 12-15 '나', data/upgrades/filler_cards.tres): 네 영웅 공통 붓 그림 두 장.

  python tools/art/make_filler_icons.py [--sheet out.png]

make_upgrade_icons.py와 같은 길: 금테(기술 아이콘 테) 안쪽에 그림 → 수묵 후처리(약). 효과 표지는 붙이지 않는다
(금빛 방패는 금색 규칙, 십자는 기본 도형 — 메인 12-15. 이 두 패는 띠 낱말 '회복'·'막기'가 종류를 말한다).
안쪽 그림: assets/concept/upgrade_icons/common/<id>.png 가 있으면 그것 (Codex image_gen 붓 그림 12-15, README 외부 자산 —
약초 = 잎·뿌리 꾸러미, 덧막기 = 겹친 먹 방패; 부탁 글 build/filler_icons/prompts). 없으면 한지 바탕 위에 저장소 붓 그림을 얹는다:
  filler_heal  = 매화 가지(assets/vfx/plum.png) — 약초
  filler_guard = 먹 고리 두 겹(assets/vfx/brush_ring.png) — 막기 고리
출력: assets/ui/icons/upgrades/common/<id>.png (SIZE px).
"""
import os
import sys

from PIL import Image, ImageEnhance

sys.path.insert(0, os.path.dirname(__file__))
import ink_icons  # noqa: E402
from icon_badges import badge  # noqa: E402
from make_upgrade_icons import BADGE, GPT_DIR, ROOT, SIZE, WORK, _icon, _inner_mask, _load, _overlay  # noqa: E402

OUT_DIR = "assets/ui/icons/upgrades/common"
FRAME_FROM = "haeryong"  # 금테만 빌려 쓴다 (안쪽은 덮음)
# id → (표지(None = 없음), 얹을 붓 그림 [(이름, 폭 배, x, y, 돌림, 진하기)], 먹빛으로 물들일지 — 흰 가면 붓 그림(brush_*)은 물들인다)
SPEC = {
    "filler_heal": (None, [("plum", 0.95, 0.5, 0.5, -20, 1.0)], False),
    "filler_guard": (None, [("brush_ring", 0.86, 0.5, 0.52, 0, 0.7), ("brush_ring", 0.44, 0.5, 0.52, 40, 0.85)], True),
}


def _paper() -> Image.Image:
    g = _load("assets/textures/grain/hanji_paper.png").convert("RGB").resize((WORK, WORK), Image.LANCZOS)
    g = Image.blend(g, Image.new("RGB", g.size, ink_icons.PAPER), 0.55)
    return ImageEnhance.Brightness(g).enhance(0.92).convert("RGBA")


def _inked(over) -> Image.Image:
    """흰 가면 붓 그림을 투명 바탕에 얹은 뒤 먹빛(ink_icons.INK)으로 물들여 한지 위에 얹는다."""
    layer = _overlay(Image.new("RGBA", (WORK, WORK), (0, 0, 0, 0)), over)
    ink = Image.new("RGBA", layer.size, ink_icons.INK + (255,))
    ink.putalpha(layer.getchannel("A"))
    out = _paper()
    out.alpha_composite(ink)
    return out


def _art(uid: str):
    """받은 그림 (GPT_DIR/common/<id>.png)을 가운데 정사각형으로 잘라 WORK 크기로. 없으면 None."""
    path = os.path.join(ROOT, GPT_DIR, "common", uid + ".png")
    if not os.path.exists(path):
        return None
    g = Image.open(path).convert("RGBA")
    side = min(g.size)
    g = g.crop(((g.width - side) // 2, (g.height - side) // 2, (g.width + side) // 2, (g.height + side) // 2))
    return g.resize((WORK, WORK), Image.LANCZOS)


def make(uid: str) -> Image.Image:
    mark, over, tint = SPEC[uid]
    art = _art(uid)
    if art is None:
        art = _overlay(_paper(), over) if not tint else _inked(over)
    out = _icon(FRAME_FROM).copy()
    out.paste(art, (0, 0), _inner_mask())
    out = ink_icons.ink(out, ink_icons.LEVELS[ink_icons.APPLIED], ink_icons.INK)
    if mark:
        b = badge(mark, int(WORK * BADGE))
        out.alpha_composite(b, (WORK - b.width - 4, WORK - b.height - 4))
    return out.resize((SIZE, SIZE), Image.LANCZOS)


def main() -> None:
    os.makedirs(os.path.join(ROOT, OUT_DIR), exist_ok=True)
    for uid in SPEC:
        make(uid).save(os.path.join(ROOT, OUT_DIR, uid + ".png"), optimize=True)
    print(f"{len(SPEC)} icons")
    if "--sheet" in sys.argv:
        out = sys.argv[sys.argv.index("--sheet") + 1]
        sheet = Image.new("RGB", (SIZE * len(SPEC), SIZE), (40, 30, 30))
        for i, uid in enumerate(SPEC):
            ic = _load(f"{OUT_DIR}/{uid}.png")
            sheet.paste(ic, (i * SIZE, 0), ic)
        sheet.save(out)


if __name__ == "__main__":
    main()
