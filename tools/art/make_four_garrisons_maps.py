"""4군 6진 새 구역 지도 3장 (사용자 GPT 그림, 2026-11-30): 손볼 두 곳을 고치고 게임용 배경으로 다듬는다.

  python tools/art/make_four_garrisons_maps.py            # 원본 → 손보기 → 지도·2배 배경
  python tools/art/make_four_garrisons_maps.py --preview  # 걸을 곳 초안을 겹쳐 build/preview/four_garrisons/ 에

손보기 (생성형 없이):
- 구역 2 붉은 깃발 둘의 꽃 모양 문양 → 어두운 문양 픽셀만 깃발 천 색으로 덮는다 (무늬 없는 천).
- 구역 3 왼쪽 말 우리의 말 두 마리 → 같은 우리의 건초 조각을 무작위로 겹쳐 덮는다 (위쪽은 뒷벽 그늘로 어둡게), 빈 우리로.
원본은 build/stage_src/gpt_out/four_garrisons/ (git 밖). 지도 원본 크기: assets/concept/stages/maps/<id>.png, 게임용: 2배 (make_hansan_ships.upscale).
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(__file__))
from make_hansan_ships import ROOT, raw_path, upscale  # noqa: E402
import four_garrisons_layout as L  # noqa: E402

SRC = "build/stage_src/gpt_out/four_garrisons"
MAPS = "assets/concept/stages/maps"

## 깃발 문양 자리 (가운데 x, y, 반지름 px): 이 안의 어두운 픽셀만 천 색으로
FLAG_EMBLEMS = [(245, 57, 20), (808, 59, 20)]
## 말 우리: 말 모양 다각형 (원본 픽셀). 건초 조각을 이어 붙여 덮는다. DARK_ABOVE_Y보다 위는 우리 안쪽 벽색.
HORSES = [
    [(0, 664), (28, 662), (70, 652), (95, 646), (118, 637), (135, 638), (147, 655), (148, 678), (135, 686),
     (118, 678), (112, 690), (100, 705), (60, 708), (30, 704), (0, 700)],
    [(0, 708), (40, 700), (80, 696), (105, 692), (125, 696), (140, 708), (148, 722), (147, 742), (138, 752),
     (118, 748), (100, 770), (95, 790), (85, 815), (70, 822), (60, 800), (55, 770), (40, 762), (20, 780), (0, 780)],
]
HAY_PATCHES = [(150, 688, 188, 728), (150, 855, 190, 882)]  # 건초만 보이는 조각들
SHADE_ABOVE_Y = 686                  # 이보다 위는 우리 안쪽이라 건초를 어둡게 (뒷벽 그늘)
SHADE = 0.55


def remove_flag_emblems(img: Image.Image) -> Image.Image:
    a = np.asarray(img).astype(float)
    out = a.copy()
    rng = np.random.default_rng(7)
    for cx, cy, r in FLAG_EMBLEMS:
        box = (slice(cy - r, cy + r), slice(cx - r, cx + r))
        sub = a[box]
        red = sub[(sub[..., 0] > 170) & (sub[..., 0] > sub[..., 2] + 60)]
        cloth = np.median(red, axis=0)
        mask = ((sub[..., 0] < 150) & (sub[..., 0] < sub[..., 1] + 70)).astype(np.uint8) * 255
        m = Image.fromarray(mask).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.2))
        m = np.asarray(m).astype(float)[..., None] / 255.0
        fill = cloth + rng.normal(0, 4, sub.shape)
        out[box] = sub * (1 - m) + fill * m
    return Image.fromarray(np.clip(out, 0, 255).astype("uint8"))


def scatter_hay(img: Image.Image, size, seed: int = 3) -> Image.Image:
    """건초 조각을 무작위 자리·뒤집기로 둥근 흐린 모양으로 여럿 얹어 이음매·대칭이 안 보이게 채운다."""
    rng = np.random.default_rng(seed)
    out = Image.new("RGB", size, (190, 140, 60))
    patches = [img.crop(b) for b in HAY_PATCHES]
    for _ in range(900):
        p = patches[int(rng.integers(len(patches)))]
        if rng.random() < 0.5:
            p = p.transpose(Image.FLIP_LEFT_RIGHT)
        pw, ph = p.size
        m = Image.new("L", p.size, 0)
        ImageDraw.Draw(m).ellipse([2, 2, pw - 3, ph - 3], fill=255)
        m = m.filter(ImageFilter.GaussianBlur(4))
        out.paste(p, (int(rng.integers(-pw // 2, 160)), int(rng.integers(620, 830))), m)
    return out


def remove_horses(img: Image.Image) -> Image.Image:
    size = img.size
    hay = scatter_hay(img, size)
    shade = Image.new("L", size, 255)
    ImageDraw.Draw(shade).rectangle([0, 0, size[0], SHADE_ABOVE_Y], fill=int(255 * SHADE))
    shade = shade.filter(ImageFilter.GaussianBlur(5))
    hay = Image.composite(hay, Image.new("RGB", size, (0, 0, 0)), shade)  # 위쪽만 어둡게
    out = img.copy()
    for poly in HORSES:
        m = Image.new("L", size, 0)
        ImageDraw.Draw(m).polygon(poly, fill=255)
        m = m.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.5))
        out = Image.composite(hay, out, m)
    return out


def fix(zid: str, img: Image.Image) -> Image.Image:
    if zid == "four_garrisons_fort":
        return remove_flag_emblems(img)
    if zid == "four_garrisons_village":
        return remove_horses(img)
    return img


def build() -> None:
    os.makedirs(os.path.join(ROOT, "assets/backgrounds"), exist_ok=True)
    os.makedirs(os.path.join(ROOT, MAPS), exist_ok=True)
    for zid in L.ZONES:
        img = fix(zid, Image.open(raw_path(f"{SRC}/{L.SOURCES[zid]}")).convert("RGB"))
        img.save(os.path.join(ROOT, MAPS, f"{zid}.png"), optimize=True)
        upscale(img).save(os.path.join(ROOT, "assets/backgrounds", f"{zid}.png"), optimize=True)
        print(zid, img.size, "->", (img.width * 2, img.height * 2))


def preview() -> None:
    out = os.path.join(ROOT, "build/preview/four_garrisons")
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
