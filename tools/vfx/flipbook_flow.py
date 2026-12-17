"""여러 장 효과 흐름 지도 굽기 (방법 3, 12-17): 아틀라스의 칸 i → 칸 i+1 움직임을 OpenCV Farneback으로 재서
같은 칸 배치의 흐름 그림(RG = 칸 UV 단위 움직임, 0.5 = 멈춤)으로 쓴다. FlipbookFx가 칸 사이를 이 흐름으로 밀어 섞는다
(shaders/flipbook_ink.gdshader use_flow). 마지막 칸은 멈춤.

쓰임: python tools/vfx/flipbook_flow.py assets/vfx/flipbook/x.png --cols 3 --rows 2 --frames 6 --out assets/vfx/flipbook/x_flow.png
출력 줄의 flow_scale을 FlipbookData.flow_scale에 적는다.
"""
import argparse
import json

import cv2
import numpy as np
from PIL import Image


def main():
    p = argparse.ArgumentParser()
    p.add_argument("atlas")
    p.add_argument("--cols", type=int, default=3)
    p.add_argument("--rows", type=int, default=2)
    p.add_argument("--frames", type=int, default=0)
    p.add_argument("--first", type=int, default=0)
    p.add_argument("--blur", type=int, default=9, help="흐름을 부드럽게 (칸 px)")
    p.add_argument("--out", required=True)
    o = p.parse_args()
    im = np.array(Image.open(o.atlas).convert("RGBA")).astype(np.float32)
    h, w = im.shape[0] // o.rows, im.shape[1] // o.cols
    n = o.frames or (o.cols * o.rows - o.first)
    cells = []
    for i in range(o.first, o.first + n):
        r, c = divmod(i, o.cols)
        cell = im[r * h:(r + 1) * h, c * w:(c + 1) * w]
        # 모양 = 알파 × (먹 짙음 + 밝은 날): 밝기만 보면 검은 먹 몸통 움직임을 놓친다
        cells.append(np.clip(cell[..., 3], 0, 255).astype(np.uint8))
    flows = []
    for i in range(n):
        if i + 1 >= n:
            flows.append(np.zeros((h, w, 2), np.float32))
            continue
        f = cv2.calcOpticalFlowFarneback(cells[i], cells[i + 1], None, 0.5, 5, 31, 5, 7, 1.5, 0)
        if o.blur > 0:
            k = o.blur | 1
            f = cv2.GaussianBlur(f, (k, k), 0)
        flows.append(f)
    peak = max(float(np.percentile(np.abs(f), 99.5)) for f in flows) or 1.0
    scale = peak / float(max(w, h))  # 칸 UV 단위 최대 움직임
    out = np.full((im.shape[0], im.shape[1], 4), 0, np.uint8)
    out[..., 2] = 0
    out[..., 3] = 255
    out[..., 0:2] = 128
    for k, f in enumerate(flows):
        i = o.first + k
        r, c = divmod(i, o.cols)
        uv = f / np.array([w, h], np.float32) / scale  # -1..1
        enc = np.clip(uv * 0.5 + 0.5, 0, 1) * 255.0
        out[r * h:(r + 1) * h, c * w:(c + 1) * w, 0:2] = enc.round().astype(np.uint8)
    Image.fromarray(out, "RGBA").save(o.out)
    print(json.dumps({"flow_scale": round(scale, 4), "peak_px": round(peak, 1), "cell": [w, h], "out": o.out}))


if __name__ == "__main__":
    main()
