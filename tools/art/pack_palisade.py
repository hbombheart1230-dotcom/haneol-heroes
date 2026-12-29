"""목책 세 장 (12-29, 사용자 "화약통 같은 거 더 있나? 목책 같은 것들" — 정면만 보이는 딱지라 납작했다): Codex image_gen 원본 한 장
(#00FF00 바탕, 1536 x 1024, 왼쪽부터 솟는 중 · 서 있음 · 무너지는 중)에서 초록을 빼고 palisade_rise/stand/fall.png로 나눈다.
셋 다 같은 칸 · 같은 배율 · 같은 바닥 줄 · 같은 가운데라 바뀔 때 크기와 자리가 튀지 않는다. 둘레 번짐은 없고, 빛(왼쪽 위) 반대쪽으로
짧게 눕는 바닥 그림자를 함께 담는다. 칸을 바꾸면 scripts/fx/palisade_art.gd의 HEIGHT·FOOT도 함께 바꾼다.
쓰는 법: python tools/art/pack_palisade.py <원본.png> <낼 폴더>
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

CELL = (308, 294)      # 칸 (서 있는 목책 몸은 예전 그림과 같은 218 x 264)
TOP, FLOOR = 8, 272    # 서 있는 목책의 꼭대기, 셋이 함께 쓰는 바닥 줄
OLD = (138.0, 117.0, 93.0)  # 예전 목책 그림의 나무색 가운데 값 쪽으로 (색을 크게 바꾸지 않는다)
SHADE = (24, 18, 14)

a = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(np.float32)
spill = a[..., 1] - np.maximum(a[..., 0], a[..., 2])
alpha = np.clip(1.0 - (spill - 16.0) / 90.0, 0.0, 1.0)
a[..., 1] = np.minimum(a[..., 1], np.maximum(a[..., 0], a[..., 2]))
a = np.where(alpha[..., None] < 0.98, np.minimum(a, (26.0, 20.0, 16.0)), a)  # 가장자리는 먹 테 색으로
thirds = [round(a.shape[1] * k / 3) for k in range(4)]
boxes = []
for k in range(3):
    m = alpha[:, thirds[k]:thirds[k + 1]] > 0.5
    ys, xs = np.nonzero(m.any(1))[0], np.nonzero(m.any(0))[0]
    boxes.append((xs.min() + thirds[k], ys.min(), xs.max() + thirds[k] + 1, ys.max() + 1))
scale = (FLOOR - TOP) / (boxes[1][3] - boxes[1][1])
solid = alpha > 0.98
lum = a.mean(2, keepdims=True)
a = lum + (a - lum) * 0.82                                   # 조금 바랜 나무
a = 255.0 * (np.clip(a, 0, 255) / 255.0) ** 1.12             # 어두운 쪽을 더 깊게
tone = np.array(OLD) / np.maximum(a[solid].mean(0), 1.0)
a = np.clip(a * (0.4 + 0.6 * tone), 0, 255)
TIP = np.array((250.0, 226.0, 184.0))                         # 깎은 끝이 하얗게 뜨지 않게 밝은 쪽을 나무색으로 누른다
a = np.where(a > TIP * 0.6, TIP * (0.6 + 0.4 * (1.0 - np.exp(-(a / TIP - 0.6) / 0.4))), a)

for k, name in enumerate(("rise", "stand", "fall")):
    x0, y0, x1, y1 = boxes[k]
    u = np.linspace(-1.0, 1.0, x1 - x0)[None, :, None]
    body = np.clip(a[y0:y1, x0:x1] * (1.04 - 0.16 * u), 0, 255)  # 전체로도 오른쪽이 그늘
    im = Image.fromarray(np.dstack([body, alpha[y0:y1, x0:x1] * 255.0]).astype(np.uint8), "RGBA")
    w, h = round((x1 - x0) * scale), round((y1 - y0) * scale)
    im = im.convert("RGBa").resize((w, h), Image.LANCZOS).convert("RGBA").filter(ImageFilter.UnsharpMask(1.6, 70, 0))  # 작게 줄여도 결이 남게
    cx, high = CELL[0] / 2, h / (FLOOR - TOP)
    rx, ry = w * 0.5 - 6, w * 0.12
    def blob(steps, dx, dy, grow, blur, alpha_k):
        m = Image.new("L", CELL, 0)
        d = ImageDraw.Draw(m)
        for s in np.linspace(0.0, 1.0, steps):
            x, y, g = cx + dx * s, FLOOR - ry + dy * s, grow - 4.0 * s
            d.ellipse((x - rx - g, y - ry - g * 0.5, x + rx + g, y + ry + g * 0.5), fill=255)
        return np.asarray(m.filter(ImageFilter.GaussianBlur(blur))).astype(np.float32) / 255.0 * alpha_k
    al = 1.0 - (1.0 - blob(24, 34 * high, 8, 2, 4.0, 0.66)) * (1.0 - blob(8, 8, 5, 3, 2.5, 0.6))
    out = Image.fromarray(np.dstack([np.full(al.shape, c, np.float32) for c in SHADE] + [al * 255.0]).astype(np.uint8), "RGBA")
    out.alpha_composite(im, (round(cx - w / 2), FLOOR - h))
    edge = np.asarray(out)[..., 3]
    assert max(edge[0].max(), edge[-1].max(), edge[:, 0].max(), edge[:, -1].max()) < 6, (name, "칸을 넘는다")
    out.save("%s/palisade_%s.png" % (sys.argv[2], name), optimize=True)
    print(name, out.size, "몸", (w, h))
