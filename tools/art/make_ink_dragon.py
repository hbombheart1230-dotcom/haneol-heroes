"""오죽헌 꿈속 검은 용 (33): 순신 해룡 손그림(haeryong_body_ink·haeryong_head_ink)에서 흰 물마루를 걷고 먹 번짐 테두리를 두른 먹빛 사본.
새로 생성한 그림 없음. python tools/art/make_ink_dragon.py → assets/vfx/ally/ink_dragon_body.png · ink_dragon_head.png"""
import cv2
import numpy as np

SRC, OUT = "assets/vfx/yi/haeryong_%s_ink.png", "assets/vfx/ally/ink_dragon_%s.png"
rng = np.random.default_rng(1504)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def noise(h, w, cx, cy):
    n = cv2.resize(rng.random((max(h // cy, 2), max(w // cx, 2))).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC)
    return np.clip(n, 0, 1)


def ink(name, pad, keep_light, spine):
    im = cv2.imread(SRC % name, cv2.IMREAD_UNCHANGED).astype(np.float32) / 255
    im = cv2.copyMakeBorder(im, pad, pad, 0, 0, cv2.BORDER_CONSTANT)
    h, w = im.shape[:2]
    g = im[..., :3] @ np.array([.114, .587, .299], np.float32)
    chroma = im[..., :3].max(2) - im[..., :3].min(2)
    foam = smooth(.5, .8, g) * (1 - smooth(.2, .4, chroma))  # 흰 물마루 = 밝고 색이 없음
    foam = np.maximum(foam, cv2.dilate(foam, np.ones((3, 3))) * .85)
    body = im[..., 3] * (1 - foam)
    solid = cv2.morphologyEx((body > .35).astype(np.uint8), cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (13, 13)))
    solid = cv2.morphologyEx(solid, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9)))
    solid = np.maximum(cv2.GaussianBlur(solid.astype(np.float32), (0, 0), 1.0), body)
    light = keep_light(h, w)  # 이빨·눈처럼 흰빛을 남길 곳
    a = np.maximum(solid * im[..., 3], im[..., 3] * light)
    if not spine:  # 목 끝은 몸통 속으로 사라지게
        a = a * smooth(w * .08, w * .34, np.arange(w))[None, :]
    # 어두운 먹 + 비늘 사이 옅은 먹 (흰색은 남길 곳만)
    tone = .09 + .74 * np.power(np.minimum(g, .62), .85)
    if spine:  # 짙은 먹 골과 옅은 먹 비늘 테: 좁은 잿빛 하나로 눌리면 고무관 같다 (35). 배 쪽은 옅게, 등 쪽은 짙게
        g = np.maximum(g, cv2.GaussianBlur(g, (0, 0), 1.2))
        tone = .08 + .66 * np.power(np.clip((g - .06) / .58, 0, 1), 1.1) * (.72 + .4 * np.linspace(0, 1, h)[:, None])
    tone = tone * (1 - (.3 + .3 * noise(h, w, 30, 12)) * foam * (1 - light)) * (1 - light) + np.clip(g, 0, 1) * light
    # 먹 번짐 테두리: 몸 바깥으로 고르지 않게 스며 나간 옅은 먹 + 등 쪽으로 삐친 붓 결
    hard = (a > .4).astype(np.float32)
    dist = cv2.distanceTransform((1 - hard).astype(np.uint8), cv2.DIST_L2, 5)
    reach = pad * (.25 + .75 * noise(h, w, 26, 9))
    bleed = np.clip(1 - dist / np.maximum(reach, 1), 0, 1) ** 1.5 * (.35 + .4 * noise(h, w, 9, 6))
    if spine:
        streak = noise(h, w, 15, h) * (.45 + .4 * noise(h, w, 70, h))
        up = np.arange(h)[:, None] < h * .5
        bleed = np.maximum(bleed, np.where(up, np.clip(1 - dist / np.maximum(pad * 1.7 * streak, 1), 0, 1) ** .7 * .8, 0))
    ends = im[..., 3].max(0) if spine else np.ones(w, np.float32)
    bleed *= cv2.GaussianBlur(ends[None, :], (0, 0), 8) if spine else smooth(w * .1, w * .38, np.arange(w))[None, :]
    alpha = a + (1 - a) * bleed
    t = np.where(alpha > .001, (tone * a + .1 * (1 - a) * bleed) / np.maximum(alpha, .001), .1)
    out = np.dstack([t * .97, t * .99, t, alpha])
    cv2.imwrite(OUT % name, (np.clip(out, 0, 1) * 255 + .5).astype(np.uint8))
    print(name, w, h)


def face(h, w):
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    x, y = x / w, (y - 14) / (h - 28)
    mouth = smooth(.69, .74, x) * smooth(.3, .4, y)
    eye = np.clip(1 - np.hypot((x - .74) / .035, (y - .37) / .05), 0, 1) ** .4
    return np.clip(mouth * .9 + eye, 0, 1)


ink("body", 16, lambda h, w: np.zeros((h, w), np.float32), True)
ink("head", 14, face, False)
