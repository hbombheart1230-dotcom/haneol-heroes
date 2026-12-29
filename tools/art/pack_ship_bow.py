"""한산 학익진 뱃머리 그림 (35): Codex image_gen 원본(#00FF00 바탕)에서 초록을 빼고, 몸에 맞춰 자르고, 줄인다. 37: 지붕·계단·노를 걷어 낸 빈 갑판, 뱃머리 뒤는 마른 붓으로 그리다 만 듯 스러진다.
쓰는 법: python tools/art/pack_ship_bow.py <원본.png> <한산.png> <명량·노량.png>
"""
import sys
import cv2
import numpy as np
from PIL import Image, ImageFilter

SCALE = 900 / 1355  # 원본 → 낼 그림 (뱃머리 크기는 처음 그림 그대로)
TOP, TALL = 37, 951  # 원본에서 쓰는 높이 (지붕이 있던 때와 같은 틀: 판의 자리·포구 값이 그대로)
WIDE = 1130  # 뱃머리 쪽에서 남기는 폭 (px)
GRAIN = 0.15  # 널이 뒤로 1px 갈 때 올라가는 px
FADES = [(685, 950), (865, 1125)]  # 그림마다 스러지기 시작하는 곳, 다 스러진 곳 (한산 / 명량·노량: 화면 안으로 더 들어온다)
RIM = (30, 19, 12)  # 가장자리 먹 테 (짙은 밤색: 나무 배, 37)
RIM_WIDE = 7  # 원본에서 몸 밖으로 두르는 테의 폭 (홀수 px, 양쪽 합)

a = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(np.float32)
spill = a[..., 1] - np.maximum(a[..., 0], a[..., 2])
alpha = np.clip(1.0 - (spill - 16.0) / 90.0, 0.0, 1.0)
a[..., 1] = np.minimum(a[..., 1], np.maximum(a[..., 0], a[..., 2]))  # 초록 물 빼기
edge = np.where(alpha[..., None] < 0.98, np.minimum(a, RIM), a)  # 가장자리는 먹 테 색으로
wide = np.asarray(Image.fromarray((alpha * 255.0).astype(np.uint8)).filter(ImageFilter.MaxFilter(RIM_WIDE)).filter(ImageFilter.GaussianBlur(0.8))) / 255.0
edge = edge * alpha[..., None] + np.array(RIM) * (1.0 - alpha[..., None])  # 몸 밖으로 테 한 겹
alpha = np.maximum(alpha, wide)
im = Image.fromarray(np.dstack([edge, alpha * 255.0]).astype(np.uint8), "RGBA")
box = Image.fromarray((alpha > 0.5).astype(np.uint8) * 255).getbbox()
im = im.crop((max(box[0] - 3, 0), TOP, min(box[2] + 3, im.width), TOP + TALL))
im = im.convert("RGBa").resize((round(im.width * SCALE), round(im.height * SCALE)), Image.LANCZOS).convert("RGBA")


def fade(im, solid, gone, seed):
    """뱃머리에서 solid px 뒤부터 gone px까지, 마른 붓으로 그리다 만 듯 널의 결을 따라 스러진다."""
    h, w = im.height, im.width
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    row = y - GRAIN * (x - w)  # 널은 뒤로 갈수록 올라간다: 같은 row = 같은 결
    lo, hi = row.min(), row.max()

    def streak(step, amp, slow):
        """결마다 다른 값 (굵기 step px), 결을 따라 slow px마다 조금 달라진다."""
        n = int((hi - lo) / step) + 3
        m = int(w / slow) + 3
        g = rng.random((n, m)).astype(np.float32)
        a, b = (row - lo) / step, x / slow
        ai, bi = a.astype(int), b.astype(int)
        fa, fb = a - ai, b - bi
        fa, fb = fa * fa * (3 - 2 * fa), fb * fb * (3 - 2 * fb)
        top = g[ai, bi] * (1 - fb) + g[ai, bi + 1] * fb
        low = g[ai + 1, bi] * (1 - fb) + g[ai + 1, bi + 1] * fb
        return amp * (top * (1 - fa) + low * fa)

    back = w - x  # 뱃머리 끝에서 뒤로 온 거리
    dry = (back - solid) / float(gone - solid)
    row = row + streak(90.0, 26.0, 200.0) + streak(37.0, 11.0, 90.0)  # 결의 사이를 흩어 빗살처럼 고르지 않게
    lo, hi = row.min(), row.max()
    hair = streak(41.0, 0.42, 900.0) + streak(11.0, 0.32, 500.0) + streak(3.0, 0.26, 260.0)  # 붓털마다 닿는 길이 0~1
    reach = 0.04 + 1.05 * np.clip((hair - 0.22) / 0.56, 0.0, 1.0) ** 1.7  # 짧은 털이 많고 긴 털은 드물게
    keep = np.clip((reach - dry) / 0.07, 0.0, 1.0)
    bare = streak(2.2, 1.0, 120.0)  # 물감이 말라 결 사이로 바닥이 비친다
    keep *= np.clip((bare - 0.75 * np.clip(dry, 0.0, 1.0) ** 0.7 + 0.12) / 0.16, 0.0, 1.0)
    keep[dry <= 0.0] = 1.0
    keep[dry >= 1.0] = 0.0
    solid_px = (np.asarray(im)[..., 3] * keep > 60).astype(np.uint8)
    _, label, stats, _ = cv2.connectedComponentsWithStats(solid_px, connectivity=8)
    keep[(stats[label, cv2.CC_STAT_AREA] < 220) & (dry > 0.0) & (solid_px > 0)] = 0.0  # 따로 떨어진 점은 지운다
    out = np.asarray(im).copy()
    out[..., 3] = (out[..., 3] * keep).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


KEEP = 850  # 이보다 뒤는 성긴 붓 자국만 남는 자리: 널의 결 방향으로 늘려 붓 자국이 뻗을 길이를 낸다
back = im.crop((2, 0, im.width - KEEP, im.height)).convert("RGBa").resize((WIDE - KEEP, im.height), Image.LANCZOS).convert("RGBA")
whole = Image.new("RGBA", (WIDE, im.height))
whole.paste(back, (0, 0))
whole.paste(im.crop((im.width - KEEP, 0, im.width, im.height)), (WIDE - KEEP, 0))
im = whole
for path, (solid, gone) in zip(sys.argv[2:4], FADES):
    fade(im, solid, gone, 1592).save(path, optimize=True)
print(im.size, box)
