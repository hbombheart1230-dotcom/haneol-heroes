"""묵포도 넝쿨 조각 (33): 있는 포도 그림(assets/props/mukpodo/landmark_grapes.png)에서 큰 잎·작은 잎·송이·알·덩굴손을 오려 한 장에 모은다. 새로 생성한 그림 없음.
python tools/art/make_vine_parts.py → assets/vfx/ally/vine_parts.png (512x512: 큰 잎 | 작은 잎 / 송이 | 알·덩굴손)"""
import cv2
import numpy as np

src = cv2.imread("assets/props/mukpodo/landmark_grapes.png", cv2.IMREAD_UNCHANGED)
CELL = 256
PARTS = [  # (다각형 — 원본 px, 칸 x, 칸 y, 칸 크기)
    ([(5, 110), (40, 30), (100, 15), (180, 35), (182, 80), (160, 96), (205, 90), (222, 130), (205, 158), (184, 174), (173, 194), (160, 180), (142, 172), (134, 200), (108, 230), (70, 240), (50, 266), (36, 245), (8, 200)], 0, 0, 256),
    ([(238, 150), (262, 134), (298, 140), (293, 110), (330, 82), (378, 86), (430, 130), (432, 168), (400, 162), (408, 200), (396, 240), (382, 266), (362, 245), (322, 228), (304, 200), (276, 206), (240, 188)], 256, 0, 256),
    ([(222, 95), (246, 95), (244, 180), (275, 212), (300, 196), (332, 230), (346, 280), (312, 312), (304, 350), (290, 370), (292, 420), (262, 436), (240, 486), (215, 524), (160, 524), (156, 474), (122, 442), (126, 400), (116, 360), (98, 310), (78, 260), (90, 226), (132, 214), (128, 196), (150, 180), (172, 196), (186, 178), (212, 160)], 0, 256, 256),
    ([(156, 462), (226, 462), (226, 522), (156, 522)], 256, 256, 128),
    ([(340, 30), (460, 30), (460, 112), (396, 112), (384, 70), (340, 50)], 384, 256, 128),
]
out = np.zeros((512, 512, 4), np.float32)
for poly, x, y, size in PARTS:
    p = np.array(poly, np.int32)
    x0, y0 = np.maximum(p.min(0), 0)
    x1, y1 = np.minimum(p.max(0), [src.shape[1], src.shape[0]])
    mask = np.zeros(src.shape[:2], np.uint8)
    cv2.fillPoly(mask, [p], 255, cv2.LINE_AA)
    part = src.astype(np.float32) / 255
    t = np.clip((part[..., 3] - .35) / .45, 0, 1)  # 둘레의 흐린 번짐은 걷는다 (오린 자국이 안 보이게)
    part[..., 3] = t * t * (3 - 2 * t)
    part[..., 3] *= cv2.GaussianBlur(mask, (0, 0), 1.0).astype(np.float32) / 255
    if size == 128 and x == 256:  # 알 하나: 둥글게
        yy, xx = np.mgrid[0:src.shape[0], 0:src.shape[1]]
        part[..., 3] *= np.clip((31 - np.hypot(xx - 191.5, yy - 490)) / 2, 0, 1)
    part[..., :3] *= part[..., 3:]
    part = part[y0:y1, x0:x1]
    k = (size - 8) / max(part.shape[:2])
    part = cv2.resize(part, None, fx=k, fy=k, interpolation=cv2.INTER_AREA if k < 1 else cv2.INTER_CUBIC)
    h, w = part.shape[:2]
    ox, oy = x + (size - w) // 2, y + (size - h) // 2
    out[oy:oy + h, ox:ox + w] = part
    print(poly[0], "칸", x, y, "자리", ox - x, oy - y, w, h, "배", round(k, 3))
a = np.clip(out[..., 3:], 0, 1)
out = np.dstack([np.where(a > 0, out[..., :3] / np.maximum(a, 1e-4), 0), a])
cv2.imwrite("assets/vfx/ally/vine_parts.png", (np.clip(out, 0, 1) * 255 + .5).astype(np.uint8))
