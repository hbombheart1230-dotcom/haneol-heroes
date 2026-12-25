"""영웅이 맞는 소리 (12-25 "언제 맞았는지를 잘 모르겠어"): 내 명중음과 같은 묶음의 짧은 '퍽' 넷(결이 제각각) → 둔한 두 박자 '둑-둑' 하나로.

내 공격 소리는 모두 한 번에 울리고 밝다(1.5kHz 위). 맞음만 두 박자(95ms, 진동 무늬 hurt_cue.tres와 같은 박자)이고 어둡다.
폰 스피커가 못 내는 150Hz 아래는 줄이고 250~900Hz 몸통을 채운다. 재료는 저장소의 CC0 소리뿐 (받는 것 없음):
sfx_rich/thud_1(몸통) + sfx_rich/body_fall_1(살). 네 파일은 같은 소리를 음높이만 ±3% 다르게 (외우는 소리가 되게).

  python tools/audio/make_hurt_body.py   # 네 파일을 덮어씀. 그 뒤 python tools/audio/level_bank.py --write
"""
import os
import wave

import numpy as np
from scipy.signal import butter, sosfilt

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
A = os.path.join(ROOT, "assets/audio")
OUT = [("sfx/hurt_1.wav", 1.0), ("sfx/hurt_2.wav", 0.97), ("sfx_rich/hurt_1.wav", 1.03), ("sfx_rich/hurt_2.wav", 0.985)]
SR = 32000
BEAT = 0.095


def load(p):
    w = wave.open(os.path.join(A, p))
    assert w.getframerate() == SR and w.getnchannels() == 1
    return np.frombuffer(w.readframes(-1), "<i2") / 32768.0


def speed(x, k):
    return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)


def onset(x):
    return x[max(int(np.argmax(np.abs(x) > 0.25 * np.abs(x).max())) - 40, 0):]


def band(x, lo, hi):
    return sosfilt(butter(2, [lo, hi], "band", fs=SR, output="sos"), x)


def beat(k):
    a, b = onset(speed(load("sfx_rich/thud_1.wav"), k)), onset(speed(load("sfx_rich/body_fall_1.wav"), k * 1.1))
    n = int(0.2 * SR)
    a, b = (np.pad(x, (0, n))[:n] / np.abs(x).max() for x in (a, b))
    y = band(a + 0.7 * b, 130, 1300) * np.exp(-np.arange(n) / (0.05 * SR))
    return np.tanh(2.2 * y / np.abs(y).max())  # 배음을 조금 (작은 스피커에서도 몸통이 들리게)


for path, k in OUT:
    b = beat(k)
    y = np.zeros(int(0.36 * SR))
    y[:len(b)] += b
    i = int(BEAT * SR)
    y[i:i + len(b)] += 0.95 * b
    y *= np.minimum(1.0, np.arange(len(y))[::-1] / (0.03 * SR))
    y *= 0.93 / np.abs(y).max()
    w = wave.open(os.path.join(A, path), "wb")
    w.setparams((1, 2, SR, 0, "NONE", ""))
    w.writeframes((y * 32767).astype("<i2").tobytes())
    w.close()
