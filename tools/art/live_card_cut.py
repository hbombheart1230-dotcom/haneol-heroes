"""소개 카드 원화 자르기 (12-15): live_card.gd가 찍은 투명 바탕 온몸 → 옛 카드와 같은 틀 (머리 위부터, 정사각 1024, 아래 먹 번짐).

  python tools/art/live_card_cut.py <찍은 폴더> <출력 폴더> <id>[:full] ...

:full = 말 탄 적·큰 짐승처럼 온몸을 담는다 (portrait_render --full과 같은 뜻). 아니면 머리 위 ~ 몸 키의 SPAN까지.
아래쪽 먹 번짐은 portrait_cutout.cutout 그대로 (같은 입력 = 같은 그림).
"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from portrait_cutout import cutout  # noqa: E402

SIZE = 1024
# 사람: 머리 위부터 몸 키의 이만큼 (무릎 언저리, 아래 30%는 먹 번짐으로 사라진다).
SPAN = 0.66
SPAN_FULL = 1.0
MARGIN = 0.04


def frame(im: Image.Image, full: bool) -> Image.Image:
    a = np.asarray(im)[..., 3] > 8
    rows = np.where(a.any(1))[0]
    top, bottom = rows[0], rows[-1]
    span = int((bottom - top + 1) * (SPAN_FULL if full else SPAN))
    band = a[top:top + span]
    cols = np.where(band.any(0))[0]
    side = int(max(span, cols[-1] - cols[0] + 1) * (1 + 2 * MARGIN))
    cx = (cols[0] + cols[-1]) // 2
    y0 = top - int(side * MARGIN)
    box = (cx - side // 2, y0, cx - side // 2 + side, y0 + side)
    out = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    src = im.crop((max(box[0], 0), max(box[1], 0), min(box[2], im.width), min(box[3], im.height)))
    if not full:  # 몸 키 SPAN 아래는 버린다 (먹 번짐 아래로 다리가 비치지 않게)
        keep = top + span - max(box[1], 0)
        src = src.crop((0, 0, src.width, max(1, min(src.height, keep))))
    out.paste(src, (max(box[0], 0) - box[0], max(box[1], 0) - box[1]))
    return out.resize((SIZE, SIZE), Image.LANCZOS)


def main(argv):
    if len(argv) < 3:
        sys.exit(__doc__)
    src_dir, out_dir = argv[0], argv[1]
    os.makedirs(out_dir, exist_ok=True)
    for arg in argv[2:]:
        enemy_id, _, mode = arg.partition(":")
        im = Image.open(os.path.join(src_dir, enemy_id + ".png")).convert("RGBA")
        cutout(frame(im, mode == "full")).save(os.path.join(out_dir, enemy_id + ".png"), optimize=True)
        print(enemy_id, mode or "half")


if __name__ == "__main__":
    main(sys.argv[1:])
