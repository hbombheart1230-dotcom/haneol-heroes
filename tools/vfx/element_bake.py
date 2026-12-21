"""회색 명도 지도 → 원소 색 (그라데이션 맵) + 알파로 자르기·여백 4px·크기 맞춤.
쓰기: python bake.py <src.png> <out.png> <ramp> <band|square>
ramp = moss | leaves | bees (먹 → 짙은 색 → 색 → 빛, 보라·빨강 없음)."""
import sys
import numpy as np
from PIL import Image

RAMPS = {
    # 명도 0 → 1 순서의 (위치, RGB)
    "moss": [(0.0, (14, 16, 11)), (0.30, (40, 50, 30)), (0.55, (86, 94, 60)), (0.78, (142, 148, 106)), (1.0, (204, 206, 172))],
    "leaves": [(0.0, (16, 13, 10)), (0.30, (58, 42, 26)), (0.55, (120, 90, 52)), (0.78, (176, 140, 86)), (1.0, (224, 204, 160))],
    "bees": [(0.0, (14, 12, 9)), (0.30, (52, 40, 20)), (0.55, (118, 96, 52)), (0.78, (174, 148, 96)), (1.0, (232, 214, 160))],
}


def gmap(L, stops):
    out = np.zeros(L.shape + (3,))
    xs = [s[0] for s in stops]
    for c in range(3):
        out[..., c] = np.interp(L, xs, [s[1][c] for s in stops])
    return out


def main(src, dst, ramp, kind, lift="0"):
    im = np.asarray(Image.open(src).convert("RGBA")).astype(float)
    rgb, a = im[..., :3], im[..., 3]
    if a.min() > 250:  # 흰 바탕으로 온 그림: 밝기로 알파를 만든다
        L0 = (rgb * [0.299, 0.587, 0.114]).sum(-1) / 255
        a = np.clip((1.0 - L0) / 0.85, 0, 1) * 255
        rgb = np.clip((rgb - 255 * (1 - a[..., None] / 255)) / np.maximum(a[..., None] / 255, 1e-3), 0, 255)
    L = (rgb * [0.299, 0.587, 0.114]).sum(-1) / 255
    # 명도 3단 맞춤 (규칙 c-2): 몸 픽셀의 명도 순위로 먹 40% · 색 52% · 빛 8% (빛 = 가장 옅은 곳 = 비백·가장자리)
    body = a > 128
    order = np.sort(L[body])
    r = np.searchsorted(order, L) / max(order.size, 1)
    light = 1.0 - float(lift or 0.08)
    L = np.interp(r, [0.0, 0.4, light, 1.0], [0.05, 0.42, 0.8, 1.0])
    col = gmap(L, RAMPS[ramp])
    out = np.dstack([col, a]).astype(np.uint8)
    img = Image.fromarray(out, "RGBA")
    if kind != "band":  # 정사각: 중심(판정 자리)을 지키려고 자르지 않고 줄이기만
        img.resize((768, 768), Image.LANCZOS).save(dst)
        return
    bb = img.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
    img = img.crop(bb)
    w, h = img.size
    W, H = (1024, 256) if kind == "band" else (768, 768)
    k = min((W - 8) / w, (H - 8) / h)
    img = img.resize((max(1, int(w * k)), max(1, int(h * k))), Image.LANCZOS)
    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    x = 4 if kind == "band" else (W - img.size[0]) // 2
    canvas.paste(img, (x, (H - img.size[1]) // 2), img)
    canvas.save(dst)


if __name__ == "__main__":
    main(*sys.argv[1:6])
