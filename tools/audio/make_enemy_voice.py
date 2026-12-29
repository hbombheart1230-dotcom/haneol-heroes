"""적 예고 소리 일곱(tell_*, 지옥에서 바닥 예고 대신)의 "부욱"(사용자 37, 한산 정예·와타나베 = tell_slam): 저음 한 음만 미끄러지는 합성음 →
저장소의 녹음 소리로. 갑옷·칼·발 디딤·나무·밧줄처럼 손에 잡히는 짧은 소리이고, 재질과 박자(한 번·두 번·세 번)로 서로 갈라진다.
북·징·쇠 울림은 쓰지 않는다 (북잡이 박자·반격과 헷갈림).
재료는 저장소의 CC0 녹음뿐 (받는 것 없음, README 외부 자산 표).
크기: 예전 파일에서 잰 들리는 세기에 맞춘다 → 묶음의 volume_db·trim_db는 그대로. 들리는 세기 = 이어폰(온 대역)과
폰 스피커(300Hz 위) LUFS의 가운데: 예전 것은 거의 저음뿐이라 온 대역만 맞추면 폰에서 20dB 가까이 커진다.

  python tools/audio/make_enemy_voice.py [나올 폴더]   # 없으면 assets/audio에 덮어씀
"""
import os
import sys
import wave

import numpy as np
import pyloudnorm as pyln
from scipy.signal import butter, sosfilt

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
A = os.path.join(ROOT, "assets/audio")
SR = 32000
PEAK = 0.93

## 나올 파일 → (들리는 세기, 길이 초, 겹 [(재료, 빠르기, 시작 초, dB, 아래 Hz, 위 Hz, 잦아듦 초)]). 겹마다 꼭대기를 1로 맞춘 뒤 dB.
RECIPES = {
    # 예고: 땅 내리침 = 갑옷 입은 몸이 무겁게 디딤
    "sfx/tell_slam_1": (-19.2, 0.30, [("sfx_rich/armor_rise_1", 0.9, 0, 0, 70, 5000, 0.12), ("sfx_rich/body_fall_1", 0.9, 0.05, -3, 120, 2500, 0.10)]),
    # 활 = 활대가 버티는 나무 삐걱 (한 번 짧게 갈라짐)
    "sfx/tell_shoot_1": (-23.9, 0.24, [("sfx_rich/mat_blade_4", 0.75, 0, 0, 200, 5000, 0.10)]),
    # 넓게 퍼짐 = 돌 부스러기가 구름
    "sfx/tell_shockwave_1": (-18.1, 0.34, [("sfx/mat_blunt_1", 0.65, 0, 0, 200, 4000, 0.60), ("sfx/mat_blunt_1", 0.5, 0.05, -2, 150, 3000, 0.60), ("sfx_rich/thud_2", 0.75, 0, -12, 90, 900, 0.10)]),
    # 휘두름 = 칼집에서 빠지는 칼
    "sfx/tell_cone_1": (-14.4, 0.30, [("sfx/e_windup_2", 0.8, 0, 0, 900, 9000, 0.25), ("sfx/mat_brush_2", 0.9, 0, -4, 200, 2500, 0.10)]),
    # 달려듦 = 발 구르기 두 번
    "sfx/tell_charge_1": (-22.9, 0.33, [("sfx_rich/mat_brush_1", 0.85, 0, -2, 150, 5000, 0.06), ("sfx_rich/thud_3", 0.9, 0, -11, 100, 2000, 0.05),
        ("sfx_rich/mat_brush_2", 0.85, 0.15, 0, 150, 5000, 0.06), ("sfx_rich/thud_3", 0.8, 0.15, -9, 100, 2000, 0.05)]),
    # 끌어당김 = 밧줄이 팽팽해지며 나무에 걸림 (잘게 세 번)
    "sfx/tell_pull_1": (-14.5, 0.33, [("sfx/w_spear_2", 1.2, 0, -3, 500, 6000, 0.025), ("sfx/w_spear_2", 1.1, 0.09, -2, 500, 6000, 0.025),
        ("sfx_rich/mat_blunt_4", 1.0, 0.18, 0, 400, 5000, 0.05), ("sfx/mat_brush_1", 0.7, 0, -8, 250, 4000, 0.30)]),
    # 찌름 = 창 자루를 고쳐 잡음 (나무 한 번)
    "sfx/tell_thrust_1": (-14.9, 0.20, [("sfx/w_spear_1", 0.95, 0, 0, 150, 6000, 0.05), ("sfx/w_scroll_2", 1.0, 0, -6, 300, 6000, 0.05)]),
}


def load(p):
    w = wave.open(os.path.join(A, p + ".wav"))
    assert w.getframerate() == SR and w.getnchannels() == 1
    return np.frombuffer(w.readframes(-1), "<i2") / 32768.0


def onset(x):
    return x[max(int(np.argmax(np.abs(x) > 0.2 * np.abs(x).max())) - 60, 0):]


def lufs(x):
    """level_bank.py와 같은 자: K 가중 뒤 가장 큰 0.4초."""
    for f in pyln.Meter(SR)._filters.values():
        x = f.apply_filter(x)
    n = int(0.4 * SR)
    x = np.pad(x, (0, max(n - len(x), 0)))
    c = np.cumsum(np.r_[0, x * x])
    return -0.691 + 10 * np.log10(max(((c[n:] - c[:-n]) / n).max(), 1e-12))


def loud(x):
    return (lufs(x) + lufs(sosfilt(butter(4, 300, "high", fs=SR, output="sos"), x))) / 2


def make(want, sec, layers):
    y = np.zeros(int(sec * SR))
    for src, k, at, db, lo, hi, decay in layers:
        x = load(src)
        x = onset(np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x))
        x = sosfilt(butter(2, [lo, hi], "band", fs=SR, output="sos"), x) * np.exp(-np.arange(len(x)) / (decay * SR))
        i = int(at * SR)
        x = x[:len(y) - i]
        y[i:i + len(x)] += x / np.abs(x).max() * 10 ** (db / 20)
    y *= np.minimum(1.0, np.arange(len(y))[::-1] / (0.05 * SR)) * np.minimum(1.0, np.arange(len(y)) / (0.001 * SR))
    for _ in range(4):  # 크기를 맞추고 꼭대기만 둥글게 누름
        y *= 10 ** ((want - loud(y)) / 20)
        y = np.where(np.abs(y) > 0.6, np.sign(y) * (0.6 + (PEAK - 0.6) * np.tanh((np.abs(y) - 0.6) / (PEAK - 0.6))), y)
    return y


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else A
    made = {k: make(*r) for k, r in RECIPES.items()}  # 다 만든 뒤 쓴다
    for k, y in made.items():
        p = os.path.join(out, k + ".wav")
        os.makedirs(os.path.dirname(p), exist_ok=True)
        with wave.open(p, "wb") as w:
            w.setparams((1, 2, SR, 0, "NONE", ""))
            w.writeframes((y * 32767).astype("<i2").tobytes())
        print("%-24s %5.1f 꼭대기 %.2f  %.2f초" % (k, loud(y), np.abs(y).max(), len(y) / SR))
