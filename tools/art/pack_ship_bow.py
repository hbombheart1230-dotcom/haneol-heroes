"""한산 학익진 뱃머리 그림 (35): Codex image_gen 원본(#00FF00 바탕)에서 초록을 빼고, 몸에 맞춰 자르고, 줄인다. 37: 뒤쪽 절반을 이어 그린 온 배 (카메라가 움직여도 잘린 뒤끝이 없게).
쓰는 법: python tools/art/pack_ship_bow.py <원본.png> <낼 곳.png>
"""
import sys
import numpy as np
from PIL import Image, ImageFilter

SCALE = 900 / 1355  # 원본 → 낼 그림 (배 온 몸을 이어 그린 뒤에도 뱃머리 크기는 그대로)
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
im = im.crop((max(box[0] - 3, 0), max(box[1] - 3, 0), min(box[2] + 3, im.width), min(box[3] + 3, im.height)))
im = im.convert("RGBa").resize((round(im.width * SCALE), round(im.height * SCALE)), Image.LANCZOS).convert("RGBA")
im.save(sys.argv[2], optimize=True)
print(im.size, box)
