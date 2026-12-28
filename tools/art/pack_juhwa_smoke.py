"""경복궁 주화 연기 (35): Codex image_gen이 검은 바탕에 그린 붓 연기 세 가닥을 투명 흰 그림 한 장(세 줄)으로 묶는다.
줄마다 머리(오른쪽 실 끝)가 줄의 가운데 높이에 온다.  쓰기: python tools/art/pack_juhwa_smoke.py 원본.png assets/vfx/ally/juhwa_smoke.png"""
import sys

import numpy as np
from PIL import Image

ROWS = [(30, 312, 199), (330, 595, 477), (600, 900, 784)]  # 원본의 위, 아래, 실 끝 높이
X0, X1, HALF = 34, 1620, 158
W, H = 768, 152

src = np.asarray(Image.open(sys.argv[1]).convert("L"), dtype=np.float32)
out = Image.new("RGBA", (W, H * len(ROWS)))
for k, (top, bottom, mid) in enumerate(ROWS):
    a = np.zeros((HALF * 2, X1 - X0), np.float32)
    lo, hi = max(top, mid - HALF), min(bottom, mid + HALF)
    a[lo - mid + HALF : hi - mid + HALF] = src[lo:hi, X0:X1]
    a = np.clip((a - 8.0) / 170.0, 0.0, 1.0) * 255.0
    alpha = Image.fromarray(a.astype(np.uint8)).resize((W, H), Image.LANCZOS)
    row = Image.new("RGBA", (W, H), (255, 255, 255, 0))
    row.putalpha(alpha)
    out.paste(row, (0, k * H))
out.save(sys.argv[2], optimize=True)
