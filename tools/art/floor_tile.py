"""전장 지도의 빈 바닥에서 이음매 없는 바닥 타일을 뗀다 (적장 사냥 바닥, 12-27). 새 그림이 아니라 있는 그림에서 자른 것.
python tools/art/floor_tile.py <지도 폴더> <출력 폴더>
큰 얼룩빛은 고르게 하고, 마주 보는 끝을 가장 덜 다른 길을 따라 잇는다 (이미지 퀼팅의 이음 길)."""
import sys
import cv2
import numpy as np

LAP = 120
SPOTS = {  # 이름: (지도, 왼쪽, 위, 한 변)
    "hansan": ("hansan_1592", 450, 960, 1024),
    "manchuria": ("manchuria_395", 440, 1090, 768),
    "palace": ("gyeongbokgung_terrace", 450, 700, 1024),
    "tsushima": ("tsushima_cove", 560, 1050, 768),
    "chochungdo": ("chochungdo", 600, 1130, 768),
    "ojukheon": ("ojukheon_path", 610, 1060, 768),
    "garrisons": ("four_garrisons_forest", 620, 1320, 768),
    "mukpodo": ("mukpodo_vine_shade", 500, 1400, 1024),
    "myeongnyang": ("myeongnyang_shore", 600, 1200, 768),
    "noryang": ("noryang_burning_deck", 600, 1340, 768),
    "silla": ("silla_relief_field_camp", 620, 1360, 640),
    "yodong": ("yodong_frozen_river", 500, 900, 1024),
}


def seam(a, b):
    """a와 b가 겹친 띠 (높이 H, 폭 LAP)에서 위→아래로 가장 덜 다른 길. 반환: 길 오른쪽이 1인 부드러운 가림."""
    e = ((a - b) ** 2).sum(2)
    c = e.copy()
    for y in range(1, len(c)):
        up = np.pad(c[y - 1], 1, constant_values=np.inf)
        c[y] += np.minimum(np.minimum(up[:-2], up[1:-1]), up[2:])
    m = np.zeros(e.shape, np.float32)
    x = int(c[-1].argmin())
    for y in range(len(c) - 1, -1, -1):
        m[y, x:] = 1
        if y:
            lo = max(x - 1, 0)
            x = lo + int(c[y - 1, lo : x + 2].argmin())
    return cv2.GaussianBlur(m, (0, 0), 5)[..., None]


def wrap_x(im):
    """오른쪽 끝 LAP을 왼쪽 끝 위로 접는다: 폭이 LAP만큼 준다."""
    n = im.shape[1] - LAP
    left, right = im[:, :LAP], im[:, n:]
    m = seam(right, left)
    out = im[:, :n].copy()
    out[:, :LAP] = right * (1 - m) + left * m
    return out


def upright(src, y0, n):
    """원근으로 부채처럼 벌어진 널 선을 나란히 세운다: 세로 줄무늬가 가장 또렷해지는 벌어짐을 찾아 편다."""
    h, w = src.shape[:2]
    gray = cv2.cvtColor(src, cv2.COLOR_BGR2GRAY).astype(np.float32)
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    best, pick = -1.0, 0.0
    for k in np.arange(0, 0.41, 0.01):
        mx = (w / 2 + (xs - w / 2) * (1 + k * (ys - y0) / n)).astype(np.float32)
        g = cv2.remap(gray, mx, ys, cv2.INTER_LINEAR)[y0 : y0 + n, w // 2 - 480 : w // 2 + 480]
        v = float((g - cv2.GaussianBlur(g, (0, 0), 8)).mean(0).std())
        if v > best:
            best, pick = v, k
    print("벌어짐", round(pick, 2))
    mx = (w / 2 + (xs - w / 2) * (1 + pick * (ys - y0) / n)).astype(np.float32)
    return cv2.remap(src, mx, ys, cv2.INTER_CUBIC)


def tile(src, x, y, size):
    n = size + LAP
    im = src[y : y + n, x : x + n].astype(np.float32)
    low = cv2.GaussianBlur(im, (0, 0), 70, borderType=cv2.BORDER_REFLECT)  # 자른 곳만 본다: 난간·물가의 어두움이 끼면 끝이 밝아진다
    im = im * (low.mean((0, 1)) / np.maximum(low, 1))
    im = wrap_x(im)
    im = wrap_x(im.transpose(1, 0, 2)).transpose(1, 0, 2)
    return np.clip(im, 0, 255).astype(np.uint8)


if __name__ == "__main__":
    for name, (f, x, y, n) in SPOTS.items():
        src = cv2.imread(f"{sys.argv[1]}/{f}.png")
        t = tile(upright(src, y, n + LAP) if name in ("hansan", "noryang") else src, x, y, n)
        cv2.imwrite(f"{sys.argv[2]}/{name}.png", t)
        print(name, t.shape, t.mean((0, 1)).round())
