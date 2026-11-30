"""영웅 고르기 카드 그림 만들기: 새 디자인 원본(흰 바탕)에서 배경을 지우고 카드 크기로 줄인다.

  python tools/art/make_hero_cards.py [--ink] [--out <폴더>] [--only <영웅> ...] [--canvas-height <px>]
원본: assets/concept/redesign/heroes/<영웅>_pose.png (대표 자세, 1024x1536) — 없으면 <영웅>.png (A자세, 3D용)
결과: assets/ui/heroes/<영웅>.png (가로 360, 투명 바탕) — --out을 주면 그 폴더에 (비교용)
--ink: 입장 그림(수묵)과 어울리게 색을 조금 빼고 한지 빛으로 바랜다.
--only: 그 영웅만 다시 만든다 (다른 카드는 그대로).
--canvas-height: 그림이 이보다 낮으면 위를 투명하게 채워 이 높이로 (발끝은 맨 아래 그대로, 예전 카드와 같은 크기).
- 배경은 가장자리에서 이어진 흰색 + 둘러싸인 큰 순백 구멍을 지운다 (그늘 있는 흰 천은 남는다).
"""
import argparse
import os
import sys

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from recolor_saimdang import soften  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
HEROES = ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
WIDTH = 360
WHITE = 236  # 이보다 밝으면 배경 후보
PURE = 246  # 둘러싸인 구멍을 배경으로 볼 순백
HOLE_MIN = 700  # 이보다 큰 순백 구멍만 (px, 원본 크기). 동정(흰 깃)은 이보다 작다
HOLE_FILL = 0.25  # 구멍이 꽉 찬 덩어리여야 (칼날 반짝임처럼 가는 줄은 0.2 아래)
PAPER = np.array([0.96, 0.92, 0.84])
# 깃털 가닥 사이로 비친 흰 바탕: 이 칸(원본 좌표) 안의 밝은 점은 흰색을 빼서 반투명으로 (흰 옷이 없는 곳만)
UNMIX_BOXES = {
    "yi_sun_sin": [(180, 0, 420, 380), (420, 0, 540, 300), (540, 0, 620, 62)],  # 수염 없는 새 자세: 붉은 상모·공작 깃 (은빛 어깨 갑옷 x>420·y>300, 투구 꼭지·얼굴 x>540·y>62는 빼고)
}
UNMIX_FROM = 180  # 이보다 밝은(가장 어두운 채널 기준) 점만 흰색을 뺀다


def unmix_white(img: Image.Image, boxes: list) -> Image.Image:
    x = np.asarray(img.convert("RGBA")).astype(np.float32)
    for x0, y0, x1, y1 in boxes:
        c = x[y0:y1, x0:x1]
        lo = c[..., :3].min(axis=2)
        a = np.where(lo >= UNMIX_FROM, np.clip((255.0 - lo) / (255.0 - UNMIX_FROM), 0.0, 1.0), 1.0)
        keep = np.maximum(a, 1e-3)[..., None]
        c[..., :3] = np.clip((c[..., :3] - 255.0 * (1.0 - keep)) / keep, 0, 255)
        c[..., 3] = np.minimum(c[..., 3], a * 255.0)
    return Image.fromarray(x.astype(np.uint8))


def cut_out(img: Image.Image, boxes: list = []) -> Image.Image:
    a = np.asarray(img.convert("RGB")).astype(np.int16)
    light = (a.min(axis=2) >= WHITE)
    lab, _ = ndimage.label(light)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    bg = np.isin(lab, list(edge))
    # 갓끈·망토 안쪽처럼 둘러싸인 큰 순백 영역도 배경 (옷의 흰 천은 그늘이 있어 순백이 아니다)
    pure = a.min(axis=2) >= PURE
    plab, n = ndimage.label(pure & ~bg)
    if n:
        big = []
        for i, sl in enumerate(ndimage.find_objects(plab)):
            m = plab[sl] == i + 1
            if m.sum() >= HOLE_MIN and m.mean() >= HOLE_FILL:
                big.append(i + 1)
        bg |= np.isin(plab, big)
    alpha = np.where(bg, 0, 255).astype(np.uint8)
    m = Image.fromarray(alpha).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1.0))
    out = img.convert("RGBA")
    out.putalpha(m)
    if boxes:
        out = unmix_white(out, boxes)
    return out.crop(out.getbbox())


def pad_top(img: Image.Image, height: int) -> Image.Image:
    out = Image.new("RGBA", (img.width, height), (0, 0, 0, 0))
    out.paste(img, (0, height - img.height))
    return out


def ink_tone(img: Image.Image) -> Image.Image:
    rgb = img.convert("RGB")
    rgb = ImageEnhance.Color(rgb).enhance(0.72)
    x = np.asarray(rgb).astype(np.float32) / 255.0
    x = x * (0.82 + 0.18 * PAPER)  # 한지 빛으로 살짝 바램
    x = np.clip((x - 0.5) * 1.06 + 0.5, 0, 1)
    out = Image.fromarray((x * 255).astype(np.uint8)).convert("RGBA")
    out.putalpha(img.getchannel("A"))
    return out


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--ink", action="store_true")
    ap.add_argument("--out", default=os.path.join(ROOT, "assets/ui/heroes"))
    ap.add_argument("--only", nargs="*", default=HEROES)
    ap.add_argument("--canvas-height", type=int, default=0)
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    for h in a.only:
        src = os.path.join(ROOT, f"assets/concept/redesign/heroes/{h}_pose.png")  # 대표 자세 그림이 있으면 그것
        if not os.path.exists(src):
            src = os.path.join(ROOT, f"assets/concept/redesign/heroes/{h}.png")  # 없으면 A자세 (3D용)
        img = cut_out(Image.open(src), UNMIX_BOXES.get(h, []))
        if h == "shin_saimdang":  # 보라 → 연분홍·미색·진분홍 (수묵톤으로 색을 빼기 전에 해야 진한 띠가 가려진다)
            img = soften(img)
        if a.ink:
            img = ink_tone(img)
        img = img.resize((WIDTH, round(img.height * WIDTH / img.width)), Image.LANCZOS)
        if img.height < a.canvas_height:
            img = pad_top(img, a.canvas_height)
        img.save(os.path.join(a.out, f"{h}.png"), optimize=True)
        print(h, img.size)


if __name__ == "__main__":
    main()
