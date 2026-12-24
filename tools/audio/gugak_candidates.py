"""필요한 소리 후보 만들기 (소리 점검 12-24, 후보일 뿐 — 게임 묶음에는 아직 안 넣음). 내려받기·외부 서비스 없음.

진짜 녹음은 넷뿐이다: gugak_kill_1·2 (장구 '덩'), gugak_big_1·2 (꽹과리) — 공유마당, cut_gugak.py.
gugak_buk·pyeon·jing·gaya·bang은 저장소가 합성한 것이라 '진짜' 기준으로 쓰지 않는다.
그래서 후보 가죽·쇠 소리는 (1) 이 네 녹음에서 배음(높이·세기·줄어듦)을 재서 크기만 바꿔 다시 울리거나 (2) 녹음 자체를 빠르게·느리게 겹치고
(3) 모자란 것(밧줄 마찰·물방울·바람·부스러기)만 새로 짠다.

  python tools/audio/gugak_candidates.py <낼 폴더>
"""
import os
import sys

import numpy as np
import soundfile as sf
from scipy.signal import butter, find_peaks, sosfilt, stft

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
R = 32000
rng = np.random.default_rng(1224)


def T(s): return np.arange(int(s * R)) / R
def wav(k):
    x, sr = sf.read(os.path.join(ROOT, "assets/audio", k + ".wav"), dtype="float64", always_2d=True)
    x = x.mean(1)
    return x if sr == R else np.interp(np.arange(0, len(x), sr / R), np.arange(len(x)), x)
def bp(x, lo, hi, o=2): return sosfilt(butter(o, [lo, min(hi, R / 2 - 200)], "bp", fs=R, output="sos"), x)
def hp(x, f, o=2): return sosfilt(butter(o, f, "hp", fs=R, output="sos"), x)
def lp(x, f, o=2): return sosfilt(butter(o, f, "lp", fs=R, output="sos"), x)
def noise(n): return rng.standard_normal(n)
def unit(x): return x / (np.abs(x).max() + 1e-12)
def speed(x, k): return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)
def fit(x, s, fade=0.05):
    n = int(s * R); y = np.zeros(n); m = min(n, len(x)); y[:m] = x[:m]
    f = min(int(fade * R), m); y[m - f:m] *= np.cos(np.linspace(0, np.pi / 2, f)) ** 2
    return y
def at(parts, s):
    y = np.zeros(int(s * R))
    for t, g, x in parts:
        i = int(t * R); j = min(len(y), i + len(x))
        if j > i:
            p = x[:j - i].copy(); f = min(len(p) // 4, int(0.012 * R))  # 조각 끝을 줄여 이음매 '딱'을 없앤다
            if f: p[-f:] *= np.linspace(1, 0, f)
            y[i:j] += g * p
    return y
def soft(x, d=1.5): return np.tanh(unit(x) * d) / np.tanh(d)
def head(x): i = int(np.argmax(np.abs(x) > 0.25 * np.abs(x).max())); return x[max(i - int(0.002 * R), 0):]


def modes(x, n=26, win=1024):
    """녹음에서 배음을 잰다: [(높이, 세기, 1/e 줄어드는 초)] — 0.4초 동안 띠마다 로그 크기에 곧은 줄."""
    x = unit(head(x)); y = x[:int(0.3 * R)]
    X = np.abs(np.fft.rfft(y * np.exp(-T(len(y) / R)[:len(y)] / 0.08), 1 << 17)); f = np.fft.rfftfreq(1 << 17, 1 / R)
    d = 20 * np.log10(X / X.max() + 1e-9); pk, _ = find_peaks(d, height=-38, prominence=3, distance=int(18 / f[1]))
    pk = sorted(pk, key=lambda i: -d[i])[:n]
    F, t, Z = stft(x, R, nperseg=win, noverlap=win - 128); out = []
    for i in pk:
        a = 20 * np.log10(np.abs(Z[np.argmin(np.abs(F - f[i]))]) + 1e-9); i0 = int(a[:20].argmax()); k = np.where(a[i0:] > a[i0] - 22)[0]
        m = max(4, int(np.argmax(np.diff(k) > 1)) if (np.diff(k) > 1).any() else len(k)); s = np.polyfit(t[i0:i0 + m], a[i0:i0 + m], 1)[0]
        out.append((f[i], 10 ** (d[i] / 20), float(np.clip(-8.69 / min(s, -4), 0.012, 0.6))))
    return out


def ring(ms, s, k=1.0, damp=1.0, bend=0.0, jit=0.0):
    """배음을 다시 울린다. k 높이 배율, damp 줄어듦 배율, bend 친 순간 높았다 내려오는 몫 (가죽)."""
    t = T(s); y = np.zeros(len(t)); w = 1 + bend * np.exp(-t / 0.018)
    for f, a, d in ms:
        f = f * k * (1 + jit * rng.uniform(-1, 1))
        if f < R / 2 - 300:
            y += a * np.sin(2 * np.pi * np.cumsum(f * w) / R + rng.uniform(0, 6.28)) * np.exp(-t / (d * damp))
    return y * np.clip(t / 0.0008, 0, 1)
def skin(f0, s, dec, bend=0.12):
    """가죽 둥근 북: 원판 떨림의 비 (1, 1.59, 2.14 …), 높을수록 빨리 죽음."""
    r = [1, 1.594, 2.136, 2.296, 2.653, 2.918, 3.156, 3.501, 3.652, 4.06]
    return ring([(f0 * q, 1 / (1 + 0.55 * i), dec / (1 + 0.45 * i)) for i, q in enumerate(r)], s, 1, 1, bend, 0.01)
def stick(s, lo=500, hi=1600, dec=0.007):
    """나무채가 닿는 '딱' (400~1500Hz, 폰에서도 남는 자리)."""
    t = T(s); return unit(bp(noise(len(t)), lo, hi) * np.exp(-t / dec)) + 0.5 * ring([(780, 1, 0.012), (1240, 0.7, 0.009), (2150, 0.35, 0.006)], s)
def plate(f0, s, dec, n=18, shimmer=0.0):
    """얇은 쇠: 비가 어긋난 촘촘한 배음 + 가까운 짝의 맥놀이."""
    ms = []
    for i in range(n):
        f = f0 * (1 + 0.47 * i ** 1.17) * rng.uniform(0.93, 1.07); a = 1 / (1 + 0.18 * i); d = dec / (1 + 0.10 * i)
        ms += [(f, a, d), (f + rng.uniform(1.5, 6), a * shimmer, d)]
    return ring(ms, s)
def bells(s, n, f0=2350, dec=0.22, spread=0.3):
    return at([(rng.uniform(0, spread) * (i / n) ** 0.7, rng.uniform(0.4, 1) * (1 - 0.5 * i / n), ring([(1, 1, dec), (2.41, 0.5, dec * 0.6), (3.9, 0.25, dec * 0.35)], s, f0 * rng.uniform(0.86, 1.2))) for i in range(n)], s)
def bits(s, n, lo, hi, t0, spread):
    """부스러기: 드문드문 떨어지는 작은 조각들."""
    ps = []
    for _ in range(n):
        d = rng.uniform(0.004, 0.018); t = T(d * 6); f = rng.uniform(lo, hi)
        ps.append((t0 + rng.exponential(spread), rng.uniform(0.15, 1) ** 2, bp(noise(len(t)), f * 0.8, f * 1.25) * np.exp(-t / d)))
    return at(ps, s)
def creak(s, f0, f1, lo, hi):
    """밧줄 조임: 붙었다 미끄러지는 마찰 — 고르지 않은 톡톡을 줄 울림통에 통과시킴, 뒤로 갈수록 촘촘."""
    y = np.zeros(int(s * R)); t = 0.0
    while t < s - 0.01:
        k = t / s; y[int(t * R)] += rng.uniform(0.4, 1) * (0.3 + 0.7 * k); t += 1 / (f0 + (f1 - f0) * k ** 1.6) * rng.uniform(0.7, 1.35)
    b = sum(g * bp(y, f * 0.9, f * 1.1) for f, g in [(lo, 1.0), (lo * 1.73, 0.8), (hi, 0.6), (hi * 1.6, 0.35)])
    e = np.convolve(np.abs(y), np.exp(-T(0.03) / 0.008), "same"); return unit(b) + 0.35 * unit(bp(noise(len(y)), 900, 4200) * e)
def gust(s, lo, hi, peak, q=0.5, rate=5):
    """바람: 가운데 높이가 떠도는 띠 잡음."""
    t = T(s); n = noise(len(t)); w = lp(noise(len(t)), rate); w = 0.5 + 0.5 * unit(w); c = np.geomspace(lo, hi, 7); y = 0
    for i, f in enumerate(c): y = y + bp(n, f * (1 - q / 2), f * (1 + q / 2)) * np.exp(-((w * 6 - i) / 1.1) ** 2)
    return unit(y) * np.where(t < peak, (t / peak) ** 1.6, np.exp(-(t - peak) / (0.45 * (s - peak))))
def drops(s, n, lo, hi, t0, t1):
    """물방울: 높이가 올라가는 짧은 울림 (공기방울이 닫힘)."""
    ps = []
    for _ in range(n):
        f = rng.uniform(lo, hi); d = rng.uniform(0.006, 0.02); t = T(d * 6); ps.append((rng.uniform(t0, t1), rng.uniform(0.2, 1), np.sin(2 * np.pi * np.cumsum(f * (1 + 7 * t)) / R) * np.exp(-t / d)))
    return at(ps, s)


def build():
    dung = [wav("sfx/gugak_kill_1"), fit(wav("sfx/gugak_kill_2"), 0.4, 0.12)]  # 둘째 녹음은 0.42초에 다음 타가 들어 있다
    kk = [wav("sfx/gugak_big_1"), wav("sfx/gugak_big_2")]
    D, K = [modes(x) for x in dung], [modes(x, 34, 512) for x in kk]
    hi = [m for m in D[1] if m[0] > 260]
    o = {}
    # 1 기술용 북
    o["1_skill_drum_a"] = at([(0, 1, unit(fit(speed(head(dung[0]), 1.75), 0.2, 0.09))), (0, 0.55, stick(0.05)), (0, 0.5, unit(ring(hi, 0.2, 1.55, 0.35, 0.10)))], 0.2)
    o["1_skill_drum_b"] = at([(0, 1, unit(skin(255, 0.22, 0.05))), (0, 0.75, stick(0.06, 600, 1700, 0.009)), (0, 0.35, unit(bp(head(dung[1]), 350, 3000))[:int(0.12 * R)])], 0.22)
    # 2 답 성공
    o["2_answer_ok_a"] = at([(0, 1, unit(fit(head(kk[0]), 0.35, 0.12))), (0, 0.6, unit(ring(K[0], 0.7, 1, 2.6))), (0.07, 0.5, unit(bells(0.62, 9))), (0, 0.45, unit(head(dung[0])))], 0.75)
    o["2_answer_ok_b"] = at([(0, 0.7, unit(fit(speed(head(kk[1]), 1.06), 0.3, 0.1))), (0.11, 1, unit(fit(speed(head(kk[1]), 0.89), 0.38, 0.12))), (0.11, 0.55, unit(ring(K[1], 0.65, 0.89, 3.0))), (0.13, 0.45, unit(bells(0.6, 7, 2640))), (0.11, 0.55, unit(head(dung[1])))], 0.8)
    # 3 답 실패·필살 맞음
    t = T(1.0)
    sink = np.sin(2 * np.pi * np.cumsum(150 * (0.62 + 0.38 * np.exp(-t / 0.35))) / R) * np.exp(-t / 0.4)
    o["3_answer_fail_a"] = at([(0, 1, unit(fit(speed(head(dung[0]), 0.55), 1.0, 0.3))), (0, 0.6, stick(0.09, 420, 1300, 0.014)), (0.02, 0.5, unit(ring(K[0], 0.95, 0.40, 3.5, -0.05))), (0, 0.45, unit(sink))], 1.0)
    o["3_answer_fail_b"] = at([(0, 1, unit(skin(118, 1.0, 0.24, 0.25))), (0, 0.9, unit(speed(bp(head(dung[1]), 420, 4000), 0.8))), (0, 0.9, stick(0.09, 420, 1300, 0.016)), (0.05, 0.6, unit(ring(K[1], 0.95, 0.31, 5, 0) * np.exp(-T(0.95) / 0.5))), (0.16, 0.45, unit(speed(head(dung[1]), 0.5)))], 1.0)
    # 4 화약 폭발
    def blast(s, f, crack, tail, n):
        t = T(s); body = np.sin(2 * np.pi * np.cumsum(f * (1 + 1.6 * np.exp(-t / 0.03))) / R) * np.exp(-t / 0.13)
        mid = bp(noise(len(t)), 350, 1500) * np.exp(-t / crack); low = lp(noise(len(t)), 420) * np.exp(-t / 0.16)
        air = bp(noise(len(t)), 700, 5200) * (np.exp(-t / tail) * np.clip(t / 0.02, 0, 1))
        return soft(unit(body) + 1.5 * unit(mid) + 0.9 * unit(low) + 0.35 * unit(air) + 0.55 * unit(bits(s, n, 700, 4200, 0.13, 0.17)), 2.2)
    o["4_blast_a"] = blast(0.85, 62, 0.035, 0.2, 46)
    g = head(wav("sfx/e_gun_1"))
    o["4_blast_b"] = soft(at([(0, 1, blast(0.95, 50, 0.05, 0.26, 70)), (0, 0.7, unit(hp(speed(g, 0.62), 120))), (0.045, 0.9, unit(bp(speed(g, 0.8), 400, 2500)))], 0.95), 1.6)
    # 5 디버프 걸림·풀려남
    knock = unit(bp(head(dung[0]), 250, 2200))
    o["5_bind_a_rope"] = at([(0, 0.8, unit(creak(0.4, 45, 190, 520, 1250))), (0.33, 0.8, knock[:int(0.12 * R)])], 0.46)
    link = lambda f, d: unit(ring(K[int(f) % 2], 0.16, f / 800, d * 4, 0, 0.05))  # 고리 하나 = 꽹과리 배음을 작게·짧게
    o["5_bind_b_chain"] = at([(x, g, link(f, 0.028)) for x, g, f in [(0, .5, 900), (.05, .6, 1130), (.09, .5, 960), (.125, .7, 1240), (.155, .6, 1050), (.18, .8, 1310), (.2, .6, 1090)]] + [(0.24, 1, unit(ring(K[0], 0.24, 0.78, 0.7, 0, 0.04))), (0.24, 0.6, knock)], 0.46)
    snap = lambda s, d: unit(bp(noise(int(s * R)), 500, 5000) * np.exp(-T(s) / d))
    o["5_free_a_rope"] = at([(0, 1, snap(0.05, 0.006)), (0, 0.8, stick(0.05)), (0.012, 0.35, unit(gust(0.22, 500, 2600, 0.03, 0.6, 9))), (0.0, 0.5, unit(ring([(330, 1, .05), (497, .6, .04), (712, .4, .03)], 0.25, 1, 1, 0.5)))], 0.3)
    o["5_free_b_chain"] = at([(0, 1, unit(ring(K[1], 0.3, 1.35, 0.7, 0, 0.04))), (0, 0.8, snap(0.04, 0.004)), (0.07, .5, link(1500, .02)), (0.12, .4, link(1220, .02)), (0.17, .3, link(1650, .015)), (0.21, .22, link(1390, .015))], 0.34)
    # 6 바닥 깔림
    o["6_wet_a"] = at([(0, 0.7, unit(bp(noise(int(.8 * R)), 350, 2600) * np.minimum(T(.8) / .03, 1) * np.exp(-T(.8) / .2))), (0, 0.8, unit(drops(0.8, 60, 380, 1500, 0.02, 0.62))), (0, 0.4, knock[:int(0.1 * R)])], 0.8)
    w = [wav("sfx/mat_water_%d" % i) for i in (1, 2)]
    o["6_wet_b"] = at([(0, 1, unit(speed(w[0], 0.6))), (0.1, 0.7, unit(speed(w[1], 0.55))), (0.24, 0.5, unit(speed(w[0], 0.75))), (0, 0.4, unit(drops(0.85, 34, 500, 1900, 0.2, 0.75))), (0, .35, unit(gust(.85, 350, 1500, .15)))], 0.85)
    o["6_snow_a"] = unit(gust(0.95, 380, 2400, 0.32, 0.45, 5)) + 0.35 * unit(gust(0.95, 700, 1500, 0.4, 0.08, 4))
    o["6_snow_b"] = unit(gust(0.95, 300, 1700, 0.22, 0.6, 7)) + 0.4 * at([(0.12, 1, unit(gust(0.8, 900, 3800, 0.25, 0.3, 8)))], 0.95) + 0.12 * unit(bits(0.95, 60, 3000, 9000, 0.1, 0.3))
    # 7 심장
    h1, h2 = unit(skin(96, 0.2, 0.055, 0.2)), unit(skin(80, 0.24, 0.065, 0.2)); tk = lambda g: g * unit(bp(head(dung[0]), 380, 1300)[:int(0.05 * R)])
    o["7_heart_a"] = at([(0, 0.8, h1), (0, 1, tk(.8)), (0.2, 1, h2), (0.2, 1, tk(1.0))], 0.5)
    q = unit(fit(speed(head(dung[1]), 0.72), 0.2, 0.12))
    o["7_heart_b"] = at([(0, 1, tk(.8)), (0.21, 1, tk(1.0)), (0, 0.7, q), (0.21, 1, unit(fit(speed(head(dung[1]), 0.62), 0.26, 0.15)))], 0.5)
    # 8 째깍 (나무)
    o["8_tick_a"] = fit(ring([(1180, 1, .009), (1960, .6, .006), (3120, .4, .004), (4700, .2, .003)], 0.06) + 0.25 * snap(0.06, .0012), 0.06, .02)
    o["8_tick_b"] = fit(ring([(690, 1, .016), (1015, .5, .010), (1790, .45, .006), (2900, .25, .004)], 0.08, 1, 1, 0.04) + 0.2 * snap(0.08, .0015), 0.08, .03)
    # 9 대장 예고 원소 (예고음 위에 얇게 한 겹)
    o["9_iron_a"] = unit(ring(K[0], 0.5, 0.62, 2.2) * np.minimum(T(.5) / .05, 1)) + 0.25 * unit(gust(.5, 1200, 5200, .3, .2, 10))
    o["9_iron_b"] = unit(plate(480, 0.5, 0.17, 16, .6)) + .5 * at([(0, 1, stick(.05))], .5)
    o["9_water_a"] = unit(gust(.5, 350, 1500, .33, .5, 8)) + .6 * unit(drops(.5, 34, 420, 1300, .02, .42))
    o["9_water_b"] = at([(0, 1, unit(speed(w[1], .45))), (.02, .6, unit(ring([(300, 1, .1), (415, .7, .08), (640, .4, .05)], .45, 1, 1, .5)))], .5)
    o["9_fire_a"] = unit(gust(.5, 260, 1300, .28, .7, 18)) + .7 * unit(bits(.5, 40, 900, 4500, .03, .2))
    f = [wav("sfx/mat_fire_%d" % i) for i in (1, 2)]
    o["9_fire_b"] = at([(0, 1, unit(speed(f[0], .6))), (.1, .8, unit(speed(f[1], .7))), (0, .5, unit(bits(.5, 26, 700, 3000, .02, .2)))], .5)
    o["9_wind_a"] = unit(gust(.5, 500, 3000, .36, .3, 7)) + .4 * unit(gust(.5, 750, 1300, .36, .06, 4))
    o["9_wind_b"] = unit(gust(.55, 400, 2200, .2, .5, 11)) + .35 * at([(.15, 1, unit(gust(.4, 900, 3600, .18, .25, 9)))], .55)
    # 10 패 고름 (도장)
    paper = lambda s, d: unit(bp(noise(int(s * R)), 1200, 6500) * np.abs(lp(noise(int(s * R)), 60)) * np.exp(-T(s) / d))
    o["10_seal_a"] = at([(0, 1, unit(skin(210, .2, .03, .05))), (0, .8, stick(.06, 450, 1400, .008)), (.004, .35, paper(.1, .03)), (.17, .28, paper(.12, .05))], .32)
    b = wav("sfx/mat_brush_1")
    o["10_seal_b"] = at([(0, .45, unit(speed(b, .8))), (.13, 1, unit(fit(speed(head(dung[1]), 1.45), .17, .09))), (.13, .6, stick(.05, 450, 1400, .008)), (.2, .25, paper(.1, .04))], .34)
    return {k: finish(v) for k, v in o.items()}


def finish(x):
    x = unit(hp(x, 35)) * 0.89; n = min(int(0.06 * R), len(x) // 3)
    x[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
    return x.astype(np.float32)


if __name__ == "__main__":
    os.makedirs(sys.argv[1], exist_ok=True)
    for k, v in build().items():
        sf.write(os.path.join(sys.argv[1], k + ".wav"), v, R, subtype="PCM_16")
        print(k, "%.2f초" % (len(v) / R))
