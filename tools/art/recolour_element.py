"""있는 대장 효과 그림을 원소색으로 물들임 (12-23 색만 바꿔 보기): 밝기 차례로 먹 → 몸색 → 밝은 색, 가장자리에 가는 먹 테. 모양·알파·크기 그대로.
python tools/art/recolour_element.py <대장> [--rim=테 굵기 배율] <그림...>"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

# 먹, 짙은 몸, 몸, 밝은 몸, 번쩍
PAL = {
    "waki": "1c2a2c 8fb5b0 d5e6e2 f3f9f7 ffffff", "kurushima": "0a1a10 1c4a30 3a7350 86b394 f7fbf7",
    "galohan": "1a0e09 4a2519 6b3a28 a47a63 e6d6c6", "murongxi": "0c2233 6fb4d8 a9daf0 e0f4fc ffffff",
    "oshiwake": "17191d 6d7883 a9b4bd dfe5e8 ffffff", "galdahap": "22323a 9fb8c4 d3e2e9 f3f8fb ffffff",
    "imanju": "0d2a38 3f93a8 86cbd6 cdeff2 ffffff", "oidang": "16240c 4f7d22 8db63a cfe07c f6fbd8",
    "jungnim": "0d2413 2e7a3c 63ad55 b8d98a f2f3c8", "mukpo": "2b1a05 a8690f e0a02a f7d06a fff4c8",
    "soda": "24140d 7a3312 eb611a f79a4a ffe0a0",  # 그늘은 표의 잿빛 대신 탄 갈색 (모래 바닥에서 잿빛이 푸르게 묻힘), --rim=2
}
AT = [0.0, 0.16, 0.5, 0.86, 1.0]  # 먹은 어두운 쪽 6분의 1쯤 (테까지 더해 5분의 1)


def run(who, p, rk=1.0):
    im = np.asarray(Image.open(p).convert("RGBA")).astype(np.float32)
    a = im[..., 3] / 255.0
    lum = im[..., :3] @ np.array([0.3, 0.59, 0.11], np.float32)
    on = a > 0.12
    if on.sum() < 50:
        return
    v = np.sort(lum[on])
    rank = np.searchsorted(v, lum, side="right") / len(v)
    lo, hi = np.percentile(v, 2), np.percentile(v, 99)
    k = 0.75 * rank + 0.25 * np.clip((lum - lo) / max(hi - lo, 1.0), 0, 1)
    k = nd.gaussian_filter(k, 0.6)
    pal = np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in PAL[who].split()], np.float32)
    out = np.stack([np.interp(k, AT, pal[:, c]) for c in range(3)], -1)
    rim = max(min(im.shape[:2]) * 0.004, 1.2) * rk
    d = nd.distance_transform_edt(a > 0.35)
    r = np.clip(1.0 - d / rim, 0, 1)[..., None] * 0.7
    out = out * (1 - r) + pal[0] * r
    Image.fromarray(np.dstack([out, im[..., 3]]).clip(0, 255).astype(np.uint8), "RGBA").save(p)


rk = [float(a[6:]) for a in sys.argv if a.startswith("--rim=")]
for f in [a for a in sys.argv[2:] if not a.startswith("--")]:
    run(sys.argv[1], f, rk[0] if rk else 1.0)
    print(sys.argv[1], f)
