"""광폭 함성을 게임에 (사용자 2026-12-04 "광폭 모션이랑 함성 막 지르는거 넣어줘"): frenzy_cry.json
(쓰임 → [[원본, 반음, 최대 초, 큰 소리(0/1)], ...]) → assets/audio/voice/<쓰임>_<n>.wav + .import (무압축, 32kHz 모노 16비트),
sfx_bank.tres에 v_<쓰임> 묶음(음량·우선·동시 수는 json "bank")을 넣거나 같은 수면 소리만 새로 쓴다.
원본은 깃 밖 build/grunt_src/p1_yelling ("male grunt/yelling sounds", CC0 — README 외부 자산). 말소리 없는 외침만.
큰 소리(우두머리): 낮춘 소리 + 5반음 더 낮춘 겹(0.45) + 짧은 방 울림 네 번. 인자: 저장소 경로, picks json."""
import hashlib, json, pathlib, random, sys
import numpy as np, librosa, soundfile as sf, scipy.signal as ss

R = pathlib.Path(sys.argv[1])
PICKS = json.loads(pathlib.Path(sys.argv[2]).read_text(encoding="utf-8"))
SRC = pathlib.Path(r"C:\Haneol-Heroes\build\grunt_src\p1_yelling\x\yelling sounds")
VO = R / "assets/audio/voice"
SR = 32000
rnd = random.Random(20261204)
ALPHA = "abcdefghijklmnopqrstuvwxy"
DIG = ALPHA + "012345678"


def uid() -> str:
    return "uid://" + rnd.choice(ALPHA) + "".join(rnd.choice(DIG) for _ in range(12))


def cut(name, semi, mx, hp=120, lp=0):
    y, _ = librosa.load(SRC / name, sr=SR, mono=True)
    rms = librosa.feature.rms(y=y, frame_length=512, hop_length=128)[0]
    on = np.where(rms >= 0.2 * rms.max())[0]
    a, b = on[0] * 128, min((on[-1] + 4) * 128, y.size)
    y = y[max(0, a - int(0.01 * SR)):b][: int(mx * SR)]
    if semi:
        y = librosa.effects.pitch_shift(y, sr=SR, n_steps=float(semi))
    y = ss.sosfilt(ss.butter(2, hp, "highpass", fs=SR, output="sos"), y)
    if lp:
        y = ss.sosfilt(ss.butter(2, lp, "lowpass", fs=SR, output="sos"), y)
    return y


def render(name, semi, mx, big):
    if big:
        a = cut(name, semi, mx, hp=90, lp=6000)
        b = cut(name, semi - 5, mx, hp=70, lp=3000)
        n = max(a.size, b.size)
        y = np.zeros(n)
        y[: a.size] += a / (np.max(np.abs(a)) + 1e-9)
        y[: b.size] += 0.45 * b / (np.max(np.abs(b)) + 1e-9)
        ir = np.zeros(int(0.25 * SR))
        ir[0] = 1.0
        for d, g in ((0.031, 0.35), (0.067, 0.25), (0.113, 0.15), (0.171, 0.08)):
            ir[int(d * SR)] = g
        y = ss.fftconvolve(y, ir)[: n + int(0.2 * SR)]
    else:
        y = cut(name, semi, mx)
    f = min(int(0.08 * SR), y.size // 3)
    y[-f:] *= np.linspace(1, 0, f)
    y[: int(0.004 * SR)] *= np.linspace(0, 1, int(0.004 * SR))
    return (y / (np.max(np.abs(y)) + 1e-9) * 10 ** (-3 / 20)).astype(np.float32)


IMPORT = (R / "assets/audio/voice/boss_windup.wav.import").read_text(encoding="utf-8")


def import_text(name):
    res = f"res://assets/audio/voice/{name}"
    md5 = hashlib.md5(res.encode()).hexdigest()
    t = IMPORT
    old_uid = t.split('uid="')[1].split('"')[0]
    t = t.replace(old_uid, uid()).replace("boss_windup.wav", name)
    old_md5 = t.split(name + "-")[1].split(".")[0]
    return t.replace(old_md5, md5)


bank_p = R / "data/audio/sfx_bank.tres"
bank = bank_p.read_text(encoding="utf-8")
for use, spec in PICKS.items():
    kind = "v_" + use
    takes = spec["takes"]
    ids = []
    for n, (src, semi, mx, big) in enumerate(takes, 1):
        name = f"{use}_{n}.wav"
        sf.write(VO / name, render(src, semi, mx, big), SR, subtype="PCM_16")
        ids.append(f"{kind}_{n}")
        if not (VO / (name + ".import")).exists():
            (VO / (name + ".import")).write_text(import_text(name), encoding="utf-8", newline="\n")
    lst = f'&"{kind}": [' + ", ".join(f'ExtResource("{i}")' for i in ids) + "]"
    if f'id="{kind}_1"' in bank:
        assert lst in bank, kind  # 수가 바뀌면 손으로 (소리만 새로 쓰는 길)
        continue
    anchor = '[ext_resource type="AudioStream" path="res://assets/audio/voice/boss_death.wav" id="v_boss_death"]'
    assert anchor in bank
    bank = bank.replace(anchor, anchor + "\n" + "\n".join(
        f'[ext_resource type="AudioStream" path="res://assets/audio/voice/{use}_{n}.wav" id="{kind}_{n}"]' for n in range(1, len(takes) + 1)))
    b = spec["bank"]
    for field, key, val in (("sounds", '&"v_boss_death": [ExtResource("v_boss_death")]', lst),
                            ("volume_db", '&"v_boss_death": -10.0', f'&"{kind}": {float(b["db"])}'),
                            ("priority", '&"v_boss_death": 3', f'&"{kind}": {int(b["prio"])}'),
                            ("max_voices", '&"v_boss_death": 1', f'&"{kind}": {int(b["max"])}')):
        line = next(l for l in bank.splitlines() if l.startswith(field + " = {"))
        assert key in line, (field, key)
        bank = bank.replace(line, line.replace(key, key + ", " + val, 1))
bank_p.write_text(bank, encoding="utf-8", newline="\n")
print("ok", ", ".join(f"{u} {len(s['takes'])}" for u, s in PICKS.items()))
