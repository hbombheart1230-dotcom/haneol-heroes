"""HUD 영웅 초상: 지금 게임 속 모델의 원화(새 디자인, assets/concept/redesign/heroes/<id>.png)에서 얼굴을 잘라
흰 바탕을 투명하게 한 정사각형 PNG로 만든다 (HeroBadge가 원으로 그린다).

  python tools/art/make_portraits.py            원화에서 새로 자름 (12-24: 원화·PIL이 그때와 달라 순신·광개토는 지금 파일과 똑같이 안 나온다. 광개토는 동정이 뚫리니 눈으로 볼 것)
  python tools/art/make_portraits.py --pockets  지금 파일에서 갇힌 흰 바탕만 뺌 (얼굴은 그대로)
출력: assets/ui/portraits/<id>.png (SIZE px). assets/concept는 APK에서 빠지므로 게임용 사본을 여기에 둔다.
옛 영웅 카드 그림(assets/ui/heroes, 수염 난 순신 등)은 쓰지 않는다 — 3D 모델과 얼굴이 다르다.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SIZE = 192
# 원화(1254²)에서 얼굴 가운데 (x, y)와 자를 한 변 (px). 머리 장식이 조금 보이고 얼굴이 원 가운데에 오게.
FACES = {
    "yi_sun_sin": (619, 212, 210),
    "gwanggaeto": (648, 240, 210),
    "sejong": (627, 190, 210),
    "shin_saimdang": (585, 165, 210),
}
WHITE = 236  # 이보다 밝은 무채색이 가장자리와 이어져 있으면 바탕으로 보고 투명하게

# 끈·머리카락에 둘러싸여 가장자리와 안 이어진 흰 바탕 (12-24: 순신 얼굴 양옆, 광개토 머리카락 사이): 원화 좌표의 칸 안에
# 통째로 든 흰 덩어리만 바탕으로 본다 (흰 깃·동정은 칸 밖).
POCKETS = {
    "yi_sun_sin": [(555, 170, 608, 275), (640, 170, 725, 275)],
    "gwanggaeto": [(540, 260, 612, 335), (686, 260, 756, 335)],
}
POCKET_MIN = 6  # 이보다 작은 덩어리는 머리카락 빛 (결과 그림 px)
POCKET_REACH = 2  # 갇힌 바탕 둘레의 흰 물을 빼는 깊이


def drop_pockets(im: Image.Image, boxes: list) -> Image.Image:
    a = np.asarray(im).astype(np.float32)
    lo, hi = a[..., :3].min(axis=2), a[..., :3].max(axis=2)
    lab, n = ndimage.label((lo >= WHITE) & (hi - lo < 18) & (a[..., 3] > 200), np.ones((3, 3)))
    hit = np.zeros(lo.shape, bool)
    for i, (sy, sx) in enumerate(ndimage.find_objects(lab), 1):
        m = lab[sy, sx] == i
        if m.sum() >= POCKET_MIN and any(x0 <= sx.start and sx.stop <= x1 and y0 <= sy.start and sy.stop <= y1 for x0, y0, x1, y1 in boxes):
            hit[sy, sx] |= m
    near = ndimage.binary_dilation(hit, np.ones((3, 3)), iterations=POCKET_REACH) & (hi - lo < 60)
    al = np.where(hit, 0.0, np.where(near, np.clip((255.0 - lo) / 150.0, 0, 1), 1.0))
    keep = np.maximum(al, 0.05)[..., None]
    rgb = np.where(near[..., None], np.clip((a[..., :3] - 255.0 * (1.0 - keep)) / keep, 0, 255), a[..., :3])
    return Image.fromarray(np.dstack([rgb, np.minimum(a[..., 3], al * 255.0)]).astype(np.uint8), "RGBA")


def portrait(hero: str, scale: float = 1.0, drop: float = 0.0, size: int = SIZE) -> Image.Image:
    """얼굴 자르기. scale·drop으로 더 넓게·아래로 (강화 패 "강건"의 상반신: tools/art/make_upgrade_icons.py)."""
    x, y, s = FACES[hero]
    s = int(s * scale)
    y += int(s * drop)
    src = Image.open(os.path.join(ROOT, f"assets/concept/redesign/heroes/{hero}.png")).convert("RGBA")
    im = src.crop((x - s // 2, y - s // 2, x + s // 2, y + s // 2)).resize((size, size), Image.LANCZOS)
    r, g, b, a = im.split()
    key = Image.merge("RGB", (r, g, b)).convert("L").point(lambda v: 255 if v >= WHITE else 0)
    sat = Image.merge("RGB", (r, g, b)).convert("HSV").split()[1].point(lambda v: 255 if v < 18 else 0)
    cand = Image.composite(key, Image.new("L", im.size, 0), sat)
    n = size
    for xy in [(i, 0) for i in range(n)] + [(0, i) for i in range(n)] + [(n - 1, i) for i in range(n)] + [(i, n - 1) for i in range(n)]:
        if cand.getpixel(xy) == 255:  # 가장자리와 이어진 흰 바탕만 (흰 깃·동정은 남긴다)
            ImageDraw.floodfill(cand, xy, 128)
    bg = cand.point(lambda v: 255 if v == 128 else 0).filter(ImageFilter.GaussianBlur(1.2))
    im.putalpha(Image.eval(bg, lambda v: 255 - v))
    return im


def pockets_only(hero: str, im: Image.Image) -> Image.Image:
    x, y, s = FACES[hero]
    k, ox, oy = SIZE / s, x - s // 2, y - s // 2
    return drop_pockets(im, [((x0 - ox) * k, (y0 - oy) * k, (x1 - ox) * k, (y1 - oy) * k) for x0, y0, x1, y1 in POCKETS[hero]])


def main() -> None:
    out = os.path.join(ROOT, "assets/ui/portraits")
    if "--pockets" in sys.argv[1:]:
        for hero in POCKETS:
            path = os.path.join(out, f"{hero}.png")
            pockets_only(hero, Image.open(path).convert("RGBA")).save(path, optimize=True)
            print(hero, "갇힌 흰 바탕")
        return
    os.makedirs(out, exist_ok=True)
    for hero in FACES:
        portrait(hero).save(os.path.join(out, f"{hero}.png"), optimize=True)
        print(hero)


if __name__ == "__main__":
    main()
