"""필살 마지막 타의 큰 획 셋 (12-23 사용자 "보면 다 너무 시커멓지 않니?"): 원소색이 몸, 먹은 가는 테와 마르는 끝에만 (다섯에 하나 아래).
있는 붓 획 그림(와키 wind_stroke, 우리 것)의 꼴·알파만 빌려 두 배로 키우고, 붓털 결을 코드로 그어 원소색을 입힌다 (새 이미지 생성 없음).
python tools/art/pilsal_strokes.py  → assets/vfx/enemy/pilsal/{surge,snow,scythe,earth,moss,powder}.png"""
import numpy as np
from PIL import Image, ImageFilter

SRC = "assets/vfx/enemy/waki/wind/wind_stroke.png"
OUT = "assets/vfx/enemy/pilsal/"
W = 2048
# 몸 · 그늘 · 밝은 결(거품·눈·날) · 먹 / 밝은 결 문턱 · 날 (한쪽 가장자리가 밝은 폭) · 털 결 세기 (눈은 결 대신 뭉게뭉게한 덩이)
LOOK = {
    "surge": ((20, 106, 82), (8, 68, 54), (230, 246, 236), (14, 30, 26), 0.66, 0.20, 0.8),
    "snow": ((222, 234, 244), (158, 186, 208), (255, 255, 255), (44, 56, 72), 0.62, 0.22, 0.0),
    "scythe": ((96, 136, 62), (52, 88, 40), (246, 238, 212), (24, 34, 18), 0.80, 0.42, 1.0),
    "earth": ((150, 96, 74), (107, 58, 40), (239, 226, 212), (31, 18, 12), 0.72, 0.16, 0.9),
    "moss": ((122, 166, 46), (74, 118, 32), (240, 248, 205), (22, 36, 12), 0.68, 0.20, 0.8),
    "powder": ((235, 97, 26), (118, 112, 108), (255, 209, 128), (61, 59, 59), 0.72, 0.18, 0.9),
}


def rows(rng, n, m, soft):
    """m줄 × n칸의 부드러운 잡음 (0~1)."""
    a = np.pad(rng.random((m, n)), ((0, 0), (soft, soft)), mode="wrap")
    k = np.hanning(2 * soft + 1)
    a = np.array([np.convolve(r, k / k.sum(), "valid") for r in a])
    return (a - a.min()) / (a.max() - a.min())


def make(name, seed):
    body, shade, light, ink, cut, blade, comb = LOOK[name]
    src = Image.open(SRC).convert("RGBA")
    H = round(src.height * W / src.width)
    im = np.asarray(src.resize((W, H), Image.LANCZOS)).astype(float)
    al = im[..., 3] / 255.0
    lum = im[..., :3].mean(-1) / 255.0
    ys = np.arange(H)[:, None]
    solid = al > 0.35
    top = np.where(solid.any(0), solid.argmax(0), H // 2).astype(float)
    bot = np.where(solid.any(0), H - 1 - solid[::-1].argmax(0), H // 2 + 1).astype(float)
    k = np.hanning(481); k /= k.sum()  # 길게 고른다: 가장자리 굴곡을 결이 따라 출렁이면 마노·비단처럼 보였다 (12-23 영상)
    top = np.convolve(np.pad(top, 240, "edge"), k, "valid")
    bot = np.convolve(np.pad(bot, 240, "edge"), k, "valid")
    v = np.clip((ys - top) / np.maximum(bot - top, 4.0), 0.0, 1.0)  # 획 폭 안의 자리
    u = np.arange(W)[None, :] / (W - 1)
    rng = np.random.default_rng(seed)
    # 붓털: 폭을 가로지르는 가는 결이 길 따라 천천히 바뀐다
    def bristle(cells, keys, soft):
        t = rows(rng, cells, keys, soft)
        x = np.broadcast_to(u, v.shape) * (keys - 1); i = np.minimum(x.astype(int), keys - 2); f = x - i
        c = np.minimum((v * (cells - 1)).astype(int), cells - 1)
        return t[i, c] * (1 - f) + t[i + 1, c] * f
    fine, wide = bristle(210, 26, 2), bristle(36, 9, 3)
    def clump(n):  # 뭉게뭉게한 덩이 (눈): 큰 것부터 잔 것까지 겹친 잡음
        t = np.zeros((H, W)); amp = 1.0
        for o in range(4):
            g = rng.random((max(2, n * 2 ** o * H // W + 2), n * 2 ** o + 2))
            t += amp * np.asarray(Image.fromarray((g * 255).astype("uint8")).resize((W, H), Image.BICUBIC)) / 255.0
            amp *= 0.55
        return (t - t.min()) / (t.max() - t.min())
    puff = clump(16)
    mix = lambda a, b, t: a * (1 - t[..., None]) + np.array(b, float) * t[..., None]
    col = np.broadcast_to(np.array(body, float), (H, W, 3)).copy()
    col = mix(col, shade, np.clip(((wide if comb > 0 else puff * 0.6 + wide * 0.35 + v * 0.18) - 0.42) * 2.4, 0, 1) * 0.85)
    col = mix(col, shade, np.clip((bristle(120, 18, 1) - 0.52) * 4.0, 0, 1) * (0.6 * comb if comb > 0 else 0.55))  # 털마다 젖은 정도가 다르다
    bright = np.clip(((fine * 0.6 + wide * 0.25 if comb > 0 else (1 - puff) * 0.6 + fine * 0.38) + lum * 0.45 - cut) * (6.0 if comb > 0 else 3.0), 0, 1)
    col = mix(col, light, bright)
    if blade > 0.0:  # 한쪽 가장자리: 낫의 한지빛 날 · 물살 앞머리 거품 · 눈사태 앞머리
        edge = np.clip((v - (1.0 - blade)) / (blade * 0.55), 0, 1) * np.clip((0.99 - v) / 0.05, 0, 1)
        col = mix(col, light, edge * np.clip((0.65 if name == "scythe" else 0.2) + fine * 0.75, 0, 1))
    rim = np.clip((np.abs(v - 0.5) * 2 - 0.84) / 0.07, 0, 1) * np.clip((bristle(7, 22, 2) - 0.30) * 2.2, 0, 1)
    dry = np.clip((u - 0.72) / 0.28, 0, 1) * np.clip((fine - 0.42) * 5, 0, 1) * 0.9
    root = np.clip((0.10 - u) / 0.10, 0, 1) * np.clip((fine - 0.5) * 5, 0, 1) * 0.8
    hair = np.clip((bristle(170, 11, 1) - 0.80) * 9, 0, 1) * np.clip((u - 0.12) / 0.3, 0, 1) * 0.8 * comb  # 몸 속 가는 먹 털
    dark = np.clip(rim * 0.95 + dry + root + hair, 0, 1)
    col = mix(col, ink, dark)
    gap = np.clip((bristle(260, 14, 1) - (0.80 if comb > 0 else 0.92)) * 8, 0, 1) * np.clip((u - 0.45) / 0.4, 0, 1)  # 마른 붓: 뒤로 갈수록 털 사이가 빈다
    a = np.clip(al * 1.15, 0, 1) * (1 - 0.85 * gap)
    out = Image.fromarray(np.dstack([np.clip(col, 0, 255), a * 255]).astype("uint8"), "RGBA")
    out.save(OUT + name + ".png", optimize=True)
    m = (a > 0.4)
    print(name, out.size, "먹 몫 %.2f 평균 밝기 %.0f" % ((dark[m] > 0.5).mean(), col[m].mean()))


for i, n in enumerate(LOOK):
    make(n, 7 + i)
