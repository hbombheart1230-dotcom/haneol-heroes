"""젊은 기합을 게임에: young_all.json (쓰임 → [src, start, end, semi, max] × 3) → assets/audio/voice/<쓰임>_<n>.wav + .import (무압축: ogg는 play()마다 약 1ms),
sfx_bank.tres의 v_<쓰임> 하나를 셋으로, 옛 파일(내닫기·4타·기술) 지움. 인자: 저장소 경로, picks json (tools/audio/voice_young.json).
2026-12-03 한 번 돌린 기록 — 다시 고르면 소리만 새로 쓰도록 고쳐 쓴다 (이미 셋으로 바뀐 sfx_bank에는 assert가 걸린다).
원본 묶음은 깃 밖 build/grunt_src/p20_voicebosch_effort · p23_female_gruntwork (README 외부 자산)."""
import hashlib, json, pathlib, random, re, sys
import numpy as np, librosa, soundfile as sf, scipy.signal as ss

R = pathlib.Path(sys.argv[1])
PICKS = json.loads(pathlib.Path(sys.argv[2]).read_text(encoding="utf-8"))
SRC = pathlib.Path(r"C:\Haneol-Heroes\build\grunt_src")
VO = R / "assets/audio/voice"
SR = 32000
hp = ss.butter(2, 150, "highpass", fs=SR, output="sos")
rnd = random.Random(20261203)
ALPHA = "abcdefghijklmnopqrstuvwxy"
DIG = ALPHA + "012345678"


def uid() -> str:
    return "uid://" + rnd.choice(ALPHA) + "".join(rnd.choice(DIG) for _ in range(12))


def render(src, start, end, semi, mx):
    y, _ = librosa.load(SRC / src, sr=SR, mono=True, offset=start, duration=end - start)
    if semi:
        y = librosa.effects.pitch_shift(y, sr=SR, n_steps=float(semi))
    rms = librosa.feature.rms(y=y, frame_length=256, hop_length=64)[0]
    i = int(np.argmax(rms >= 0.4 * rms.max())) * 64
    y = ss.sosfilt(hp, y[max(0, i - int(0.01 * SR)):][: int(mx * SR)])
    fade = min(int(0.04 * SR), y.size // 3)
    y[-fade:] *= np.linspace(1, 0, fade)
    y[: int(0.003 * SR)] *= np.linspace(0, 1, int(0.003 * SR))
    return (y / (np.max(np.abs(y)) + 1e-9) * 10 ** (-6 / 20)).astype(np.float32)


IMPORT = """[remap]

importer="wav"
type="AudioStreamWAV"
uid="{uid}"
path="res://.godot/imported/{name}-{md5}.sample"

[deps]

source_file="{res}"
dest_files=["res://.godot/imported/{name}-{md5}.sample"]

[params]

force/8_bit=false
force/mono=false
force/max_rate=false
force/max_rate_hz=44100
edit/trim=false
edit/normalize=false
edit/loop_mode=0
edit/loop_begin=0
edit/loop_end=-1
compress/mode=0
"""

bank_p = R / "data/audio/sfx_bank.tres"
bank = bank_p.read_text(encoding="utf-8")
for use, takes in PICKS.items():
    kind = "v_" + use
    ids = []
    for n, (src, start, end, semi, mx) in enumerate(takes, 1):
        name = f"{use}_{n}.wav"
        res = f"res://assets/audio/voice/{name}"
        sf.write(VO / name, render(src, start, end, semi, mx), SR, subtype="PCM_16")
        (VO / (name + ".import")).write_text(IMPORT.format(uid=uid(), name=name, md5=hashlib.md5(res.encode()).hexdigest(), res=res), encoding="utf-8", newline="\n")
        ids.append(f"{kind}_{n}")
    old = f'[ext_resource type="AudioStream" path="res://assets/audio/voice/{use}.wav" id="{kind}"]'
    assert old in bank, old
    bank = bank.replace(old, "\n".join(f'[ext_resource type="AudioStream" path="res://assets/audio/voice/{use}_{n}.wav" id="{kind}_{n}"]' for n in range(1, len(takes) + 1)))
    old_list = f'&"{kind}": [ExtResource("{kind}")]'
    assert old_list in bank, old_list
    bank = bank.replace(old_list, f'&"{kind}": [' + ", ".join(f'ExtResource("{i}")' for i in ids) + "]")
    for ext in ("", ".import"):
        (VO / f"{use}.wav{ext}").unlink()
bank_p.write_text(bank, encoding="utf-8", newline="\n")
print("ok", len(PICKS), "uses,", sum(len(t) for t in PICKS.values()), "files")
