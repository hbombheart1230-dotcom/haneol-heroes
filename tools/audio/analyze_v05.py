"""0.5 음악 원본 분석 (판에 연결하지 않음): 길이·박자·소리 크기(LUFS)·마디별 세기 윤곽.
  python tools/audio/analyze_v05.py <원본 폴더> <기준 ogg 폴더 ...>
기준 = 지금 게임에 들어 있는 곡들(소리 크기 맞출 목표). 결과는 표로 찍는다.
"""
import glob
import json
import os
import sys

import librosa
import numpy as np
import pyloudnorm as pyln
import soundfile as sf


def lufs(x: np.ndarray, sr: int) -> float:
    meter = pyln.Meter(sr)
    return float(meter.integrated_loudness(x if x.ndim > 1 else x[:, None]))


def analyze(path: str) -> dict:
    x, sr = sf.read(path, always_2d=True)
    mono = x.mean(axis=1)
    y = librosa.resample(mono, orig_sr=sr, target_sr=22050)
    tempo, beats = librosa.beat.beat_track(y=y, sr=22050, units="time")
    tempo = float(np.atleast_1d(tempo)[0])
    bars = beats[::4]
    rms = []
    for i in range(len(bars) - 1):
        seg = y[int(bars[i] * 22050):int(bars[i + 1] * 22050)]
        rms.append(float(np.sqrt(np.mean(seg ** 2))) if len(seg) else 0.0)
    return {"file": os.path.basename(path), "sr": sr, "sec": round(len(mono) / sr, 1), "tempo": round(tempo, 1),
            "first_beat": round(float(beats[0]), 3) if len(beats) else 0.0, "bars": int(len(bars)),
            "lufs": round(lufs(x, sr), 1), "peak": round(float(np.abs(x).max()), 3),
            "bar_rms": [round(v, 3) for v in rms]}


if __name__ == "__main__":
    src = sys.argv[1]
    out = {"sources": [], "reference": []}
    for p in sorted(glob.glob(os.path.join(src, "*.mp3"))):
        out["sources"].append(analyze(p))
        a = out["sources"][-1]
        print("%-28s %6.1fs tempo %5.1f first_beat %.2f bars %3d LUFS %5.1f peak %.2f" % (a["file"], a["sec"], a["tempo"], a["first_beat"], a["bars"], a["lufs"], a["peak"]))
    for d in sys.argv[2:]:
        for p in sorted(glob.glob(os.path.join(d, "*.ogg"))):
            x, sr = sf.read(p, always_2d=True)
            out["reference"].append({"file": os.path.relpath(p, d), "lufs": round(lufs(x, sr), 1)})
    json.dump(out, open(os.path.join(src, "analysis.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
