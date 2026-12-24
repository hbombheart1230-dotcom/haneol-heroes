"""영웅 고르기 '고른 뒤 그림'(HeroData.select_art) 만들기: 흰 바탕 원본에서 배경을 지우고 서 있는 카드와 같은 크기로.

  python tools/art/make_hero_chosen.py [--src <폴더>] [--out <폴더>] [--only <영웅> ...]
원본: <src>/<영웅 파일> (1024x1536, 흰 바탕) — 기본 build/stage_src/hero_select_src/chosen (저장소 밖)
결과: assets/ui/heroes/<영웅>_chosen.png — 서 있는 카드(assets/ui/heroes/<영웅>.png)와 같은 가로·세로,
      그림 전체(효과 포함)가 들어가게 줄이고 발끝(맨 아래)을 카드 맨 아래에, 가로는 가운데.
- 배경: 가장자리에서 이어진 흰색 + 둘러싸인 큰 순백 구멍 (make_hero_cards와 같은 기준).
- 효과 끝(물보라·번개 빛·별빛·꽃잎): 배경에서 밝은 점을 따라 SOFT_REACH px 안쪽까지는 흰색을 빼서 반투명으로
  (흰 바탕 위 빛 번짐 → 어두운 화면에서도 번짐으로 보이게). 효과 안쪽의 순백 심(번개 가운데 등)은 그대로 둔다.
"""
import argparse
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_hero_cards import HOLE_FILL, HOLE_MIN, PURE, WHITE  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "..", "..", "..", "build", "stage_src", "hero_select_src", "chosen")
# 영웅: (원본 파일, 흰색을 빼는 깊이 px(원본), 밝은 점 기준) — 흰 옷이 가장자리에 닿는 영웅은 얕게
HEROES = {
    "yi_sun_sin": ("yi_sun_sin_a.png", 14, 150),  # 사용자 고름 (b는 안 씀). 물보라
    "gwanggaeto": ("gwanggaeto.png", 24, 150),  # 번개 빛
    "sejong": ("sejong.png", 24, 150),  # 별빛
    "shin_saimdang": ("shin_saimdang.png", 4, 150),  # 연한 치마가 가장자리 → 얕게 (꽃잎은 진해서 그대로)
}
# 먹 붓질의 마른 자국 사이로 비친 흰 바탕: 이 칸(원본 좌표) 안에서 둘레가 먹(어둡고 무채색)인 작은 밝은 덩어리는 흰색을 뺀다
INK_GAP_BOX = {"shin_saimdang": (640, 0, 1024, 1536)}  # 붓질은 오른쪽 (머리카락 빛은 x<640이라 칸 밖)
INK_GAP_MAX = 2500  # 이보다 큰 밝은 덩어리(치마 천)는 그대로
INK_RING_DARK = 140  # 둘레 평균 밝기(가장 밝은 채널)가 이보다 어두우면 먹
BBOX_ALPHA = 10  # 이보다 옅은 번짐은 크기 맞출 때 무시

# 밝은 살·붓털·흰 치마는 흰 바탕과 색이 가까워 함께 뚫렸다 (12-24: 세종 코·입·턱과 두루마리, 사임당 붓털·치마): 이 칸(원본 좌표)에서는
# 바탕에서 KEEP_REACH px까지만 빼고, 둘러싸인 순백도 몸으로 둔다.
KEEP_BOX = {
    "yi_sun_sin": [(640, 312, 674, 352)],  # 주먹
    "sejong": [(320, 160, 560, 480), (60, 350, 410, 750), (770, 246, 990, 440)],  # 얼굴, 두루마리, 손
    # 얼굴, 붓털 둘, 치마 접힌 흰 단 (비스듬해서 나눔), 치마 왼쪽 자락
    "shin_saimdang": [(373, 107, 610, 440), (560, 410, 730, 520), (620, 520, 730, 560),
        (176, 675, 300, 720), (205, 671, 300, 675), (232, 667, 300, 671), (256, 655, 300, 667), (30, 950, 300, 1250)],
}
KEEP_REACH = 2
# 비스듬한 밝은 몸 (순신 칼날, 광개토 창날·번개 비친 왼 소매): 이 여러모꼴들 안은 통째로 몸.
SOLID_POLY = {
    "yi_sun_sin": [[(704, 283), (741, 234), (781, 191), (834, 134), (929, 60),
        (922, 99), (859, 171), (832, 198), (807, 216), (773, 244), (740, 278), (714, 305)]],
    "gwanggaeto": [[(846, 27), (1017, 11), (888, 128), (880, 114), (860, 104), (846, 60)],
        [(252, 333), (332, 333), (330, 370), (300, 395), (255, 385)],
        [(308, 235), (316, 218), (323, 215), (340, 208), (348, 204), (356, 206), (363, 202), (369, 205), (376, 213),
            (376, 228), (386, 238), (376, 257), (340, 252)],  # 왼 주먹
        [(92, 334), (133, 302), (145, 327)],  # 창 밑동
        [(520, 166), (580, 148), (610, 140), (610, 165), (566, 180), (547, 187), (520, 194)]],  # 번개 비친 창대
}
# 손바닥 위 별빛 (세종): 둘러싸여 흰 덩어리로 남던 심을 흰색을 뺀 빛으로.
GLOW_BOX = {"sejong": [(740, 180, 860, 246)]}
GLOW_FROM = 225
# 깃털·머리카락·술 사이에 갇힌 흰 바탕 (구멍 기준 HOLE_MIN보다 작아 남던 흰 점): 이 칸에 통째로 든
# 무채색 흰 덩어리는 바탕으로 본다 (칸 밖으로 이어진 번개 심·옷은 그대로).
POCKET_BOX = {
    "yi_sun_sin": [(0, 80, 460, 400), (80, 333, 367, 533), (597, 400, 640, 523)],
    "gwanggaeto": [(140, 133, 460, 587), (704, 113, 1024, 467), (440, 133, 627, 287)],
    "shin_saimdang": [(60, 530, 380, 900), (300, 440, 390, 530)],  # 왼쪽 띠와 치마 사이
}
POCKET_FROM = 238  # 이보다 밝고
POCKET_SAT = 14  # 색이 이보다 옅은 점
POCKET_MIN = {"shin_saimdang": 300}  # 이보다 작은 덩어리는 그대로 (띠의 흰 무늬)
# 둘레가 이보다 밝은 초록 값이면 번개의 흰 심이라 그대로 (술·머리카락 둘레는 붉거나 어둡다)
POCKET_GLOW = {"gwanggaeto": 165}
POCKET_SEED = {"gwanggaeto": [(380, 270), (237, 339), (459, 368), (179, 423)]}  # 번개에 둘러싸였지만 바탕인 곳 (주먹 아래, 머리카락·손목 옆): 이 점이 든 덩어리는 뺀다
POCKET_REACH = 4  # 갇힌 흰 바탕 둘레를 반투명으로 빼는 깊이


def solid(shape: tuple, hero: str) -> np.ndarray:
    m = Image.new("1", (shape[1], shape[0]))
    for poly in SOLID_POLY.get(hero, []):
        ImageDraw.Draw(m).polygon(poly, fill=1)
    return np.asarray(m)


def in_boxes(shape: tuple, boxes: list) -> np.ndarray:
    m = np.zeros(shape, bool)
    for x0, y0, x1, y1 in boxes:
        m[y0:y1, x0:x1] = True
    return m


def pockets(cand: np.ndarray, boxes: list, least: int, green: np.ndarray, glow: float, seeds: list) -> np.ndarray:
    hit = np.zeros(cand.shape, bool)
    lab, n = ndimage.label(cand, np.ones((3, 3)))
    if n == 0 or not boxes:
        return hit
    size = np.bincount(lab.ravel())
    sure = {lab[y, x] for x, y in seeds} - {0}
    for i, (sy, sx) in enumerate(ndimage.find_objects(lab), 1):
        if size[i] >= least and any(x0 <= sx.start and sx.stop <= x1 and y0 <= sy.start and sy.stop <= y1 for x0, y0, x1, y1 in boxes):
            area = (slice(max(sy.start - 6, 0), sy.stop + 6), slice(max(sx.start - 6, 0), sx.stop + 6))
            m = lab[area] == i
            ring = ndimage.binary_dilation(m, iterations=5) & ~ndimage.binary_dilation(m, iterations=2)
            if i in sure or green[area][ring].mean() < glow:
                hit[area] |= m
    return hit


def ink_gaps(rgb: np.ndarray, cand: np.ndarray, box: tuple) -> np.ndarray:
    x0, y0, x1, y1 = box
    hit = np.zeros(cand.shape, bool)
    lab, n = ndimage.label(cand[y0:y1, x0:x1])
    hi = rgb[y0:y1, x0:x1].max(axis=2)
    for i, sl in enumerate(ndimage.find_objects(lab)):
        m = lab == i + 1
        if m[sl].sum() > INK_GAP_MAX:
            continue
        ring = ndimage.binary_dilation(m, iterations=2) & ~m
        if hi[ring].mean() < INK_RING_DARK:
            hit[y0:y1, x0:x1] |= m
    return hit


def cut_soft(img: Image.Image, reach: int, light_from: int, ink_box: tuple = None, hero: str = "") -> Image.Image:
    a = np.asarray(img.convert("RGB")).astype(np.float32)
    lo = a.min(axis=2)
    light = lo >= WHITE
    lab, _ = ndimage.label(light)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    bg = np.isin(lab, list(edge))
    pure = lo >= PURE
    plab, n = ndimage.label(pure & ~bg)
    if n:
        big = [i + 1 for i, sl in enumerate(ndimage.find_objects(plab))
               if (plab[sl] == i + 1).sum() >= HOLE_MIN and (plab[sl] == i + 1).mean() >= HOLE_FILL]
        bg |= np.isin(plab, big)
    keep_in = in_boxes(lo.shape, KEEP_BOX.get(hero, []))
    bg &= ~(keep_in & ~np.isin(lab, list(edge)))  # 몸 안에 둘러싸인 순백은 구멍이 아니다
    white = (lo >= POCKET_FROM) & (a.max(axis=2) - lo < POCKET_SAT) & ~bg & ~keep_in
    pocket = pockets(white, POCKET_BOX.get(hero, []), POCKET_MIN.get(hero, 3), a[..., 1], POCKET_GLOW.get(hero, 256),
        POCKET_SEED.get(hero, []))
    # 배경에서 밝은 점을 따라 reach 걸음 안쪽 (어두운 윤곽선을 넘지 않는다)
    soft = bg.copy()
    lightish = lo >= light_from
    step = ndimage.generate_binary_structure(2, 2)
    for i in range(reach):
        grown = ndimage.binary_dilation(soft, step) & (lightish | bg)
        soft = grown if i < KEEP_REACH else np.where(keep_in, soft, grown)
    soft &= ~(light & ~bg)  # 둘러싸인 순백 심은 그대로
    if pocket.any():
        near = pocket.copy()
        for _ in range(POCKET_REACH):
            near = ndimage.binary_dilation(near, step) & lightish
        soft |= near
    if ink_box:
        gaps = ink_gaps(a, lightish & ~bg & ~keep_in, ink_box)
        soft |= ndimage.binary_dilation(gaps) & lightish & ~keep_in
    soft |= in_boxes(lo.shape, GLOW_BOX.get(hero, [])) & (lo >= GLOW_FROM)
    body = solid(lo.shape, hero)
    soft &= ~body
    bg &= ~body
    # 흰색 빼기 (color to alpha): alpha = 가장 어두운 채널이 흰색에서 떨어진 정도
    al = np.where(soft, (255.0 - lo) / 255.0, 1.0)
    al = np.where(bg, np.minimum(al, (255.0 - lo) / 255.0), al)
    keep = np.maximum(al, 1e-3)[..., None]
    rgb = np.where(soft[..., None], np.clip((a - 255.0 * (1.0 - keep)) / keep, 0, 255), a)
    out = np.dstack([rgb, al * 255.0]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def fit(img: Image.Image, size: tuple) -> Image.Image:
    al = np.asarray(img.getchannel("A"))
    ys, xs = np.nonzero(al >= BBOX_ALPHA)
    img = img.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    k = min(size[0] / img.width, size[1] / img.height)
    w, h = max(1, round(img.width * k)), max(1, round(img.height * k))
    small = img.convert("RGBa").resize((w, h), Image.LANCZOS).convert("RGBA")  # 미리 곱한 알파로 줄여 가장자리 흰 테 없이
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    out.paste(small, ((size[0] - w) // 2, size[1] - h))
    return out


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default=os.path.normpath(SRC))
    ap.add_argument("--out", default=os.path.join(ROOT, "assets/ui/heroes"))
    ap.add_argument("--only", nargs="*", default=list(HEROES))
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    for h in a.only:
        name, reach, light_from = HEROES[h]
        card = Image.open(os.path.join(ROOT, f"assets/ui/heroes/{h}.png"))
        img = cut_soft(Image.open(os.path.join(a.src, name)), reach, light_from, INK_GAP_BOX.get(h), h)
        img = fit(img, card.size)
        img.save(os.path.join(a.out, f"{h}_chosen.png"), optimize=True)
        print(h, img.size)


if __name__ == "__main__":
    main()
