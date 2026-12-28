"""4군 매복 조선 군사 시트 (35): Codex image_gen 원본 셋(4 x 3칸, #00FF00 바탕)을 한 장으로 묶는다.
가로 12칸 = 달려나옴 4 · 벰 4 · 돌아감 4, 세로 3줄 = 군사 셋(칼 · 창 · 큰 칼). 칸마다 발과 허리를 맞춘다.
쓰는 법: python tools/art/pack_joseon_ambush.py <원본1> <원본2> <원본3> <낼 곳.png>
"""
import sys
import numpy as np
from PIL import Image

CELL = (256, 200)
FOOT = 0.94  # 칸 안에서 발이 닿는 높이
HIP = 0.45  # 칸 안에서 허리가 서는 자리 (앞으로 뻗은 칼이 들게 조금 왼쪽)
TALL = 142  # 달려나오는 첫 칸의 키 (px): 셋의 키가 같게


def keyed(path):
    a = np.asarray(Image.open(path).convert("RGB")).astype(np.float32)
    spill = a[..., 1] - np.maximum(a[..., 0], a[..., 2])
    alpha = np.clip(1.0 - (spill - 20.0) / 110.0, 0.0, 1.0)
    a[..., 1] = np.minimum(a[..., 1], np.maximum(a[..., 0], a[..., 2]) + 4.0)  # 초록 물 빼기
    a = np.where(alpha[..., None] < 0.02, 0, a)
    return Image.fromarray(np.dstack([a, alpha * 255.0]).astype(np.uint8), "RGBA")


def cells(sheet):
    """몸마다 칸을 넘는 칼끝까지 온전히: 칸 가운데에서 이어진 덩어리만 남긴다."""
    from scipy import ndimage
    a = np.asarray(sheet)
    lab, _ = ndimage.label(a[..., 3] > 60, structure=np.ones((3, 3)))
    w, h = sheet.width / 4, sheet.height / 3
    for r in range(3):
        for c in range(4):
            box = lab[int((r + 0.3) * h):int((r + 0.75) * h), int((c + 0.25) * w):int((c + 0.75) * w)]
            ids = np.bincount(box[box > 0])
            mine = ndimage.binary_dilation(lab == ids.argmax(), iterations=2)
            one = a.copy()
            one[~mine] = 0
            ys, xs = np.nonzero(mine)
            yield Image.fromarray(one).crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))


def main():
    *src, out = sys.argv[1:]
    sheet = Image.new("RGBA", (CELL[0] * 12, CELL[1] * len(src)))
    for row, path in enumerate(src):
        body = list(cells(keyed(path)))
        k = TALL / body[0].height
        for i, im in enumerate(body):
            im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
            a = np.asarray(im)[..., 3] > 90
            mid = a[int(a.shape[0] * 0.45):int(a.shape[0] * 0.6)]
            hip = int(np.median(np.nonzero(mid)[1]))
            at = (i * CELL[0] + round(CELL[0] * HIP) - hip, round(row * CELL[1] + CELL[1] * FOOT) - im.height)
            lost = max(at[1] * -1 + row * CELL[1], 0), max(i * CELL[0] - at[0], 0), max(at[0] + im.width - (i + 1) * CELL[0], 0)
            if any(lost):
                print("칸을 넘침", row, i, lost)
            part = Image.new("RGBA", CELL)
            part.paste(im, (at[0] - i * CELL[0], at[1] - row * CELL[1]))
            sheet.paste(part, (i * CELL[0], row * CELL[1]))
    sheet.save(out, optimize=True)


main()
