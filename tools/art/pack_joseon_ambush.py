"""4군 매복 조선 군사 시트 (35): Codex image_gen 원본을 한 장으로 묶는다.
가로 12칸 = 오른발 달리기 4(닿음·눌림·차고 오름·뜸) · 벰 4 · 왼발 달리기 4 (벰 칸은 대마도 목책도 쓰니 자리를 옮기지 않는다), 세로 3줄 = 군사 셋(칼 · 창 · 큰 칼).
벰은 첫 원본(4 x 3칸)의 둘째 줄, 달리기는 run 원본(4 x 2칸). 달리기는 닿은 발끝을 TOES에 맞춘다 — RunGaitData.toes와 같은 값(212/256배)이라 게임에서 발이 땅에 박힌다.
쓰는 법: python tools/art/pack_joseon_ambush.py <원본 셋> <달리기 셋> <낼 곳.png>
"""
import sys
import cv2
import numpy as np
from PIL import Image

CELL = (256, 200)
FOOT = 0.94  # 칸 안에서 발이 닿는 높이
HIP = 0.45  # 칸 안에서 허리가 서는 자리 (앞으로 뻗은 칼이 들게 조금 왼쪽)
TALL = 142  # 달려나오는 첫 칸의 키 (px): 셋의 키가 같게


RUN_TALL = 330  # 달리기 원본(1024 높이)에서 TALL과 같은 키
TOES = (44, 2, -32.5)  # 닿음·눌림·차고 오름 칸의 발끝이 허리에서 앞으로 (px)
DOWN = 5  # 뜬 칸은 이만큼 낮게 (칸 px): 머리가 눌린 자세보다 9px 안에서만 오르게
PUSH_TALL = 0.98  # 차고 오름 칸의 키: 뜬 칸보다 머리가 높지 않게
HEAD = 62  # 달리기 원본에서 허리는 머리보다 이만큼 뒤


def keyed(path):
    a = np.asarray(Image.open(path).convert("RGB")).astype(np.float32)
    spill = a[..., 1] - np.maximum(a[..., 0], a[..., 2])
    alpha = np.clip(1.0 - (spill - 20.0) / 110.0, 0.0, 1.0)
    a[..., 1] = np.minimum(a[..., 1], np.maximum(a[..., 0], a[..., 2]) + 4.0)  # 초록 물 빼기
    a = np.where(alpha[..., None] < 0.02, 0, a)
    return Image.fromarray(np.dstack([a, alpha * 255.0]).astype(np.uint8), "RGBA")


def tone(im, like):
    """달리기 원본의 색을 벰 원본에 맞춘다 (Lab 평균·폭)."""
    a, b = np.asarray(im), np.asarray(like)
    m, n = a[..., 3] > 200, b[..., 3] > 200
    x, y = (cv2.cvtColor(v[..., :3].astype(np.float32) / 255, cv2.COLOR_RGB2LAB) for v in (a, b))
    x = (x - x[m].mean(0)) / x[m].std(0) * y[n].std(0) + y[n].mean(0)
    out = a.copy()
    out[..., :3] = np.clip(cv2.cvtColor(x.astype(np.float32), cv2.COLOR_LAB2RGB) * 255, 0, 255)
    return Image.fromarray(out)


def runs(sheet):
    """달리기 여덟 칸: 땅 줄은 닿은 세 칸의 가장 낮은 곳, 가로는 닿은 발끝 (뜬 칸은 머리)."""
    full = list(cells(sheet, 2))
    k = TALL / RUN_TALL
    for r in range(2):
        row = full[r * 4:r * 4 + 4]
        solid = [np.asarray(im)[..., 3] > 120 for im, _ in row]
        low = [np.nonzero(a.any(1))[0].max() for a in solid]
        ground = [at[1] + v for (_, at), v in zip(row, low)]
        for c, (im, at) in enumerate(row):
            a = solid[c]
            hip = np.median(np.nonzero(a[:60])[1]) - HEAD
            if c < 3:
                toe = np.nonzero(a[low[c] - 14:low[c] + 1].any(0))[0].max()
                print("발끝", r * 4 + c, round((toe - hip) * k, 1), "→", TOES[c])
                hip = toe - TOES[c] / k
            foot = ground[c] if c < 3 else np.median(ground[:3]) - DOWN / k
            v = k * (PUSH_TALL if c == 2 else 1.0)
            x, y = hip - CELL[0] * HIP / k, foot - at[1] - CELL[1] * FOOT / v
            big = im.transform((CELL[0] * 3, CELL[1] * 3), Image.AFFINE, (1 / k / 3, 0, x, 0, 1 / v / 3, y), Image.BICUBIC)
            yield big.resize(CELL, Image.LANCZOS)


def cells(sheet, rows=3):
    """몸마다 칸을 넘는 칼끝까지 온전히: 칸 가운데에서 이어진 덩어리만 남긴다."""
    from scipy import ndimage
    a = np.asarray(sheet)
    lab, _ = ndimage.label(a[..., 3] > 60, structure=np.ones((3, 3)))
    w, h = sheet.width / 4, sheet.height / rows
    for r in range(rows):
        for c in range(4):
            box = lab[int((r + 0.3) * h):int((r + 0.75) * h), int((c + 0.25) * w):int((c + 0.75) * w)]
            ids = np.bincount(box[box > 0])
            mine = ndimage.binary_dilation(lab == ids.argmax(), iterations=2)
            one = a.copy()
            one[~mine] = 0
            ys, xs = np.nonzero(mine)
            yield Image.fromarray(one).crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)), (xs.min(), ys.min())


def main():
    *src, out = sys.argv[1:]
    n = len(src) // 2
    sheet = Image.new("RGBA", (CELL[0] * 12, CELL[1] * n))
    for row in range(n):
        old = keyed(src[row])
        for i, im in enumerate(runs(tone(keyed(src[n + row]), old))):
            sheet.paste(im, ((i if i < 4 else i + 4) * CELL[0], row * CELL[1]))
        body = [im for im, _ in cells(old)]
        k = TALL / body[0].height
        for i, im in enumerate(body[4:8]):
            im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
            a = np.asarray(im)[..., 3] > 90
            mid = a[int(a.shape[0] * 0.45):int(a.shape[0] * 0.6)]
            hip = int(np.median(np.nonzero(mid)[1]))
            part = Image.new("RGBA", CELL)
            at = (round(CELL[0] * HIP) - hip, round(CELL[1] * FOOT) - im.height)
            if min(at) < 0 or at[0] + im.width > CELL[0]:
                print("칸을 넘침", row, i, at, im.size)
            part.paste(im, at)
            sheet.paste(part, ((4 + i) * CELL[0], row * CELL[1]))
    sheet.save(out, optimize=True)


main()
